import Foundation
import OSLog
#if canImport(PDFKit)
import PDFKit
#endif

/// One document's cached searchable file content, keyed by document ID.
internal struct SearchEntry {
    var fingerprint: String
    var content: String
}

extension VaultDoc {
    /// A lightweight, stable identity used to key the search cache.
    ///
    /// Uses the object ID's URI representation (the persistent-ID
    /// lightweight value was removed from the Core Data API in recent
    /// SDKs). `nil` for unsaved, temporary IDs.
    var cacheID: URL? {
        guard !objectID.isTemporaryID else { return nil }
        return objectID.uriRepresentation()
    }
}

/// Cross-document search.
///
/// Matches on a document's title, file name, and notes — and, for PDFs
/// and text files, on the *content* of the file itself. PDF text is
/// extracted with PDFKit in the background, cached in memory, and persisted
/// on the document (`extractedText`) so it is not re-extracted on every
/// launch. Searches stay responsive even as the vault grows.
public enum VaultSearch {

    /// The largest PDF we'll extract searchable text from. Bigger files
    /// (usually scans) rarely have a useful text layer anyway.
    public static let maxPDFSearchBytes = 16 * 1024 * 1024

    /// Folds a string so comparisons ignore case and accents.
    public static func normalize(_ string: String) -> String {
        string.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: .current)
    }

    /// A cheap identifier of everything that can change in a document.
    /// Used to tell when cached content needs rebuilding.
    /// Stable per-document fingerprint used to key the search cache; a doc
    /// whose fingerprint is unchanged can reuse its cached index entry.
    public static func fingerprint(for doc: VaultDoc) -> String {
        [
            doc.title ?? "",
            doc.noteText ?? "",
            doc.fileName ?? "",
            doc.addedDate.map { String($0.timeIntervalSince1970) } ?? ""
        ]
        .joined(separator: "\u{1F}")
    }

    /// Decodes a text file's contents for searching.
    nonisolated public static func text(from data: Data?) -> String {
        FileSupport.text(from: data) ?? ""
    }

    /// Extracts all the text in a PDF, page by page.
    ///
    /// Checks `Task.isCancelled` per page: the caller may run this in a
    /// `Task.detached` (which does not inherit cancellation of the task that
    /// spawned it), and a cancelled outer task still waits on the detached
    /// `.value` — the per-page check is the only way the extraction can stop
    /// early when its document is deleted mid-run.
    nonisolated public static func pdfText(from data: Data) -> String {
        #if canImport(PDFKit)
        guard let document = PDFDocument(data: data) else { return "" }
        let pageLimit = min(document.pageCount, 500)
        var pages: [String] = []
        for index in 0..<pageLimit {
            if Task.isCancelled { break }
            if let page = document.page(at: index), let text = page.string {
                pages.append(text)
            }
        }
        return pages.joined(separator: "\n")
        #else
        return ""
        #endif
    }
}

