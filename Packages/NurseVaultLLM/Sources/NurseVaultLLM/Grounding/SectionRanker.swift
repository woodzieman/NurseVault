import Foundation
import NurseVaultCore

// MARK: - Configuration

/// Tuning knobs for retrieval. Defaults are sized for a ~4K-token context on a
/// 2B model: roughly 2,000–2,500 tokens of excerpts leaves room for the system
/// prompt, the question, and generation headroom.
public struct RetrievalConfig: Sendable {
    /// Maximum number of excerpts placed into the prompt.
    public var maxExcerpts: Int
    /// A single excerpt longer than this is truncated (with a marker) rather
    /// than dropped — dropping a dosage section entirely is worse than showing
    /// most of it.
    public var maxSectionChars: Int
    /// Total character budget across all excerpts (~4 chars/token heuristic).
    public var totalCharBudget: Int
    /// Sections scoring below this are considered irrelevant and excluded, so
    /// the UI can show "references don't cover this" instead of inviting a
    /// hallucinated answer.
    public var minimumScore: Double

    public init(
        // Six slots (was four): the total character budget, not the count,
        // is what bounds prompt tokens, so extra slots only help when
        // sections are short — broader coverage (dosing + interactions +
        // monitoring) for the same ~2,250-token excerpt budget.
        maxExcerpts: Int = 6,
        maxSectionChars: Int = 2_600,
        totalCharBudget: Int = 9_000,
        minimumScore: Double = 0.15
    ) {
        self.maxExcerpts = maxExcerpts
        self.maxSectionChars = maxSectionChars
        self.totalCharBudget = totalCharBudget
        self.minimumScore = minimumScore
    }

    public static let `default` = RetrievalConfig()
}

// MARK: - Tokenization

/// Lexical helpers shared by the ranker and prompt builder. Folding matches
/// the app's reference search (`VaultSearch.normalize`: case + diacritics).
///
/// Public because the app target's name-token index (`DrugLibrary.rankedNameHits`)
/// tokenizes with the *same* rules the ranker scores against — divergent
/// tokenizers would make name-hit fast paths and ranking disagree.
public enum QueryTokens {
    /// Common English question words carrying no clinical signal. Kept small
    /// and conservative — dropping a meaningful token hurts more than keeping
    /// a stopword (it can only add noise proportional to its rarity).
    static let stopwords: Set<String> = [
        "a", "an", "the", "and", "or", "if", "then", "than", "that", "this",
        "these", "those", "is", "are", "was", "were", "be", "been", "being",
        "of", "for", "to", "in", "on", "at", "by", "from", "as", "with",
        "without", "into", "about", "above", "below", "between", "during",
        "before", "after", "up", "down", "out", "off", "over", "under",
        "it", "its", "i", "me", "my", "you", "your", "we", "our", "us",
        "he", "she", "his", "her", "they", "them", "their", "there", "here",
        "what", "which", "who", "whom", "when", "where", "why", "how",
        "can", "could", "should", "would", "will", "may", "might", "must",
        "do", "does", "did", "not", "no", "yes", "all", "any", "some",
        "most", "more", "other", "such", "only", "same", "so", "too",
        "very", "just", "because", "while", "both", "each", "few", "have",
        "has", "had", "having", "please", "tell", "explain", "give", "want",
        "need", "needs"
    ]

    /// Folds and splits into meaningful tokens (letters/digits, length ≥ 2).
    public static func tokenize(_ text: String) -> [String] {
        let folded = VaultSearch.normalize(text).lowercased()
        var tokens: [String] = []
        folded.split(whereSeparator: { !($0.isLetter || $0.isNumber) }).forEach { word in
            guard word.count >= 2 else { return }
            let token = String(word)
            if !stopwords.contains(token) { tokens.append(token) }
        }
        return tokens
    }

    /// The folded, whitespace-collapsed query used for whole-phrase matching.
    public static func normalizedPhrase(_ text: String) -> String {
        VaultSearch.normalize(text).lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }
}

// MARK: - Ranker

