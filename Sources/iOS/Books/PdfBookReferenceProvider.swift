import Foundation
import NurseVaultLLM

/// Bridges bundled PDF books into the assistant's grounding layer.
///
/// Candidate documents are built from the *pages that matched* the question
/// (via the library's page-aware content search), merged into budget-sized
/// sections titled "Page N" / "Pages N–M". Books whose text never matches are
/// omitted entirely: the ranker would drop their sections anyway, and an
/// honest ungrounded fallback beats padding the prompt with title pages.
///
/// Cost profile: `contentHits` scans cached, pre-folded page text (see
/// `PdfBookLibrary`), so grounding adds milliseconds per question after a
/// book's first resolution — no per-query PDF extraction on the hot path.
@MainActor
final class PdfBookReferenceProvider: ReferenceProviding {
    /// Matches `RetrievalConfig.maxSectionChars` so ranker-side truncation
    /// rarely kicks in for book sections.
    static let sectionCharBudget = 2_600

    private let library: PdfBookLibrary

    init(library: PdfBookLibrary) {
        self.library = library
    }

    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] {
        let hits = await library.contentHits(for: query)
        guard !hits.isEmpty else { return [] }

        // Group matched pages per book, preserving first-seen order.
        var order: [String] = []
        var pagesByBook: [String: [Int]] = [:]
        var entriesById: [String: PdfBookEntry] = [:]
        for hit in hits {
            guard let page = hit.page else { continue }
            if pagesByBook[hit.entry.id] == nil {
                order.append(hit.entry.id)
                entriesById[hit.entry.id] = hit.entry
            }
            pagesByBook[hit.entry.id, default: []].append(page)
        }

        var documents: [ReferenceDocument] = []
        for bookID in order.prefix(max(1, limit)) {
            guard let entry = entriesById[bookID],
                  let raw = await library.text(for: entry) else { continue }
            let pages = PdfBookTextStore.splitPages(raw)
            guard !pages.isEmpty else { continue }

            // Merge matched pages into consecutive, budget-sized sections.
            let matched = Set(pagesByBook[bookID] ?? []).sorted()
            var sections: [ReferenceSection] = []
            var run: [Int] = []
            var runChars = 0

            func flushRun() {
                guard let first = run.first, let last = run.last else { return }
                let text = (first...last).compactMap { page -> String? in
                    page >= 1 && page <= pages.count ? pages[page - 1] : nil
                }.joined(separator: "\n\n")
                guard !text.isEmpty else { return }
                let title = first == last ? "Page \(first)" : "Pages \(first)–\(last)"
                sections.append(ReferenceSection(title: title, text: text))
                run.removeAll()
                runChars = 0
            }

            for page in matched {
                guard page >= 1, page <= pages.count else { continue }
                let chars = pages[page - 1].count
                if !run.isEmpty && runChars + chars > Self.sectionCharBudget {
                    flushRun()
                }
                run.append(page)
                runChars += chars
                // A single page larger than 2× the budget still ships — the
                // ranker truncates with a marker, and dropping a dosage page
                // entirely would be worse than showing most of it.
                if runChars > Self.sectionCharBudget * 2 {
                    flushRun()
                }
            }
            flushRun()
            guard !sections.isEmpty else { continue }

            documents.append(ReferenceDocument(
                id: entry.id,
                title: entry.title,
                alternateNames: [entry.title, entry.author].filter { !$0.isEmpty },
                sections: sections
            ))
        }
        return documents
    }
}
