import Foundation
import Observation
import NurseVaultCore

/// One bundled PDF reference book.
///
/// Books ship in a `Books/` folder resource (classic folder reference, like
/// `DrugInfo/` and `MerckTopics/`) described by an optional pre-generated
/// `books_index.json` — see `scripts/build_books_index.py` and the schema in
/// `loadFromIndex(in:)` below. Without an index the library falls back to a
/// directory scan (title from the file stem, id from a content fingerprint).
struct PdfBookEntry: Identifiable, Hashable, Sendable {
    /// Stable content identity (SHA-1 prefix). Doubases as the key for the
    /// on-device extracted-text cache, so a re-packaged book never serves
    /// stale page text.
    let id: String
    let title: String
    let author: String
    /// Browsing category (e.g. "Pharmacology", "Critical Care"). May be empty.
    let subject: String
    let edition: String
    let year: String
    /// Path of the PDF relative to `Books/`.
    let relativePath: String
    /// Optional precomputed page text (form-feed separated) relative to
    /// `Books/`; produced by `build_books_index.py --with-text`. When nil or
    /// missing, text is extracted from the PDF on first use and disk-cached.
    let textRelativePath: String?
    /// Page count when known at packaging time; 0 means "unknown" and is
    /// filled in lazily after the first extraction (see `pageCount(for:)`).
    let pageCount: Int
    let fileSize: Int
    /// Folded (case/diacritic-insensitive) title + author + subject + edition
    /// + year, precomputed at load time for instant name search.
    let searchName: String
}

/// One row of book search results — a book, optionally pinned to a page.
struct PdfBookSearchHit: Identifiable, Hashable, Sendable {
    let entry: PdfBookEntry
    /// 1-based page where the match was found; nil for name/title hits.
    let page: Int?
    var snippet: String?

    var id: String { "\(entry.id)#p\(page ?? 0)" }
}

/// Loads and searches bundled PDF reference books.
///
/// Design notes (see CODE_AUDIT.md 2026-12-09, §4 — retrieval latency):
/// - Page text is resolved once per book and cached twice: on disk (extraction
///   result, survives launches) and in memory (raw + pre-folded pages under
///   `AppLimits.maxBookTextCacheBytes`, so queries never re-read or re-fold).
/// - Content search scans the *cached folded pages* in memory. With a handful
///   of books that is milliseconds; if the collection ever grows past that,
///   swap in a token index — the hit shape and call sites don't change.
/// - Extraction is deduplicated per book via `textTasks`, so a search and a
///   reader open racing on the same book extract exactly once.
@MainActor
@Observable
final class PdfBookLibrary {

    /// Every book, sorted by subject then title.
    private(set) var entries: [PdfBookEntry] = []
    /// True while the first background load is running.
    private(set) var isLoading = false
    /// True when no `Books/` resource (or no PDFs in it) is in this build.
    private(set) var isMissing = false

    @ObservationIgnored private let directoryURL: URL?

    /// Per-book text (raw + folded pages), byte-budgeted LRU.
    private struct CachedBookText: Sendable {
        let raw: String
        let foldedPages: [String]
        var bytes: Int {
            raw.utf8.count + foldedPages.reduce(0) { $0 + $1.utf8.count }
        }
    }
    @ObservationIgnored private var textCache: [String: CachedBookText] = [:]
    @ObservationIgnored private var textCacheOrder: [String] = []
    @ObservationIgnored private var textCacheBytes = 0
    /// In-flight text resolutions — dedupes concurrent extraction of one book.
    @ObservationIgnored private var textTasks: [String: Task<CachedBookText?, Never>] = [:]
    /// Page counts learned from extraction for entries packaged with 0.
    @ObservationIgnored private var learnedPageCounts: [String: Int] = [:]

    /// Maximum content-search hits kept per book (books can match on many
    /// pages; the browse list wants a taste, not a table of contents).
    /// `nonisolated`: the pure page scanner reads it off the main actor.
    nonisolated private static let maxContentHitsPerBook = 3

    init(bundle: Bundle = .main) {
        directoryURL = bundle.resourceURL?.appendingPathComponent("Books")
    }

    // MARK: - Loading