/// Scores candidate document sections against a question and selects the most
/// relevant ones within a character budget. Pure and deterministic — no I/O,
/// no model — which keeps retrieval quality unit-testable in isolation.
public enum SectionRanker {
    /// Returns up to `config.maxExcerpts` excerpts, best first, each truncated
    /// (with a marker) if needed to fit the budget. Empty when nothing clears
    /// `config.minimumScore`.
    public static func retrieve(
        question: String,
        documents: [ReferenceDocument],
        config: RetrievalConfig = .default
    ) -> [RetrievedExcerpt] {
        let queryTokens = Set(QueryTokens.tokenize(question))
        guard !queryTokens.isEmpty || !documents.isEmpty else { return [] }
        let phrase = QueryTokens.normalizedPhrase(question)

        struct Candidate {
            let excerpt: RetrievedExcerpt
            let charCount: Int
            /// True when the excerpt's document name tokens overlap the query
            /// — eligible for the name-match slot reservation below.
            let nameMatched: Bool
        }

        var candidates: [Candidate] = []
        // Real monographs contain repeated boilerplate (table-of-contents
        // echoes, split-page duplicates); identical text is only worth one slot.
        var seenTexts = Set<String>()
        for document in documents {
            // Name boost (audit F9): intersect the document's *name tokens* —
            // title plus brand/alternate names — with the question's content
            // tokens. Token-level matching fires for the generic name
            // ("digoxin toxicity" prefers the digoxin monograph), which the
            // old whole-title containment check could never do: generic names
            // are not in `alternateNames`, so that check only fired for
            // brand-name queries. One overlapping name token is worth 0.75,
            // capped at 1.5 so two strong name hits can't drown the section
            // scores.
            let nameTokens = Set(
                QueryTokens.tokenize(
                    document.title + " " + document.alternateNames.joined(separator: " ")
                )
            )
            let nameOverlap = nameTokens.intersection(queryTokens).count

            for section in document.sections {
                let dedupKey = QueryTokens.normalizedPhrase(section.text)
                guard !dedupKey.isEmpty, seenTexts.insert(dedupKey).inserted else { continue }

                var score = 0.0
                if !queryTokens.isEmpty {
                    let titleTokens = Set(QueryTokens.tokenize(section.title ?? ""))
                    let bodyTokens = Set(QueryTokens.tokenize(section.text))
                    let titleCoverage = Double(queryTokens.intersection(titleTokens).count) / Double(queryTokens.count)
                    let bodyCoverage = Double(queryTokens.intersection(bodyTokens).count) / Double(queryTokens.count)
                    score += 2.5 * titleCoverage + 1.0 * bodyCoverage
                }
                if !phrase.isEmpty {
                    let foldedSection = VaultSearch.normalize(section.text).lowercased()
                    if foldedSection.contains(phrase) { score += 1.0 }
                }
                if nameOverlap > 0 { score += min(1.5, 0.75 * Double(nameOverlap)) }

                guard score >= config.minimumScore else { continue }

                // Priority-source boost (vault documents): applied strictly
                // after the relevance gate, so a boost can reorder or
                // promote *relevant* sections but never rescue an
                // irrelevant one.
                score += document.priorityBoost

                var text = section.text
                var truncated = false
                if text.count > config.maxSectionChars {
                    // Cut at a word boundary and mark the ellipsis so the model
                    // knows the excerpt continues elsewhere.
                    let head = text.prefix(config.maxSectionChars)
                    if let lastSpace = head.lastIndex(of: " ") {
                        text = String(head[..<lastSpace])
                    } else {
                        text = String(head)
                    }
                    text += " […section truncated]"
                    truncated = true
                }

                candidates.append(Candidate(
                    excerpt: RetrievedExcerpt(
                        documentID: document.id,
                        documentTitle: document.title,
                        sectionTitle: section.title,
                        text: text,
                        wasTruncated: truncated,
                        score: score
                    ),
                    charCount: text.count,
                    nameMatched: nameOverlap > 0
                ))
            }
        }

        // Stable sort: score desc, then original order (document/section order).
        let ranked = candidates.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.excerpt.score != rhs.element.excerpt.score {
                    return lhs.element.excerpt.score > rhs.element.excerpt.score
                }
                return lhs.offset < rhs.offset
            }

        // Slot reservation for name-matched documents (audit 2026-12-12 N-6
        // follow-up): the monograph a question names by its generic/brand name
        // must not be crowded out of the prompt by incidental matches. On the
        // eval corpus, "digoxin dosage" filled all four slots with sections of
        // other monographs that merely mention digoxin or dosage — the digoxin
        // monograph itself never reached the answer, because its OCR-corrupted
        // text contains "dose" 85× but "dosage" 0×, capping its literal
        // coverage below the incidental matches. Pass 1 reserves each
        // name-matched document's best section (documents in rank order);
        // pass 2 fills remaining slots by score. Output stays score-desc.
        var selected: [RetrievedExcerpt] = []
        var usedChars = 0
        var selectedOffsets = Set<Int>()
        func take(_ candidate: Candidate, at offset: Int) {
            selected.append(candidate.excerpt)
            usedChars += candidate.charCount
            selectedOffsets.insert(offset)
        }

        var reservedDocuments = Set<String>()
        for entry in ranked where entry.element.nameMatched {
            guard selected.count < config.maxExcerpts else { break }
            guard !reservedDocuments.contains(entry.element.excerpt.documentID) else { continue }
            guard usedChars + entry.element.charCount <= config.totalCharBudget else { continue }
            take(entry.element, at: entry.offset)
            reservedDocuments.insert(entry.element.excerpt.documentID)
        }
        for entry in ranked {
            guard selected.count < config.maxExcerpts else { break }
            guard !selectedOffsets.contains(entry.offset) else { continue }
            guard usedChars + entry.element.charCount <= config.totalCharBudget else { continue }
            take(entry.element, at: entry.offset)
        }

        // Score-desc output order regardless of which pass selected each.
        return ranked
            .filter { selectedOffsets.contains($0.offset) }
            .map { $0.element.excerpt }
    }
}