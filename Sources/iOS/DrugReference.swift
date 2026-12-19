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
    /// In-flight parses keyed by entry id, so concurrent requests for the
    /// same drug (card + grounding) decode and parse only once.
    @ObservationIgnored private var inflightParses: [String: Task<DrugInfoParsed?, Never>] = [:]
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
        // Folder-name tie-break keeps entry order deterministic when two
        // cards share a drug name (e.g. salt variants).
        entries.sort {
            let byName = $0.drugName.localizedCaseInsensitiveCompare($1.drugName)
            return byName != .orderedSame ? byName == .orderedAscending : $0.folderName < $1.folderName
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
                let brand = trimmed.dropFirst(2)
                    .trimmingCharacters(in: .whitespaces)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ","))
                if !brand.isEmpty, !brands.contains(brand) { brands.append(brand) }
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
        if let inflight = inflightParses[entry.id] {
            return await inflight.value
        }
        guard entry.hasInfo, let directoryURL else { return nil }
        let fileURL = directoryURL
            .appendingPathComponent(entry.folderName)
            .appendingPathComponent("drug-information.txt")
        let task = Task<DrugInfoParsed?, Never> {
            guard let text = await Self.decode(fileURL) else { return nil }
            // Detached so the (pure, Sendable in/out) parse never runs on
            // the main actor — a cold grounding question parses ~12 monographs.
            let parsed = await Task.detached(priority: .userInitiated) {
                DrugInfoParser.parse(text)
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
        inflightParses[entry.id] = task
        let parsed = await task.value
        inflightParses[entry.id] = nil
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
    nonisolated private static func decode(_ url: URL) async -> String? {
        try? String(contentsOf: url, encoding: .utf8)
    }
}
