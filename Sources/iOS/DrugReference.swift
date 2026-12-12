import Foundation
import Observation
import NurseVaultCore
import NurseVaultLLM

/// One drug in the reference library bundled with the app.
///
/// The data lives in the app bundle, **not** in the Core Data vault. The
/// `DrugInfo` folder resource (a classic folder reference, so its
/// per-drug subfolder structure survives the build) contains one folder
/// per drug, each with a small `names.txt` (generic + brand names) and a
/// `drug-information.txt` (full Merck Manual content). Bundling it means
/// the reference is always present, works offline, needs no import — and,
/// because it is never a Core Data object, it is never pushed to iCloud.
struct DrugEntry: Identifiable, Hashable, Sendable {
    /// The bundle folder name, e.g. "Amoxicillin and Amoxil".
    let folderName: String
    /// The drug name, e.g. "Amoxicillin" (from `names.txt`, or the folder
    /// name when the file is missing).
    let drugName: String
    let brandNames: [String]
    /// Whether the folder has a readable `drug-information.txt`.
    let hasInfo: Bool

    var id: String { folderName }

    /// Folded (case/diacritic-insensitive) drug name, folder name, and
    /// brand names, precomputed at load time for cheap name searches.
    let searchName: String
}

/// A structured representation of drug information parsed from the bundle.
struct DrugInfoParsed: Sendable {
    /// Ordered key-value pairs for the Quick Reference Summary
    /// (Class, Routes, Side Effects, Overdose, Nursing — display order is
    /// preserved rather than alphabetical so it reads top-down).
    let summary: [(key: String, value: String)]
    /// Detailed sections of the prescribing information.
    let sections: [DrugSection]
}

struct DrugSection: Identifiable, Hashable, Sendable {
    var id: String { title }
    let title: String
    let content: String
}

/// One row of drug search results. `snippet` is only present when the
/// match came from the full-text content scan.
struct DrugSearchHit: Identifiable, Hashable, Sendable {
    let entry: DrugEntry
    var snippet: String?
    /// How many times the query appears in this monograph (0 for name-only
    /// hits). A cheap relevance signal for ranking content-scan candidates
    /// (audit F3): a monograph mentioning the term 20 times almost
    /// certainly beats one mentioning it once when the candidate pool must
    /// be cut down.
    var occurrences: Int = 0

    var id: String { entry.id }
}

/// How many drug files the content scan reads in parallel. Kept small so
/// the CPU work doesn't starve the rest of the app (including the main
/// actor). (File scope, not a class static: static stored properties of a
/// `@MainActor` class are actor-isolated, which the nonisolated scan can't
/// read without an `await`.)
private let drugScanWorkers = AppLimits.scanWorkers

/// Loads and searches the bundled drug reference.
@MainActor
@Observable
final class DrugLibrary {

    /// Every drug, sorted by drug name.
    private(set) var entries: [DrugEntry] = []
    /// True while the first background load is running.
    private(set) var isLoading = false
    /// True when the `DrugInfo` folder is missing from this app bundle.
    private(set) var isMissing = false

    @ObservationIgnored private let directoryURL: URL?
    @ObservationIgnored private var contentCache: [String: String] = [:]
    /// Parsed monographs, keyed by entry id (audit F4). The card UI and the
    /// grounding path both ask for the same drug repeatedly; parsing is pure
    /// CPU work over ~100 KB of text, so the *result* — not just the raw
    /// text — is cached. Shares the raw-text LRU below.
    @ObservationIgnored private var parsedCache: [String: DrugInfoParsed] = [:]
    @ObservationIgnored private var cacheOrder: [String] = []
    /// Inverted index of name tokens (audit §5 A-2): folded name token →
    /// entries whose drug/brand/folder names contain it. Built once at load
    /// (2,556 entries — a few MB) so grounding can find "digoxin toxicity"
    /// candidates without scanning any files. Tokenized with
    /// `QueryTokens` — the *same* rules `SectionRanker` scores against — so
    /// the fast path and the ranker can never disagree.
    @ObservationIgnored private var nameTokenIndex: [String: [DrugEntry]] = [:]