    func loadIfNeeded() {
        guard !isLoading, entries.isEmpty, !isMissing else { return }
        isLoading = true
        let directory = directoryURL
        Task { @MainActor in
            let built = await Self.loadFromIndex(in: directory)
            isLoading = false
            if built.isEmpty {
                isMissing = true
                #if DEBUG
                NSLog("NurseVault (books): no PDF books found in bundle — Books feature stays hidden.")
                #endif
            } else {
                entries = built
                // Drop extracted-text caches for books that no longer ship
                // (audit 2026-12-12 N-4). Only on a successful load — a
                // transient scan failure must not wipe good caches.
                PdfBookTextStore.prune(keeping: Set(built.map(\.id)))
                #if DEBUG
                NSLog("NurseVault (books): loaded \(built.count) PDF books.")
                #endif
            }
        }
    }

    /// Index schema (written by `scripts/build_books_index.py`, version 1):
    ///
    ///     {"version": 1, "entries": [
    ///       {"id": "ab12…", "title": "…", "author": "…", "subject": "…",
    ///        "edition": "…", "year": "…", "relative_path": "Book.pdf",
    ///        "text_relative_path": "Book.pages.txt",   // optional
    ///        "page_count": 512, "file_size": 12345678} // optional
    ///     ]}
    ///
    /// Entries whose PDF is absent from the bundle are skipped (the index may
    /// ship ahead of the data).
    nonisolated private static func loadFromIndex(in directory: URL?) async -> [PdfBookEntry] {
        guard let directory else { return [] }
        let fm = FileManager.default
        let indexPath = directory.appendingPathComponent("books_index.json")
        if let indexData = try? Data(contentsOf: indexPath),
           let indexObj = try? JSONSerialization.jsonObject(with: indexData) as? [String: Any],
           let entriesArray = indexObj["entries"] as? [[String: Any]] {
            var entries: [PdfBookEntry] = []
            for item in entriesArray {
                guard let id = item["id"] as? String,
                      let title = item["title"] as? String,
                      let relativePath = item["relative_path"] as? String else { continue }
                let pdfURL = directory.appendingPathComponent(relativePath)
                guard fm.fileExists(atPath: pdfURL.path) else { continue }
                let author = item["author"] as? String ?? ""
                let subject = item["subject"] as? String ?? ""
                let edition = item["edition"] as? String ?? ""
                let year = item["year"] as? String ?? ""
                let textRelativePath = item["text_relative_path"] as? String
                let pageCount = item["page_count"] as? Int ?? 0
                let fileSize = item["file_size"] as? Int ?? fileSize(of: pdfURL)
                entries.append(PdfBookEntry(
                    id: id, title: title, author: author, subject: subject,
                    edition: edition, year: year, relativePath: relativePath,
                    textRelativePath: textRelativePath, pageCount: pageCount,
                    fileSize: fileSize,
                    searchName: makeSearchName(
                        title: title, author: author, subject: subject,
                        edition: edition, year: year)
                ))
            }
            if !entries.isEmpty {
                return sortBySubjectThenTitle(entries)
            }
        }
        // Fallback: scan the folder for PDFs.
        return await directoryScan(in: directory)
    }

    /// Fallback loader — flat `Books/*.pdf` layout. Title is the file stem;
    /// a sibling `<stem>.pages.txt` (the `--with-text` convention) is picked
    /// up automatically. Ids are cheap content fingerprints (see below), so
    /// the disk text cache still invalidates correctly when a book is
    /// re-packaged under the same file name.
    nonisolated private static func directoryScan(in directory: URL) async -> [PdfBookEntry] {
        guard let files = try? FileManager.default.contentsOfDirectory(
            at: directory,
            includingPropertiesForKeys: [.fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }

        // Hoisted out of the `for` header: closure chains inside for-in
        // sequences parse ambiguously (the body brace attaches to the last
        // closure instead of the loop).
        let pdfFiles = files
            .filter { $0.pathExtension.lowercased() == "pdf" }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }

        var entries: [PdfBookEntry] = []
        for file in pdfFiles {
            let title = file.deletingPathExtension().lastPathComponent
            let size = (try? file.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
            let id = contentFingerprint(of: file, size: size) ?? title
            let textFileName = "\(title).pages.txt"
            let hasPrecomputedText = FileManager.default.fileExists(
                atPath: directory.appendingPathComponent(textFileName).path)
            entries.append(PdfBookEntry(
                id: id,
                title: title,
                author: "",
                subject: "",
                edition: "",
                year: "",
                relativePath: file.lastPathComponent,
                textRelativePath: hasPrecomputedText ? textFileName : nil,
                pageCount: 0,
                fileSize: size,
                searchName: makeSearchName(title: title, author: "", subject: "", edition: "", year: "")
            ))
        }
        return sortBySubjectThenTitle(entries)
    }

    /// Cheap stable content identity for index-less books: SHA-1 (first 12
    /// hex chars — same helper the Merck index uses) over the file's first
    /// 1 MB + last 1 MB + byte size. Not a cryptographic statement — a cache
    /// key for immutable bundled resources; reading whole 100 MB PDFs just to
    /// hash them is the one thing this deliberately avoids.
    nonisolated private static func contentFingerprint(of url: URL, size: Int) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        let edge = 1024 * 1024
        var data = Data()
        if size <= 2 * edge {
            data = (try? handle.readToEnd()) ?? Data()
        } else {
            data = (try? handle.read(upToCount: edge)) ?? Data()
            try? handle.seek(toOffset: UInt64(max(0, size - edge)))
            data.append((try? handle.read(upToCount: edge)) ?? Data())
        }
        data.append(String(size).data(using: .utf8) ?? Data())
        return data.sha1_12()
    }

