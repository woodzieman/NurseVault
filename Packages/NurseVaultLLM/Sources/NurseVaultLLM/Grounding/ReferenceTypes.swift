import Foundation

// MARK: - Reference data model

/// One retrievable chunk of a reference document (typically a parsed monograph
/// section, e.g. "Dosage and Administration"). `title` is nil for preamble or
/// summary blocks that have no header.
public struct ReferenceSection: Sendable, Hashable {
    public let title: String?
    public let text: String

    public init(title: String?, text: String) {
        self.title = title
        self.text = text
    }
}

/// A reference document the retriever can rank: a drug monograph today, but the
/// shape also fits Merck topics, DSM-5-TR entries, lab panels, and the user's
/// own vault documents (imported/scanned facility policies — see
/// `VaultGrounding`).
public struct ReferenceDocument: Sendable, Hashable {
    /// Stable identifier (e.g. the DrugInfo folder name) used for citations.
    public let id: String
    /// Display title, e.g. "Digoxin and Digitek".
    public let title: String
    /// Alternate names (brand names) that boost relevance when they appear in
    /// the user's question.
    public let alternateNames: [String]
    public let sections: [ReferenceSection]
    /// Added to every section score **after** the relevance gate, so a
    /// priority source (the user's vault: facility policy handbooks, scanned
    /// procedures) wins ties and near-ties against bundled references without
    /// being able to slip an irrelevant section past `minimumScore`.
    /// Recorded in `RetrievedExcerpt.score`, so the confidence tier reflects
    /// the priority the retrieval system now places on the match.
    public let priorityBoost: Double

    public init(
        id: String,
        title: String,
        alternateNames: [String] = [],
        sections: [ReferenceSection],
        priorityBoost: Double = 0
    ) {
        self.id = id
        self.title = title
        self.alternateNames = alternateNames
        self.sections = sections
        self.priorityBoost = priorityBoost
    }
}

/// A section selected for the prompt. Labels ("S1", "S2", …) are positional:
/// both the prompt builder and the UI derive them from the excerpt's index, so
/// citations always line up between what the model saw and what the user sees.
public struct RetrievedExcerpt: Sendable, Hashable {
    public let documentID: String
    public let documentTitle: String
    public let sectionTitle: String?
    /// The (possibly truncated) text handed to the model.
    public let text: String
    /// True when `text` was cut to fit the budget; a marker is appended.
    public let wasTruncated: Bool
    public let score: Double

    public init(
        documentID: String,
        documentTitle: String,
        sectionTitle: String?,
        text: String,
        wasTruncated: Bool,
        score: Double
    ) {
        self.documentID = documentID
        self.documentTitle = documentTitle
        self.sectionTitle = sectionTitle
        self.text = text
        self.wasTruncated = wasTruncated
        self.score = score
    }

    public static func label(for index: Int) -> String { "S\(index + 1)" }
}

// MARK: - Provider protocol

/// Supplies candidate documents for a free-form question.
///
/// The production implementation lives in the app target and bridges
/// `DrugLibrary` (name/brand hits + parsed monograph sections). Keeping this a
/// protocol means the retriever, ranker, and prompt builder are fully testable
/// without the 324 MB bundled reference — and the same seam will accept Merck,
/// DSM-5-TR, or Labs stores later.
public protocol ReferenceProviding: Sendable {
    /// Candidate documents relevant to `query`, best first. Implementations
    /// should cap the result at (or near) `limit` — ranking happens downstream.
    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument]
}

/// How many candidate documents the grounding service asks for by default.
public let defaultCandidateLimit = 6

// MARK: - Raw monograph splitting (debug/utility)

/// Minimal splitter for *raw* `drug-information.txt` text, used by the bench
/// CLI and tests to exercise retrieval against real bundled monographs without
/// the app target's richer parser.
///
/// The production answer path does **not** use this: the app bridges
/// `DrugLibrary.detailedContent(for:)`, which already handles summary blocks,
/// canonical section titles, boilerplate removal, and Davis-sourced files.
/// This type exists only so tooling can go from raw text to `ReferenceSection`s.
public enum RawMonographSplitter {
    /// Splits monograph text on header lines (the short title/upper-case lines
    /// both Merck and Elsevier sources use), returning one section per header
    /// plus a leading preamble section when content precedes the first header.
    public static func split(text: String) -> [ReferenceSection] {
        var sections: [ReferenceSection] = []
        var currentTitle: String?
        var buffer: [String] = []

        func flush() {
            let body = buffer.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !body.isEmpty else { return }
            sections.append(ReferenceSection(title: currentTitle, text: body))
            buffer.removeAll(keepingCapacity: true)
        }

        for rawLine in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = String(rawLine)
            if isHeaderLine(line) {
                flush()
                currentTitle = line.trimmingCharacters(in: .whitespaces)
            } else {
                buffer.append(line)
            }
        }
        flush()
        return sections
    }

    /// A header is a short (≤ 60 chars), punctuation-free line of ≤ 6 words
    /// that is either ALL-CAPS or Title Case. Sentences and long lines are
    /// content, not headers.
    static func isHeaderLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed.count <= 60 else { return false }
        let letters = Array(trimmed.filter(\.isLetter))
        guard letters.count >= 3 else { return false }
        if letters.allSatisfy(\.isUppercase) { return true }

        // Title Case: every word begins with an uppercase letter and the line
        // contains no sentence punctuation.
        let words = trimmed.split(separator: " ")
        guard words.count <= 6, !trimmed.contains(".") else { return false }
        return words.allSatisfy { $0.first.map(\.isUppercase) ?? true }
    }
}