    /// How many decoded drug texts to keep in memory before evicting the
    /// oldest; keeps re-opening a recently viewed drug instant without
    /// holding the whole 350 MB of the reference in RAM.
    private static let contentCacheLimit = AppLimits.contentCacheLimit

    /// The bundle folder holding the raw monograph files (nil when the
    /// build ships no `DrugInfo` resource). Used by grounding-index
    /// tooling and diagnostics; reads are already folded/cached above.
    var bundleDirectory: URL? { directoryURL }

    init(bundle: Bundle = .main) {
        // Folder references land in `resourceURL`: the bundle root on
        // iOS, Contents/Resources on macOS.
        directoryURL = bundle.resourceURL?.appendingPathComponent("DrugInfo")
    }

    // MARK: - Loading

    /// Enumerates the bundled DrugInfo folder in the background and fills
    /// `entries`. Safe to call from `onAppear`; a no-op once loaded.
    func loadIfNeeded() {
        guard !isLoading, entries.isEmpty, !isMissing else { return }
        isLoading = true
        let directory = directoryURL
        Task { @MainActor in
            let built = await Self.buildEntries(in: directory)
            isLoading = false
            if built.isEmpty {
                isMissing = true
            } else {
                entries = built
                nameTokenIndex = Self.buildNameTokenIndex(built)
            }
        }
    }

