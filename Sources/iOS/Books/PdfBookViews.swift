import SwiftUI
import NurseVaultCore
#if canImport(PDFKit)
import PDFKit
#endif

// MARK: - Books library (main entry)

/// The "Books" column: browse bundled PDF reference books by subject, or
/// search titles and (page-aware) content. Mirrors the DSM/Merck browse
/// pattern so the interaction model stays consistent across references.
struct PdfBookLibraryView: View {
    @Environment(PdfBookLibrary.self) private var books

    /// A book chosen from universal search; opened directly when the view
    /// appears, then cleared by the parent via `onEntryOpened`.
    var initialEntry: PdfBookEntry? = nil
    var onEntryOpened: (() -> Void)? = nil

    @State private var searchText = ""
    @State private var contentHits: [PdfBookSearchHit] = []
    @State private var isScanning = false
    @State private var path: [PdfBookEntry] = []

    private var groupedBySubject: [String: [PdfBookEntry]] { books.entriesBySubject() }

    /// Name hits merged over content hits: a content hit carries the page and
    /// snippet (richer row); a name hit adds books the content scan didn't
    /// reach (e.g. not yet extracted, or no text layer).
    private var visibleHits: [PdfBookSearchHit] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        var best: [String: PdfBookSearchHit] = [:]
        for hit in contentHits { best[hit.entry.id] = hit }
        for hit in books.nameHits(for: query) where best[hit.entry.id] == nil {
            best[hit.entry.id] = hit
        }
        return best.values.sorted { lhs, rhs in
            let subject = lhs.entry.subject.localizedCaseInsensitiveCompare(rhs.entry.subject)
            if subject != .orderedSame { return subject == .orderedAscending }
            return lhs.entry.title.localizedCaseInsensitiveCompare(rhs.entry.title) == .orderedAscending
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if !searchText.isEmpty {
                    ForEach(visibleHits) { hit in
                        NavigationLink(value: hit.entry) {
                            PdfBookRow(entry: hit.entry, snippet: hit.snippet, page: hit.page)
                        }
                    }
                    if isScanning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Searching books…")
                        }
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(
                        groupedBySubject.keys.sorted {
                            $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
                        },
                        id: \.self
                    ) { subject in
                        Section(subject) {
                            ForEach(groupedBySubject[subject, default: []]) { entry in
                                NavigationLink(value: entry) {
                                    PdfBookRow(entry: entry)
                                }
                            }
                        }
                    }
                }
            }
            .overlay { emptyState }
            .searchable(text: $searchText, prompt: "Book, author, or content")
            .navigationTitle("Books")
            .navigationDestination(for: PdfBookEntry.self) { entry in
                PdfBookReaderView(entry: entry)
            }
            .task(id: searchText) {
                await runContentSearch()
            }
        }
        .onAppear {
            if let entry = initialEntry {
                path = [entry]
                onEntryOpened?()
            }
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if books.isLoading && books.entries.isEmpty {
            ProgressView("Loading books…")
        } else if books.entries.isEmpty {
            ContentUnavailableView(
                "No Books Bundled",
                systemImage: "book.closed",
                description: Text("This build doesn't include PDF books yet.")
            )
        } else if !searchText.isEmpty && visibleHits.isEmpty && !isScanning {
            ContentUnavailableView.search(text: searchText)
        } else {
            EmptyView()
        }
    }

    /// Debounced page-aware content search (300 ms). The first query per book
    /// may extract its text layer; the "Searching books…" row covers the wait
    /// and the result is disk-cached for every later query.
    private func runContentSearch() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= AppLimits.minContentSearchLength else {
            contentHits = []
            isScanning = false
            return
        }
        isScanning = true
        try? await Task.sleep(nanoseconds: 300_000_000)
        guard !Task.isCancelled else { return }
        let hits = await books.contentHits(for: query)
        guard !Task.isCancelled else { return }
        contentHits = hits
        isScanning = false
    }
}

// MARK: - Book row

struct PdfBookRow: View {
    let entry: PdfBookEntry
    var snippet: String? = nil
    var page: Int? = nil

    @Environment(PdfBookLibrary.self) private var library