    // MARK: - Search

    /// Title/author/subject hits — in-memory, instant.
    func nameHits(for query: String) -> [PdfBookSearchHit] {
        let needle = VaultSearch.normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !needle.isEmpty else { return [] }
        return entries
            .filter { $0.searchName.contains(needle) }
            .map { PdfBookSearchHit(entry: $0, page: nil) }
    }

    /// Page-aware content hits across every book. Resolves each book's text
    /// (precomputed → disk cache → PDFKit extraction, deduplicated) and scans
    /// its folded pages in memory. First run pays extraction once per book;
    /// later runs are milliseconds.
    func contentHits(for query: String) async -> [PdfBookSearchHit] {
        await contentHits(for: query, books: entries)
    }

    /// Content hits scoped to a single book (the reader's "Find in book").
    func contentHits(for query: String, book entry: PdfBookEntry) async -> [PdfBookSearchHit] {
        await contentHits(for: query, books: [entry])
    }

    private func contentHits(for query: String, books: [PdfBookEntry]) async -> [PdfBookSearchHit] {
        let needle = VaultSearch.normalize(query.trimmingCharacters(in: .whitespacesAndNewlines))
        guard needle.count >= AppLimits.minContentSearchLength, !needle.isEmpty else { return [] }

        var hits: [PdfBookSearchHit] = []
        await withTaskGroup(of: [PdfBookSearchHit].self) { group in
            for book in books {
                group.addTask {
                    guard let text = await self.resolveText(for: book) else { return [] }
                    // Folding + substring scanning is the CPU-heavy part —
                    // keep it off the main actor even when text is cached.
                    let bookHits = await Task.detached(priority: .userInitiated) {
                        Self.scanPageText(text.foldedPages, entry: book, needle: needle)
                    }.value
                    return bookHits
                }
            }
            for await bookHits in group {
                hits.append(contentsOf: bookHits)
            }
        }
        return hits
    }

    /// Pure page scanner: first `maxContentHitsPerBook` matching pages, with
    /// snippets windowed around the match. Deterministic (page order).
    nonisolated private static func scanPageText(
        _ foldedPages: [String],
        entry: PdfBookEntry,
        needle: String
    ) -> [PdfBookSearchHit] {
        var hits: [PdfBookSearchHit] = []
        for (index, folded) in foldedPages.enumerated() {
            guard let match = folded.range(of: needle) else { continue }
            hits.append(PdfBookSearchHit(
                entry: entry,
                page: index + 1,
                snippet: VaultSearch.snippet(
                    in: folded,
                    matchStart: folded.distance(from: folded.startIndex, to: match.lowerBound),
                    matchEnd: folded.distance(from: folded.startIndex, to: match.upperBound)
                )
            ))
            if hits.count >= maxContentHitsPerBook { break }
        }
        return hits
    }

    // MARK: - Text resolution

    /// Full page text for a book (form-feed separated), resolving through:
    /// memory cache → precomputed file → disk cache → PDFKit extraction.
    func text(for entry: PdfBookEntry) async -> String? {
        await resolveText(for: entry)?.raw
    }

    /// Single page (1-based) of a book's text.
    func pageText(for entry: PdfBookEntry, page: Int) async -> String? {
        guard let raw = await resolveText(for: entry)?.raw else { return nil }
        let pages = PdfBookTextStore.splitPages(raw)
        guard page >= 1, page <= pages.count else { return nil }
        return pages[page - 1]
    }