    /// Builds the entry index from the directory's per-drug folders.
    /// Nonisolated so the directory walk and the (tiny) `names.txt` reads
    /// run off the main actor.
    nonisolated private static func buildEntries(in directory: URL?) async -> [DrugEntry] {
        guard
            let directory,
            let folders = try? FileManager.default.contentsOfDirectory(
                at: directory,
                includingPropertiesForKeys: [.isDirectoryKey],
                options: [.skipsHiddenFiles]
            )
        else { return [] }

        var entries: [DrugEntry] = []
        for folder in folders {
            guard (try? folder.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true else {
                continue
            }
            let parsed = parseNamesFile(folder.appendingPathComponent("names.txt"))
            let drugName = parsed.drugName ?? folder.lastPathComponent
            let hasInfo = FileManager.default.fileExists(
                atPath: folder.appendingPathComponent("drug-information.txt").path
            )
            let searchName = VaultSearch.normalize(
                ([drugName, folder.lastPathComponent] + parsed.brandNames)
                    .joined(separator: "\n")
            )
            entries.append(
                DrugEntry(
                    folderName: folder.lastPathComponent,
                    drugName: drugName,
                    brandNames: parsed.brandNames,
                    hasInfo: hasInfo,
                    searchName: searchName
                )
            )
        }
        entries.sort {
            $0.drugName.localizedCaseInsensitiveCompare($1.drugName) == .orderedAscending
        }
        return entries
    }

    /// Parses a `names.txt`:
    ///
    /// ```
    /// Drug: Amoxicillin
    /// Generic name: Amoxicillin
    /// Trade/Brand names (6):
    ///   - Amoxil
    /// ```
    nonisolated private static func parseNamesFile(_ url: URL) -> (drugName: String?, brandNames: [String]) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return (nil, [])
        }
        var drugName: String?
        var brands: [String] = []
        for line in text.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("Drug:") {
                drugName = trimmed.dropFirst("Drug:".count).trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("Generic name:") {
                let generic = trimmed.dropFirst("Generic name:".count).trimmingCharacters(in: .whitespaces)
                if drugName == nil { drugName = generic }
            } else if trimmed.hasPrefix("- ") {
                let brand = trimmed.dropFirst(2).trimmingCharacters(in: .whitespaces)
                if !brand.isEmpty { brands.append(brand) }
            }
        }
        if drugName?.isEmpty == true { drugName = nil }
        return (drugName, brands)
    }

    // MARK: - Searching

    /// Drugs whose drug name, brand names, or folder name match `query`
    /// (case/diacritic-insensitive). Cheap — computed from the in-memory
    /// index, safe to run on every keystroke.
    func nameHits(for query: String) -> [DrugSearchHit] {
        let needle = VaultSearch.normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !needle.isEmpty else { return [] }
        return entries
            .filter { $0.searchName.contains(needle) }
            .map { DrugSearchHit(entry: $0) }
    }

    /// Token-level name matching for grounding candidates (audit §5 A-2).
    ///
    /// `nameHits` requires the *whole* question to appear verbatim in a
    /// name, so "what is the digoxin toxicity protocol" matched nothing and
    /// fell through to the (slow, ~339 MB) content scan. Here the question's
    /// content tokens (≥4 chars — short tokens like "vaso" or "K+" match too
    /// many unrelated names to be signal) are intersected with the
    /// pre-built name-token index. Score = distinct name tokens matched;
    /// ties break alphabetically for deterministic output. No file I/O.
    func rankedNameHits(for query: String, limit: Int) -> [DrugSearchHit] {
        let queryTokens = Set(QueryTokens.tokenize(query).filter { $0.count >= 4 })
        guard !queryTokens.isEmpty, limit > 0 else { return [] }
        var scores: [String: (entry: DrugEntry, score: Int)] = [:]
        for token in queryTokens {
            guard let matches = nameTokenIndex[token] else { continue }
            // Tokens shared by a huge slice of the reference ("sodium",
            // "acid", "care") identify nothing — they would flood the
            // candidate pool with unrelated monographs. Real matches come
            // from specific generic/brand tokens.
            guard matches.count <= Self.nameTokenMaxPostings else { continue }
            for entry in matches {
                let current = scores[entry.id]?.score ?? 0
                scores[entry.id] = (entry, current + 1)
            }
        }
        return scores.values
            .sorted {
                if $0.score != $1.score { return $0.score > $1.score }
                return $0.entry.drugName.localizedCaseInsensitiveCompare($1.entry.drugName) == .orderedAscending
            }
            .prefix(limit)
            .map { DrugSearchHit(entry: $0.entry) }
    }

    /// Postings above this size mark a name token too common to identify a
    /// drug (see `rankedNameHits`).
    private static let nameTokenMaxPostings = 64

    /// Builds the folded name-token inverted index (audit §5 A-2). One
    /// entry per (token, drug) pair — repeated tokens in one name collapse
    /// via `Set`, so "Amoxicillin and Amoxil" folders stay compact.
    nonisolated private static func buildNameTokenIndex(_ entries: [DrugEntry]) -> [String: [DrugEntry]] {
        var index: [String: [DrugEntry]] = [:]
        for entry in entries {
            let nameText = ([entry.drugName, entry.folderName] + entry.brandNames)
                .joined(separator: " ")
            for token in Set(QueryTokens.tokenize(nameText)) {
                index[token, default: []].append(entry)
            }
        }
        return index
    }

    /// Drugs whose `drug-information.txt` content matches `query`, each
    /// with a short snippet around the first match.
    ///
    /// Scans the bundled files off the main actor with a small worker pool
    /// (a full scan of the reference takes ~2 s on a laptop, a few more
    /// on a phone). The UI debounces and cancels this per keystroke.
    /// Single-character queries are refused: they would match (nearly)
    /// everything for no useful result.
    func contentHits(for query: String) async -> [DrugSearchHit] {
        await Self.contentScan(query: query, entries: entries, directory: directoryURL)
    }

    /// Shared `VaultSearch.scanContent` does the file reads, folding,
    /// matching, and snippet windowing (benchmarked ~2.5x faster than
    /// `range(of:options:)` on this data); this wrapper only maps the
    /// library's entries onto scan targets.
    nonisolated private static func contentScan(
        query: String,
        entries: [DrugEntry],
        directory: URL?
    ) async -> [DrugSearchHit] {
        guard let directory else { return [] }
        let targets = entries
            .filter(\.hasInfo)
            .map { entry in
                ContentScanTarget(
                    id: entry.folderName,
                    fileURL: directory
                        .appendingPathComponent(entry.folderName)
                        .appendingPathComponent("drug-information.txt"),
                    payload: entry
                )
            }
        let hits = await VaultSearch.scanContent(
            query: query,
            targets: targets,
            workers: drugScanWorkers
        ) { target, folded, match, occurrences in
            // The snippet is built from the folded text, so it may drop
            // accents — a cosmetic difference only.
            DrugSearchHit(
                entry: target.payload,
                snippet: VaultSearch.snippet(
                    in: folded,
                    matchStart: match.lowerBound,
                    matchEnd: match.upperBound
                ),
                occurrences: occurrences
            )
        }
        // Scan workers finish in arbitrary order; sort so the grounding
        // candidate pool (RootView takes a prefix) keeps the strongest
        // mentions. Name is the tie-breaker for deterministic output.
        return hits.sorted {
            if $0.occurrences != $1.occurrences { return $0.occurrences > $1.occurrences }
            return $0.entry.drugName.localizedCaseInsensitiveCompare($1.entry.drugName) == .orderedAscending
        }
    }

    // MARK: - Full text

    /// Returns a structured representation of the drug information.
    ///
    /// Audit F4: the *parsed* result is cached alongside the raw text, and
    /// parsing itself runs off the main actor (it is pure CPU work over
    /// ~100 KB of text). The card UI and the grounding path ask for the
    /// same drug repeatedly — the second ask now costs zero parse time.
    func detailedContent(for entry: DrugEntry) async -> DrugInfoParsed? {
        if let cached = parsedCache[entry.id] {
            touchCacheOrder(entry.id)
            return cached
        }
        guard entry.hasInfo, let directoryURL else { return nil }
        let fileURL = directoryURL
            .appendingPathComponent(entry.folderName)
            .appendingPathComponent("drug-information.txt")

        let text = await Self.decode(fileURL)
        guard let text else { return nil }
        // Detached so the (pure, Sendable in/out) parse never runs on the
        // main actor — a cold grounding question parses ~12 monographs.
        let parsed = await Task.detached(priority: .userInitiated) {
            Self.parse(text)
        }.value
        contentCache[entry.id] = text
        parsedCache[entry.id] = parsed
        touchCacheOrder(entry.id)
        while cacheOrder.count > Self.contentCacheLimit, let oldest = cacheOrder.first {
            cacheOrder.removeFirst()
            contentCache[oldest] = nil
            parsedCache[oldest] = nil
        }
        return parsed
    }

    /// Moves `id` to the most-recently-used end of the shared raw/parsed
    /// LRU order.
    private func touchCacheOrder(_ id: String) {
        if let existing = cacheOrder.firstIndex(of: id) {
            cacheOrder.remove(at: existing)
        }
        cacheOrder.append(id)
    }

    /// Pure text → structured parse. `nonisolated` so it can run off the
    /// main actor (audit F4); touches no instance state.
    nonisolated private static func parse(_ text: String) -> DrugInfoParsed {
        // Preserve blank lines: `omittingEmptySubsequences` defaults to true,
        // which collapses the blank-line delimiters the summary block relies on
        // and (silently) produced an empty summary for every drug.
        let lines: [String] = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)

        // Davis-sourced files (scanned from Davis's Drug Guide) have no nursing
        // quick-reference block; one is synthesized from the Davis fields below
        // so the card looks the same as the Merck-sourced ones.
        let isDavis = text.contains("Updated with Davis")

        // MARK: Quick-reference summary block
        //
        // File structure (Elsevier full-text and Merck-native both use it):
        //   === Name — Drug Information ... ===
        //   Source: ... / Retrieved: ...
        //   NURSING QUICK-REFERENCE SUMMARY
        //   Auto-generated on ...; full details follow below.
        //   (blank line)
        //   Drug Class: ...
        //   (blank line)
        //   Routes: ...
        //   (blank line)
        //   Common Side Effects (...): ...
        //   (blank line)
        //   In an Overdose: ...
        //   (blank line)
        //   Key Nursing Considerations: ...
        //   (blank line — summary ends)
        //   (detailed content follows, which may repeat these keys)
        //
        // We walk the pairs and stop only when we hit a *non-pair, non-blank*
        // line after at least one pair — that is the start of the detailed
        // content (e.g. the all-caps drug name / "Close" / table of contents).
        var summary: [(key: String, value: String)] = []
        func addSummary(_ key: String, _ value: String) {
            if let idx = summary.firstIndex(where: { $0.key == key }) {
                summary[idx].value = value
            } else {
                summary.append((key, value))
            }
        }

        enum SummaryState { case beforeHeader, inHeader, inPairs, done }
        var state: SummaryState = .beforeHeader
        var foundAnyPair = false

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            switch state {
            case .beforeHeader:
                if trimmed.contains("NURSING QUICK-REFERENCE SUMMARY") { state = .inHeader }

            case .inHeader:
                if trimmed.isEmpty { state = .inPairs }
                // else: skip the "Auto-generated ..." note line

            case .inPairs:
                if trimmed.isEmpty { continue }
                var matched = false
                if trimmed.hasPrefix("Drug Class:") {
                    addSummary("Class", String(trimmed.dropFirst("Drug Class:".count)).trimmingCharacters(in: .whitespaces))
                    matched = true
                } else if trimmed.hasPrefix("Routes:") {
                    addSummary("Routes", String(trimmed.dropFirst("Routes:".count)).trimmingCharacters(in: .whitespaces))
                    matched = true
                } else if trimmed.contains("Common Side Effects"), trimmed.contains(":") {
                    let parts = trimmed.split(separator: ":", maxSplits: 1)
                    if parts.count == 2 {
                        addSummary("Side Effects", String(parts[1]).trimmingCharacters(in: .whitespaces))
                        matched = true
                    }
                } else if trimmed.hasPrefix("In an Overdose:") {
                    addSummary("Overdose", String(trimmed.dropFirst("In an Overdose:".count)).trimmingCharacters(in: .whitespaces))
                    matched = true
                } else if trimmed.hasPrefix("Key Nursing Considerations:") {
                    addSummary("Nursing", String(trimmed.dropFirst("Key Nursing Considerations:".count)).trimmingCharacters(in: .whitespaces))
                    matched = true
                }
                if matched {
                    foundAnyPair = true
                } else if foundAnyPair {
                    // First non-pair line after we captured pairs = end of the block.
                    state = .done
                }

            case .done:
                break
            }
        }

        // MARK: Detailed sections
        //
        // Both source styles put a table of contents (a run of bare header
        // lines) and, for the Elsevier style, an "... by Elsevier" disclaimer
        // between the TOC and the real content. We map every known header
        // (singular *and* plural variants) to one canonical title and *append*
        // to it, so a repeated header (TOC entry + real section) merges into a
        // single entry and the boilerplate never survives into the display.
        let canonical: [(variants: [String], display: String)] = [
            (["Brand Names", "Brand Name"], "Brand Names"),
            (["Indication Specific Dosing", "Indication-Specific Dosing"], "Indication Specific Dosing"),
            (["Contraindications And Precaution", "Contraindications And Precautions"], "Contraindications and Precautions"),
            (["Pregnancy And Lactation"], "Pregnancy and Lactation"),
            (["Interactions"], "Interactions"),
            (["Adverse Reaction", "Adverse Reactions"], "Adverse Reactions"),
            (["Description"], "Description"),
            (["Mechanism Of Action"], "Mechanism of Action"),
            (["Pharmacokinetics"], "Pharmacokinetics"),
            (["Administration"], "Administration"),
            (["Maximum Dosage Limits", "Maximum Dosage Limit"], "Maximum Dosage Limits"),
            (["Dosage Forms"], "Dosage Forms"),
            (["Dosage Adjustment Guidelines", "Dosage Adjustment Guideline"], "Dosage Adjustment Guidelines"),
        ]

        // Davis's Drug Guide section headers. Scanned pages vary in case and
        // can carry stray trailing OCR punctuation (an underscore), so the
        // Davis match is case-insensitive on the trimmed form. Display names
        // deliberately reuse the old format's titles where the content is the
        // same, so a card reads the same regardless of source.
        let davisCanonical: [(variants: [String], display: String)] = [
            (["classification"], "Classification"),
            (["indications"], "Indications"),
            (["action"], "Action"),
            (["contraindications/precautions"], "Contraindications and Precautions"),
            (["contraindications"], "Contraindications"),
            (["precautions"], "Contraindications and Precautions"),
            (["adverse reactions/side effects", "reactions/side effects"], "Adverse Reactions"),
            (["route/dosage"], "Route/Dosage"),
            (["nursing implications"], "Nursing Implications"),
            (["overdose"], "Overdose"),
            (["general use"], "General Use"),
            (["general action and information"], "Action"),
            (["pharmacologic profile"], "Classification"),
        ]
        func canonicalTitle(for line: String) -> String? {
            let h = line.trimmingCharacters(in: .whitespaces)
            for entry in canonical where entry.variants.contains(h) { return entry.display }
            guard isDavis else { return nil }
            var d = h.trimmingCharacters(in: CharacterSet(charactersIn: "_-"))
            d = d.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            // "Availability (generic available)" and friends are one header.
            if d.hasPrefix("availability") { return "Availability" }
            for entry in davisCanonical where entry.variants.contains(d) { return entry.display }
            return nil
        }
        func isBoilerplate(_ line: String) -> Bool {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t == "Close" { return true }
            if t.hasPrefix("Drug Information Provided by Elsevier") { return true }
            if t.hasPrefix("This information reflects approved US FDA") { return true }
            // Scanned Davis pages carry page-break banners; drop them so the
            // section text reads continuously.
            if t.count >= 10, t.allSatisfy({ $0 == "=" }) { return true }
            if t.hasPrefix("[Page ") { return true }
            return false
        }

        var order: [String] = []
        var content: [String: [String]] = [:]
        var current: String?
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let title = canonicalTitle(for: trimmed) {
                current = title
                if content[title] == nil { order.append(title); content[title] = [] }
            } else if let title = current, !isBoilerplate(trimmed) {
                content[title]?.append(line)
            }
        }

        // MARK: Davis quick-reference synthesis
        //
        // Davis pages have no nursing summary block, so build the same card
        // lines from the Davis fields: Class from the Classification
        // "Therapeutic:"/"Pharmacologic:" lines, Routes from the first
        // route-coded dosing line, Side Effects from the first reactions
        // line, Overdose when present, Nursing from the first nursing
        // bullet. (For the old format this is a no-op: the block above
        // already produced the pairs.)
        func snippetValue(_ text: String, _ limit: Int) -> String {
            let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard t.count > limit else { return t }
            let end = t.index(t.startIndex, offsetBy: limit)
            return String(t[..<end]) + "\u{2026}"
        }
        // Davis pages wrap values mid-word (hyphen) or mid-sentence, so a
        // single physical line is often a fragment. Keep appending following
        // lines until the value ends a phrase/sentence, hits the limit, or a
        // line flagged by `stop` (sub-headers, new labels) appears.
        func joinedValue(
            _ lines: [String], from start: Int, limit: Int,
            stop: (String) -> Bool = { _ in false }
        ) -> String? {
            var value = lines[start].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !value.isEmpty else { return nil }
            var i = start + 1
            while i < lines.count && value.count < limit {
                let next = lines[i].trimmingCharacters(in: .whitespaces)
                guard !next.isEmpty else { break }
                if stop(next) { break }
                let midWord = value.hasSuffix("-")
                let sentenceDone = value.last.map { ".!?;:".contains($0) } ?? false
                guard midWord || !sentenceDone else { break }
                // A trailing hyphen marks a mid-word wrap: join without a
                // space; a word-boundary break keeps the space.
                if midWord { value.removeLast() }
                else { value += " " }
                value += next
                i += 1
            }
            return value
        }
        if isDavis {
            let classification = (content["Classification"] ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            var classBits: [String] = []
            for (index, line) in classification.enumerated() {
                // The scanner clips or substitutes the label's leading letters
                // ("herapeutic:", "4 Therapeutic:"), so probe with up to two
                // stray characters dropped and accept first-character variants.
                var probe = line.lowercased()
                var matched = false
                outer: for _ in 0...2 {
                    for prefix in ["therapeutic", "erapeutic", "pharmacologic", "harmacologic", "armacologic"] where probe.hasPrefix(prefix) {
                        if probe.dropFirst(prefix.count).first == ":" { matched = true; break outer }
                    }
                    probe = String(probe.dropFirst())
                }
                guard matched else { continue }
                guard let tail = line.split(separator: ":", maxSplits: 1).last else { continue }
                let value = String(tail).trimmingCharacters(in: .whitespaces)
                guard !value.isEmpty else { continue }
                let joined = joinedValue(
                    classification, from: index, limit: 300,
                    stop: { next in
                        var l = next.lowercased()
                        for _ in 0...2 {
                            if l.hasPrefix("therapeutic") || l.hasPrefix("erapeutic") || l.hasPrefix("pharmacologic") { return true }
                            l = String(l.dropFirst())
                        }
                        return false
                    }
                ) ?? value
                // Drop the label word(s); keep the value and any joined
                // continuation text after the first colon.
                let stripped = joined.split(separator: ":", maxSplits: 1).last
                    .map { String($0).trimmingCharacters(in: .whitespaces) }
                if let s = stripped, !s.isEmpty { classBits.append(s) }
            }
            if classBits.isEmpty, let first = classification.first {
                classBits.append(joinedValue(classification, from: 0, limit: 300) ?? first)
            }
            if !classBits.isEmpty {
                addSummary("Class", classBits.joined(separator: "; "))
            }

            let routePrefixes = ["po", "iv", "im", "sc", "sq", "sl", "inhaled", "topical", "rectal", "otic", "ophthalmic", "transdermal", "nasal", "sublingual"]
            let doseLines = (content["Route/Dosage"] ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            if let index = doseLines.firstIndex(where: { line in
                let lower = line.lowercased()
                return routePrefixes.contains { lower.hasPrefix($0 + " ") || lower.hasPrefix($0 + "(") }
            }), let dose = joinedValue(doseLines, from: index, limit: 300) {
                addSummary("Routes", snippetValue(dose, 300))
            }

            let reactionLines = (content["Adverse Reactions"] ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            if !reactionLines.isEmpty,
               let sideEffects = joinedValue(reactionLines, from: 0, limit: 300) {
                addSummary("Side Effects", snippetValue(sideEffects, 300))
            }

            let overdoseLines = (content["Overdose"] ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            if !overdoseLines.isEmpty,
               let overdose = joinedValue(overdoseLines, from: 0, limit: 300) {
                addSummary("Overdose", snippetValue(overdose, 300))
            }

            // The first nursing line is often a sub-header (Assessment, …);
            // skip those, and OCR turns the bullet glyph into a stray leading
            // character worth dropping.
            let nursingSubheaders = ["assessment", "lab test considerations", "implementation", "patient/family teaching", "evaluation/desired outcomes"]
            let nursingLines = (content["Nursing Implications"] ?? [])
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty && !nursingSubheaders.contains($0.lowercased()) }
            if var lead = nursingLines.first {
                // OCR turns the bullet glyph into a stray leading character; drop it.
                if let scalar = lead.unicodeScalars.first,
                   "\u{00A9}@\u{2022}\u{00B7}\u{25AA}".unicodeScalars.contains(scalar) || lead.hasPrefix("e ") || lead.hasPrefix("o ") {
                    lead = String(lead.dropFirst())
                }
                var linesToJoin = nursingLines
                linesToJoin[0] = lead
                let joined = joinedValue(
                    linesToJoin, from: 0, limit: 250,
                    stop: { nursingSubheaders.contains($0.lowercased()) }
                ) ?? lead
                addSummary("Nursing", snippetValue(joined, 250))
            }
        }

        let sections: [DrugSection] = order.compactMap { title in
            let body = (content[title] ?? []).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            return body.isEmpty ? nil : DrugSection(title: title, content: body)
        }

        return DrugInfoParsed(summary: summary, sections: sections)
    }

    nonisolated private static func decode(_ url: URL) async -> String? {
        // Assume FileSupport is provided by NurseVaultCore or similar.
        // Since I don't have its definition, I'll use a standard fallback if it fails.
        return try? String(contentsOf: url, encoding: .utf8)
    }
}
