import SwiftUI
import NurseVaultCore

// MARK: - DSM-5-TR Nursing Reference View (main entry)
/// The "DSM-5-TR" column: browsable by specialty or searchable.
struct DsmManualView: View {
    @Environment(DsmTopicLibrary.self) private var topics

    /// A topic chosen from the universal search; opened (with the list
    /// filtered to it) when the view appears.
    var initialEntry: DsmTopicEntry? = nil
    var onEntryOpened: (() -> Void)? = nil

    @State private var searchText = ""
    @State private var contentHits: [DsmTopicSearchHit] = []
    @State private var isScanning = false
    @State private var path: [DsmTopicEntry] = []

    private var visibleHits: [DsmTopicSearchHit] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        var best: [String: DsmTopicSearchHit] = [:]
        for hit in contentHits { best[hit.id] = hit }
        for hit in topics.nameHits(for: query) {
            if best[hit.id] == nil { best[hit.id] = hit }
        }
        return best.values.sorted {
            $0.entry.specialty.localizedCaseInsensitiveCompare($1.entry.specialty) == .orderedAscending
                || ($0.entry.specialty == $1.entry.specialty &&
                    $0.entry.title.localizedCaseInsensitiveCompare($1.entry.title) == .orderedAscending)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if !searchText.isEmpty {
                    ForEach(visibleHits) { hit in
                        NavigationLink(value: hit.entry) {
                            DsmTopicRow(entry: hit.entry, snippet: hit.snippet)
                        }
                    }
                    if isScanning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Searching content…")
                        }
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(topics.entriesBySpecialty().keys.sorted {
                        $0.localizedCaseInsensitiveCompare($1) == .orderedAscending
                    }, id: \.self) { specialty in
                        let specialtyEntries = topics.entriesBySpecialty()[specialty, default: []]
                        Section(specialty) {
                            ForEach(specialtyEntries) { entry in
                                NavigationLink(value: entry) {
                                    DsmTopicRow(entry: entry)
                                }
                            }
                        }
                    }
                }
            }
            .overlay { emptyState }
            .searchable(text: $searchText, prompt: "Topic, code, or content")
            .navigationTitle("DSM-5-TR")
            .navigationDestination(for: DsmTopicEntry.self) { entry in
                DsmTopicDetailView(entry: entry)
            }
            .task(id: searchText) {
                await runContentSearch()
            }
        }
        .onAppear {
            if let entry = initialEntry {
                // Open the chosen topic and filter the list to it, so going
                // back lands on a short, relevant list.
                searchText = entry.title
                path.append(entry)
                onEntryOpened?()
            }
        }
        .onChange(of: initialEntry) { _, entry in
            // This tab is retained (hidden) when another tab is selected, so
            // `onAppear` doesn't re-fire for a later universal-search choice;
            // react to a new entry arriving while the tab is retained.
            guard let entry else { return }
            searchText = entry.title
            path.append(entry)
            onEntryOpened?()
        }
    }

    // MARK: - Search

    private func runContentSearch() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        // Parity with the Drug/Merck views (audit §5.3): a minimum length keeps
        // single keystrokes from triggering full-content scans, and the debounce
        // + cancellation guard keep stale scans from overwriting newer results.
        guard query.count >= 2 else {
            contentHits = []
            isScanning = false
            return
        }
        isScanning = true
        contentHits = []
        do {
            try await Task.sleep(for: .milliseconds(300))
        } catch {
            return
        }
        let hits = await topics.contentHits(for: query)
        guard !Task.isCancelled else { return }
        contentHits = hits
        isScanning = false
    }

    // MARK: - Empty states

    @ViewBuilder
    private var emptyState: some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if topics.isMissing {
            ContentUnavailableView(
                "DSM-5-TR Reference Unavailable",
                systemImage: "book.pages",
                description: Text("The bundled DSM-5-TR reference wasn't found in this app.")
            )
        } else if query.isEmpty, topics.isLoading {
            ContentUnavailableView(
                "Loading Reference",
                systemImage: "book.pages",
                description: Text("Building the DSM-5-TR index…")
            )
        } else if !query.isEmpty && visibleHits.isEmpty && !isScanning {
            ContentUnavailableView(
                "No Results",
                systemImage: "magnifyingglass",
                description: Text("Try a different search term or browse specialties below.")
            )
        }
    }
}

// MARK: - Topic Row
struct DsmTopicRow: View {
    let entry: DsmTopicEntry
    var snippet: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(entry.displayName)
                .font(.subheadline)
                .lineLimit(2)

            if !entry.specialty.isEmpty {
                Text(entry.specialty)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if let snippet {
                Text(snippet)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Topic Detail
struct DsmTopicDetailView: View {
    let entry: DsmTopicEntry
    @Environment(DsmTopicLibrary.self) private var topics
    @Environment(\.dismiss) private var dismiss

    @State private var fullText: String?
    @State private var isLoading = true

    /// The article body split into paragraphs for lazy rendering (see
    /// `ArticleParagraphs`). DSM articles run up to ~725 KB; a single
    /// `Text` for a string that size — with `.textSelection` and
    /// `.fixedSize` — can hang or blank the view. Paragraphs keep every
    /// layout pass small and lazy.
    @State private var paragraphs: [String] = []

    /// Leading lines that are file metadata, not article content: the
    /// `===` title, `ICD-10-CM:` code (already shown in the header), and the
    /// `DSM-5-TR CONTENT:` generator label (plus the generic Merck-style
    /// header lines, for safety).
    private static let headerStripper = ArticleHeaderStripper(
        headerPrefixes: ["===", "ICD-10-CM:", "DSM-5-TR CONTENT:", "Section:", "Source:", "Retrieved:"]
    )

    var body: some View {
        ScrollView {
            if let text = fullText {
                // LazyVStack as the ScrollView's direct content, so only the
                // paragraphs near the viewport are laid out.
                LazyVStack(alignment: .leading, spacing: 16) {
                    headerView(text)

                    Divider()

                    ForEach(Array(paragraphs.enumerated()), id: \.offset) { _, paragraph in
                        ArticleParagraphText(paragraph: paragraph)
                    }
                }
                .padding()
            } else if isLoading {
                ContentUnavailableView(
                    "Loading",
                    systemImage: "book.pages",
                    description: Text("Loading topic content…")
                )
            } else {
                // The file couldn't be read — say so instead of showing a
                // blank screen.
                ContentUnavailableView(
                    "Unable to Load",
                    systemImage: "book.pages",
                    description: Text("This disorder's content couldn't be read from the app bundle.")
                )
            }
        }
        .navigationTitle(entry.displayName)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task(id: entry) {
            await loadContent()
        }
    }

    private func loadContent() async {
        let text = await topics.fullText(for: entry)
        // `.task(id:)` cancels the previous task run when the destination
        // changes; don't mutate state from a stale load.
        if Task.isCancelled { return }
        fullText = text
        if let text {
            let body = Self.headerStripper.strippingHeaders(from: text)
            paragraphs = ArticleParagraphs.paragraphs(in: body)
        } else {
            paragraphs = []
        }
        isLoading = false
    }

    // MARK: - Header with extracted info
    @ViewBuilder
    private func headerView(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let title = Self.headerStripper.firstLine(startingWith: "===", in: text), !title.isEmpty {
                Button {
                    dismiss()
                } label: {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                .buttonStyle(.plain)
            }

            if !entry.code.isEmpty {
                Text("ICD-10-CM: \(entry.code)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