    private func resolveText(for entry: PdfBookEntry) async -> CachedBookText? {
        // Memory cache hit — refresh recency.
        if let cached = textCache[entry.id] {
            textCacheOrder.removeAll { $0 == entry.id }
            textCacheOrder.append(entry.id)
            return cached
        }
        // Someone is already resolving this book — join them.
        if let inFlight = textTasks[entry.id] {
            return await inFlight.value
        }

        let directory = directoryURL
        let task = Task.detached(priority: .userInitiated) { () -> CachedBookText? in
            guard let raw = Self.loadOrExtractText(entry: entry, directory: directory) else { return nil }
            let pages = PdfBookTextStore.splitPages(raw)
            let folded = pages.map { VaultSearch.normalize($0) }
            return CachedBookText(raw: raw, foldedPages: folded)
        }
        textTasks[entry.id] = task
        let resolved = await task.value
        textTasks[entry.id] = nil

        if let resolved {
            insertIntoTextCache(resolved, for: entry)
        }
        return resolved
    }

    /// Precomputed file → disk cache → extract-and-cache. Runs off the main
    /// actor (called inside a detached task); all I/O is synchronous there.
    nonisolated private static func loadOrExtractText(entry: PdfBookEntry, directory: URL?) -> String? {
        guard let directory else { return nil }

        // 1. Precomputed page text packaged next to the PDF.
        if let relative = entry.textRelativePath {
            let url = directory.appendingPathComponent(relative)
            if let text = try? String(contentsOf: url, encoding: .utf8),
               !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return text
            }
        }

        // 2. Extraction cache from a previous launch.
        if let cached = PdfBookTextStore.loadCachedText(bookID: entry.id),
           !cached.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return cached
        }

        // 3. Extract from the PDF and persist for next time.
        let pdfURL = directory.appendingPathComponent(entry.relativePath)
        guard let text = PdfBookTextStore.extractText(pdfURL: pdfURL),
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        PdfBookTextStore.saveText(text, bookID: entry.id)
        return text
    }

    private func insertIntoTextCache(_ cached: CachedBookText, for entry: PdfBookEntry) {
        // Learn the page count for entries packaged without one.
        if entry.pageCount == 0 {
            let count = PdfBookTextStore.pageCount(of: cached.raw)
            if count > 0 { learnedPageCounts[entry.id] = count }
        }
        // Pathological single-book-over-budget: usable, never cached.
        guard cached.bytes <= AppLimits.maxBookTextCacheBytes else { return }

        textCache[entry.id] = cached
        textCacheOrder.removeAll { $0 == entry.id }
        textCacheOrder.append(entry.id)
        textCacheBytes += cached.bytes
        while textCacheBytes > AppLimits.maxBookTextCacheBytes,
              let oldest = textCacheOrder.first, oldest != entry.id {
            textCacheOrder.removeFirst()
            if let evicted = textCache[oldest] {
                textCacheBytes -= evicted.bytes
                textCache[oldest] = nil
            }
        }
    }

    // MARK: - Accessors

    func pdfURL(for entry: PdfBookEntry) -> URL? {
        directoryURL?.appendingPathComponent(entry.relativePath)
    }

    /// Page count — from the index when packaged, otherwise learned from the
    /// first extraction. 0 means unknown.
    func pageCount(for entry: PdfBookEntry) -> Int {
        learnedPageCounts[entry.id] ?? entry.pageCount
    }

    /// Books grouped by subject for the browse list (safe against duplicate
    /// keys, mirroring the Merck/DSM grouping).
    func entriesBySubject() -> [String: [PdfBookEntry]] {
        var groups: [String: [PdfBookEntry]] = [:]
        for entry in entries {
            let key = entry.subject.isEmpty ? "Books" : entry.subject
            groups[key, default: []].append(entry)
        }
        let sortedKeys = groups.keys.sorted {
            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
        }
        var sortedGroups: [String: [PdfBookEntry]] = [:]
        for key in sortedKeys {
            sortedGroups[key] = groups[key] ?? []
        }
        return sortedGroups
    }

    // MARK: - Helpers

    nonisolated private static func makeSearchName(
        title: String, author: String, subject: String, edition: String, year: String
    ) -> String {
        VaultSearch.normalize(
            [title, author, subject, edition, year]
                .filter { !$0.isEmpty }
                .joined(separator: " ")
        )
    }

    nonisolated private static func sortBySubjectThenTitle(_ entries: [PdfBookEntry]) -> [PdfBookEntry] {
        entries.sorted { lhs, rhs in
            if lhs.subject == rhs.subject {
                return lhs.title.localizedCaseInsensitiveCompare(rhs.title) == .orderedAscending
            }
            return lhs.subject.localizedCaseInsensitiveCompare(rhs.subject) == .orderedAscending
        }
    }

    nonisolated private static func fileSize(of url: URL) -> Int {
        (try? url.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0
    }
}