extension Library {
    nonisolated private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "Search")

    /// Upper bound (characters) on the extracted text persisted to a document.
    /// Bounds the synced `extractedText` attribute so one huge PDF can't grow
    /// it without limit; content search beyond this window remains available
    /// through the in-memory cache for the session (audit §5.2/§7.3).
    static let maxPersistedExtractedTextChars = 2 * 1024 * 1024

    /// Keeps the in-memory search cache in sync with `docs`.
    ///
    /// All state it touches is MainActor-isolated (this is an extension of
    /// the `@MainActor` `Library`), so no explicit locking is needed; CPU
    /// work is handed to nonisolated async helpers instead.
    internal func maintainSearchIndex() async {
        // Skip redundant full-index passes: rapid saves/import/moves coalesce.
        let now = Date()
        if let last = lastIndexTimestamp, now.timeIntervalSince(last) < 3 {
            return
        }
        
        let liveIDs = Set(docs.compactMap(\.cacheID))

        // Evict stale entries and prune inflight set.
        pruneSearchIndex(liveIDs: liveIDs)

        // Process each document. CPU-heavy decode/normalization work is handed
        // to a nonisolated async helper so it runs off the main actor.
        for doc in docs {
            guard let id = doc.cacheID else { continue }
            let fingerprint = VaultSearch.fingerprint(for: doc)

            if searchCacheIsCurrent(id: id, fingerprint: fingerprint) {
                continue
            }

            // Classify without touching `doc.fileData`: it is an external
            // binary attribute, so even a nil-check would force Core Data to
            // read up to 48 MB of SQLite blob per stale document on the main
            // actor (audit §7.4). Imports always set fileName/mimeType; only
            // notes leave both unset.
            let kind = DocKind.kind(
                mimeType: doc.mimeType,
                fileName: doc.fileName,
                hasFile: doc.fileName != nil || doc.mimeType != nil
            )
            switch kind {
            case .text:
                // When the text was already extracted in a previous run, reuse
                // the persisted copy and skip the decode entirely.
                let persisted = doc.extractedText ?? ""
                let content: String
                if !persisted.isEmpty {
                    content = persisted
                } else {
                    let fileData = doc.fileData
                    let decoded = await Self.decodeTextOffMain(fileData)
                    // The document may have been deleted while the decode was
                    // running off the main actor; don't persist or index it.
                    if !decoded.isEmpty, documentStillExists(id) {
                        persistExtractedText(decoded, for: doc)
                    }
                    content = decoded
                }
                if documentStillExists(id) {
                    let normalized = await Self.normalizeSearchContent(content)
                    setSearchCacheEntry(SearchEntry(fingerprint: fingerprint, content: normalized), for: id)
                }
            case .pdf:
                let persisted = doc.extractedText ?? ""
                if !persisted.isEmpty {
                    // Already extracted in a previous run — seed the cache
                    // from it instead of re-running PDFKit on every launch.
                    let normalized = await Self.normalizeSearchContent(persisted)
                    if documentStillExists(id) {
                        setSearchCacheEntry(SearchEntry(fingerprint: fingerprint, content: normalized), for: id)
                    }
                } else {
                    // Start with an empty entry so metadata search works
                    // immediately; fill in the PDF text in the background.
                    if documentStillExists(id) {
                        setSearchCacheEntry(SearchEntry(fingerprint: fingerprint, content: ""), for: id)
                        schedulePDFExtraction(for: doc, id: id, fingerprint: fingerprint)
                    }
                }
            case .image, .other, .note:
                // No decodable text content of their own — but imports can
                // carry pre-extracted text on `extractedText` for kinds this
                // classifier calls `.other`, so index that persisted copy
                // instead of dropping it.
                let persisted = doc.extractedText ?? ""
                if documentStillExists(id) {
                    let normalized = await Self.normalizeSearchContent(persisted)
                    setSearchCacheEntry(SearchEntry(fingerprint: fingerprint, content: normalized), for: id)
                }
            }
        }
        // Record completion time for future debounce checks.
        lastIndexTimestamp = Date()
    }

    /// Runs pure string normalization off the main actor. Called with `await`
    /// from `@MainActor` code so the CPU work happens on the cooperative pool.
    nonisolated private static func normalizeSearchContent(_ content: String) async -> String {
        VaultSearch.normalize(content)
    }

    /// Runs text decoding off the main actor.
    nonisolated private static func decodeTextOffMain(_ data: Data?) async -> String {
        VaultSearch.text(from: data)
    }

    /// Guards against a document being deleted while background work is in flight.
    private func documentStillExists(_ id: URL) -> Bool {
        docs.contains { $0.cacheID == id }
    }

    /// Removes stale cache entries and cancels in-flight extractions.
    private func pruneSearchIndex(liveIDs: Set<URL>) {
        for key in searchCache.keys where !liveIDs.contains(key) {
            searchCache[key] = nil
        }
        // Also prune the insertion-order array.
        searchCacheKeysOrder.removeAll { !liveIDs.contains($0) }
        searchInflight.formIntersection(liveIDs)
        // Cancel any extraction still running for a document that's been removed,
        // so its task can't outlive the document and write stale content.
        // (`Task.detached` does not inherit this cancellation, so the
        // completion path also re-checks liveness — see `schedulePDFExtraction`.)
        for (key, task) in inFlightExtractions where !liveIDs.contains(key) {
            task.cancel()
            inFlightExtractions[key] = nil
        }
    }

    /// Returns `true` when the cache already has a fresh entry for `id`.
    /// Evicts stale entries when the cache exceeds its limits.
    private func searchCacheIsCurrent(id: URL, fingerprint: String) -> Bool {
        if let entry = searchCache[id], entry.fingerprint == fingerprint {
            return true
        }
        evictOldestSearchEntries()
        return false
    }

    /// Inserts or replaces a cache entry. Tracks insertion order for
    /// deterministic eviction (uses `searchCacheKeysOrder` rather than
    /// undefined dictionary iteration order).
    private func setSearchCacheEntry(_ entry: SearchEntry, for id: URL) {
        if searchCache[id] == nil {
            searchCacheKeysOrder.append(id)
        }
        searchCache[id] = entry
    }

    /// Persists extracted text on the document so a future launch can seed
    /// the search cache without re-extracting (PDFs) or re-decoding.
    /// Saves only when the stored value actually changes, so repeated index
    /// maintenance never triggers sync churn.
    ///
    /// Refuses to touch a document that was deleted while background work was
    /// in flight: setting an attribute on a deleted managed object raises an
    /// NSException in Core Data.
    private func persistExtractedText(_ text: String, for doc: VaultDoc) {
        guard !doc.isDeleted else { return }
        // Cap the persisted copy so a 500-page extraction can't grow a synced
        // Core Data attribute without bound (audit §7.3/§5.2): title/name
        // search uses the cache; content hits beyond this window are rare.
        let capped = text.count > Self.maxPersistedExtractedTextChars
            ? String(text.prefix(Self.maxPersistedExtractedTextChars))
            : text
        guard (doc.extractedText ?? "") != capped else { return }
        doc.extractedText = capped
        if !save() {
            // The next launch simply re-extracts; the global save-failure UI
            // (driven by `saveFailureCount`) covers user visibility.
            Self.log.debug("Extracted-text persistence failed for a document; will retry on next index pass")
        }
    }

    /// Evicts oldest entries from the search cache when it exceeds limits.
    ///
    /// Evicts by `searchCacheKeysOrder` — the earliest-inserted entries —
    /// rather than arbitrary dictionary iteration order.
    private func evictOldestSearchEntries() {
        // Evict when *either* limit is exceeded. Requiring both (the old
        // behavior) made the byte ceiling unreachable for any vault under the
        // entry cap — extracted text then grew without bound on phones
        // (audit §7.3).
        guard !searchCache.isEmpty else { return }
        
        // Calculate total size
        var totalSize = 0
        for entry in searchCache.values {
            totalSize += entry.content.utf8.count + entry.fingerprint.utf8.count
        }
        
        guard searchCache.count > AppLimits.maxSearchCacheEntries
                || totalSize > AppLimits.maxSearchCacheBytes else { return }
        
        // Evict oldest entries by insertion order — remove 25% of cache.
        let evictionCount = max(searchCache.count / 4, 10)
        for key in searchCacheKeysOrder.prefix(evictionCount) {
            searchCache[key] = nil
        }
        // Prune the order array to match remaining entries.
        searchCacheKeysOrder = searchCacheKeysOrder.filter { searchCache[$0] != nil }
    }

    /// Documents whose title, file name, notes, or file content match `query`.
    public func docs(matching query: String) -> [VaultDoc] {
        let needle = VaultSearch.normalize(
            query.trimmingCharacters(in: .whitespacesAndNewlines)
        )
        guard !needle.isEmpty else { return docs(in: nil as VaultSection?) }

        // No defensive copy: every access here is MainActor-isolated, so the
        // old per-query `mapValues` snapshot was an O(cache) allocation on the
        // main thread for no safety benefit (audit §7.6).
        var matches: [VaultDoc] = []
        
        // Optimize by checking title/filename first (most likely matches)
        for doc in docs {
            let title = doc.title ?? ""
            let fileName = doc.fileName ?? ""
            
            // Quick check on title and filename without normalization
            let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
            if title.localizedCaseInsensitiveContains(trimmedQuery) ||
               fileName.localizedCaseInsensitiveContains(trimmedQuery) {
                matches.append(doc)
                continue
            }
            
            // Fall back to normalized search for content
            var haystack = [title, fileName, doc.noteText ?? ""]
            if let id = doc.cacheID,
               let content = searchCache[id]?.content {
                haystack.append(content)
            }
            let folded = VaultSearch.normalize(haystack.joined(separator: "\n"))
            if folded.range(of: needle) != nil {
                matches.append(doc)
            }
        }
        
        // Sort with priority to title/filename matches
        return matches.sorted { a, b in
            let aTitleMatch = (a.title ?? "").localizedCaseInsensitiveContains(query)
            let bTitleMatch = (b.title ?? "").localizedCaseInsensitiveContains(query)
            if aTitleMatch != bTitleMatch { return aTitleMatch }
            
            let aNameMatch = (a.fileName ?? "").localizedCaseInsensitiveContains(query)
            let bNameMatch = (b.fileName ?? "").localizedCaseInsensitiveContains(query)
            if aNameMatch != bNameMatch { return aNameMatch }
            
            // Fall back to title comparison
            return (a.title ?? "").localizedCompare(b.title ?? "") == .orderedAscending
        }
    }

    private func schedulePDFExtraction(
        for doc: VaultDoc,
        id: URL,
        fingerprint: String
    ) {
        guard
            let data = doc.fileData,
            data.count <= VaultSearch.maxPDFSearchBytes
        else { return }

        guard !searchInflight.contains(id) else { return }
        searchInflight.insert(id)
        let dataCopy = data

        // Track the task so it can be cancelled if its document is removed
        // before extraction finishes (see `pruneSearchIndex`).
        let extraction = Task { @MainActor in
            let extracted = await Task.detached(priority: .utility) {
                VaultSearch.pdfText(from: dataCopy)
            }.value
            // `Task.detached` does not inherit cancellation of this outer task,
            // and the outer task can be cancelled (document deleted) while the
            // detached work runs. Stop before any state write in that case.
            guard !Task.isCancelled else {
                searchInflight.remove(id)
                inFlightExtractions[id] = nil
                return
            }
            let normalized = await Task.detached(priority: .utility) {
                VaultSearch.normalize(extracted)
            }.value
            guard !Task.isCancelled else {
                searchInflight.remove(id)
                inFlightExtractions[id] = nil
                return
            }

            updateSearchCacheAfterPDFExtraction(id: id, fingerprint: fingerprint, content: normalized)

            if !extracted.isEmpty {
                persistExtractedText(extracted, for: doc)
            }
        }

        inFlightExtractions[id] = extraction
    }

    /// Applies a finished PDF extraction to the cache.
    private func updateSearchCacheAfterPDFExtraction(id: URL, fingerprint: String, content: String) {
        searchInflight.remove(id)
        inFlightExtractions[id] = nil
        // The document may have been deleted since extraction started; a
        // pruned cache has no entry to update, so this is a no-op then.
        if let entry = searchCache[id], entry.fingerprint == fingerprint {
            evictOldestSearchEntries()
            searchCache[id]?.content = content
        }
    }
}