    private var metaLine: String {
        var parts: [String] = []
        if !entry.author.isEmpty { parts.append(entry.author) }
        let pages = library.pageCount(for: entry)
        if pages > 0 { parts.append("\(pages) pages") }
        if let page { parts.append("p. \(page)") }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.title)
                .fontWeight(.medium)
            if !metaLine.isEmpty {
                Text(metaLine)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let snippet {
                Text(snippet)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Reader

/// One "go to page" request. The UUID identity makes repeated jumps to the
/// same page re-trigger even though the binding keeps its last value.
struct PageJump: Identifiable {
    let id = UUID()
    /// 1-based printed page number.
    let page: Int
}

/// Book reader: PDFKit display, a go-to-page bar, and an in-book finder that
/// jumps straight to the matching page.
struct PdfBookReaderView: View {
    let entry: PdfBookEntry

    @Environment(PdfBookLibrary.self) private var library

    #if canImport(PDFKit)
    @State private var pdfDocument: PDFDocument?
    #endif
    @State private var loadFailed = false
    @State private var jump: PageJump?
    @State private var pageText = ""
    @State private var showingFinder = false

    private var pageCount: Int {
        #if canImport(PDFKit)
        if let pdfDocument { return pdfDocument.pageCount }
        #endif
        return library.pageCount(for: entry)
    }

    var body: some View {
        content
            .navigationTitle(entry.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    Button {
                        showingFinder = true
                    } label: {
                        Label("Find in Book", systemImage: "magnifyingglass")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !loadFailed { pageBar }
            }
            .sheet(isPresented: $showingFinder) {
                BookFinderSheet(entry: entry) { page in
                    jump = PageJump(page: page)
                    showingFinder = false
                }
            }
            .task {
                await loadDocument()
            }
    }

    @ViewBuilder
    private var content: some View {
        #if canImport(PDFKit)
        if let pdfDocument {
            BookPDFView(document: pdfDocument, jump: $jump)
        } else if loadFailed {
            ContentUnavailableView {
                Label("Can't Open Book", systemImage: "doc.badge.exclamationmark")
            } description: {
                Text(entry.title)
            } actions: {
                Button("Retry") {
                    loadFailed = false
                    Task { await loadDocument() }
                }
            }
        } else {
            ProgressView("Opening book…")
        }
        #else
        ContentUnavailableView(
            "No PDF Support",
            systemImage: "doc.text",
            description: Text("This platform can't display PDF books.")
        )
        #endif
    }

    /// Page-jump bar. Kept as a plain field (not a formatted value) so the
    /// keyboard and validation behave identically on iOS and macOS.
    private var pageBar: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                TextField("Go to page", text: $pageText)
                    #if os(iOS)
                    .keyboardType(.numberPad)
                    #endif
                    .frame(maxWidth: 140)
                    .onSubmit(goToTypedPage)
                if pageCount > 0 {
                    Text("of \(pageCount)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Go") { goToTypedPage() }
                    .disabled(pageText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal)
            .padding(.vertical, 6)
        }
    }

    private func goToTypedPage() {
        guard let typed = Int(pageText.trimmingCharacters(in: .whitespaces)),
              typed >= 1, pageCount > 0, typed <= pageCount else { return }
        jump = PageJump(page: typed)
    }

    private func loadDocument() async {
        #if canImport(PDFKit)
        guard pdfDocument == nil, !loadFailed, let url = library.pdfURL(for: entry) else { return }
        // PDFDocument(url:) opens lazily — pages parse on demand — so even
        // large books open quickly. The open runs on this actor deliberately:
        // the document is a non-Sendable class, and keeping it inside one
        // isolation domain avoids Swift 6 concurrency friction entirely.
        await Task.yield() // let the "Opening book…" spinner render first
        if let document = PDFDocument(url: url) {
            pdfDocument = document
        } else {
            loadFailed = true
        }
        #endif
    }
}

// MARK: - In-book finder

/// "Find in book" sheet: debounced page-aware search over the book's cached
/// text; tapping a result jumps the reader to that page.
private struct BookFinderSheet: View {
    let entry: PdfBookEntry
    let onJump: (Int) -> Void

    @Environment(PdfBookLibrary.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var hits: [PdfBookSearchHit] = []
    @State private var isSearching = false
    @State private var hasSearched = false

    var body: some View {
        NavigationStack {
            List {
                if query.trimmingCharacters(in: .whitespaces).count >= 2 {
                    ForEach(hits) { hit in
                        Button {
                            if let page = hit.page { onJump(page) }
                            dismiss()
                        } label: {
                            finderRow(hit)
                        }
                    }
                    if isSearching {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Searching…")
                        }
                    } else if hasSearched && hits.isEmpty {
                        Text("No matches in this book.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Type at least two characters to search this book.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .searchable(text: $query, prompt: "Search this book")
            .navigationTitle("Find in Book")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task(id: query) {
                await runSearch()
            }
        }
    }

    private func finderRow(_ hit: PdfBookSearchHit) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if let page = hit.page {
                Text("Page \(page)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            if let snippet = hit.snippet {
                Text(snippet)
                    .font(.callout)
                    .lineLimit(3)
            }
        }
        .padding(.vertical, 2)
    }

    private func runSearch() async {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= AppLimits.minContentSearchLength else {
            hits = []
            hasSearched = false
            isSearching = false
            return
        }
        isSearching = true
        // Small debounce so fast typing doesn't launch a scan per keystroke.
        try? await Task.sleep(nanoseconds: 300_000_000)
        guard !Task.isCancelled else { return }
        let found = await library.contentHits(for: trimmed, book: entry)
        guard !Task.isCancelled else { return }
        hits = found
        hasSearched = true
        isSearching = false
    }
}

// MARK: - PDFKit representable

#if canImport(PDFKit)
#if os(macOS)
private struct BookPDFView: NSViewRepresentable {
    let document: PDFDocument
    @Binding var jump: PageJump?

    func makeNSView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = document
        return view
    }

    func updateNSView(_ nsView: PDFView, context: Context) {
        if nsView.document == nil { nsView.document = document }
        context.coordinator.applyJump(jump, to: nsView, document: document)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastJumpID: UUID?
        // @MainActor: PDFView.go(to:) is main-actor isolated, and PDFPage is
        // non-Sendable — creating and consuming the page on the main actor
        // keeps the whole jump inside one isolation domain (Swift 6).
        @MainActor
        func applyJump(_ jump: PageJump?, to view: PDFView, document: PDFDocument) {
            guard let jump, jump.id != lastJumpID,
                  let page = document.page(at: jump.page - 1) else { return }
            lastJumpID = jump.id
            view.go(to: page)
        }
    }
}
#else
private struct BookPDFView: UIViewRepresentable {
    let document: PDFDocument
    @Binding var jump: PageJump?

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.displayDirection = .vertical
        view.document = document
        return view
    }

    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document == nil { uiView.document = document }
        context.coordinator.applyJump(jump, to: uiView, document: document)
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var lastJumpID: UUID?
        // @MainActor: see the macOS twin above.
        @MainActor
        func applyJump(_ jump: PageJump?, to view: PDFView, document: PDFDocument) {
            guard let jump, jump.id != lastJumpID,
                  let page = document.page(at: jump.page - 1) else { return }
            lastJumpID = jump.id
            view.go(to: page)
        }
    }
}
#endif
#endif
