import Foundation
import NurseVaultCore
#if canImport(PDFKit)
import PDFKit
#endif

/// On-device text layer for bundled PDF books.
///
/// Page text for every book uses one representation: page texts joined by a
/// form feed (`\u{0C}`) separator, page 1 first. Two sources feed it:
///
/// 1. **Precomputed** — `scripts/build_books_index.py --with-text` can bake
///    `<book>.pages.txt` next to each PDF at packaging time (zero on-device
///    extraction cost; recommended once the collection grows).
/// 2. **Extracted** — otherwise PDFKit extracts the text layer on first use
///    and the result is cached in Application Support/BookTextCache under the
///    book's content-hash id. Bundled resources are immutable per app
///    version, so a cached extraction never goes stale; a re-packaged book
///    changes the id and simply extracts again.
///
/// Books without a text layer (pure image scans) extract to empty or noise:
/// content search then simply finds nothing for them, while the reader still
/// displays pages normally.
enum PdfBookTextStore {
    /// Separator between page texts in the joined representation.
    static let pageSeparator = "\u{0C}"

    // MARK: - Disk cache

    static func cacheDirectory() -> URL? {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("BookTextCache", isDirectory: true)
    }

    static func cachedTextURL(bookID: String) -> URL? {
        guard let dir = cacheDirectory() else { return nil }
        return dir.appendingPathComponent("\(bookID).pages.txt")
    }

    /// Returns previously extracted page text for `bookID`, if cached.
    static func loadCachedText(bookID: String) -> String? {
        guard let url = cachedTextURL(bookID: bookID) else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }

    /// Deletes cached page text for books that no longer ship (audit
    /// 2026-12-12 N-4). Cache files are keyed by content-hash id, so
    /// re-packaging or removing a book would otherwise orphan its extraction
    /// forever. Called after every library load with the current id set.
    static func prune(keeping bookIDs: Set<String>) {
        guard let directory = cacheDirectory(),
              let files = try? FileManager.default.contentsOfDirectory(
                  at: directory,
                  includingPropertiesForKeys: nil,
                  options: [.skipsHiddenFiles]
              )
        else { return }
        for file in files where file.pathExtension.lowercased() == "txt" {
            let fileBookID = file.deletingPathExtension().lastPathComponent
            if !bookIDs.contains(fileBookID) {
                try? FileManager.default.removeItem(at: file)
            }
        }
    }

    /// Persists extracted page text atomically. Failures are non-fatal: the
    /// text is still usable for the current query, just not cached.
    static func saveText(_ text: String, bookID: String) {
        guard let url = cachedTextURL(bookID: bookID) else { return }
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.data(using: .utf8)?.write(to: url, options: [.atomic])
        } catch {
            // Cache-miss on next launch is an acceptable degradation.
        }
    }

    // MARK: - Extraction

    /// Extracts the text layer with PDFKit, capped at
    /// `AppLimits.maxBookPagesToExtract` pages. Synchronous: callers run it
    /// off the main actor (`PdfBookLibrary` wraps it in a detached task).
    /// Returns nil when PDFKit cannot open the file at all.
    static func extractText(pdfURL: URL) -> String? {
        #if canImport(PDFKit)
        guard let document = PDFDocument(url: pdfURL) else { return nil }
        let pageCount = min(document.pageCount, AppLimits.maxBookPagesToExtract)
        guard pageCount > 0 else { return nil }
        var pages: [String] = []
        pages.reserveCapacity(pageCount)
        for index in 0..<pageCount {
            if Task.isCancelled { break }
            // Empty pages stay in the sequence as empty strings so page
            // numbers stay aligned with the printed book.
            let text = document.page(at: index)?.string ?? ""
            pages.append(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return pages.joined(separator: pageSeparator)
        #else
        return nil
        #endif
    }

    // MARK: - Page math

    /// Splits joined page text back into per-page strings.
    static func splitPages(_ text: String) -> [String] {
        guard !text.isEmpty else { return [] }
        return text.components(separatedBy: String(pageSeparator))
    }

    /// Number of pages in joined page text (1-based; empty text = 0 pages).
    static func pageCount(of text: String) -> Int {
        guard !text.isEmpty else { return 0 }
        return text.components(separatedBy: String(pageSeparator)).count
    }
}
