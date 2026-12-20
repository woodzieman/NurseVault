import SwiftUI
import NurseVaultCore

struct UniversalSearchResultsView: View {
    /// The shared query text. On iPhone the sidebar's field slides off screen
    /// when this column takes over, so the screen carries its own copy of the
    /// field, bound to the same text.
    @Binding var searchText: String
    let results: [SearchResult]
    let isLoadingLibraries: Bool
    /// Active scope (§A-R1). `.all` hides the chip; a scoped Siri search
    /// shows one tap back to every source.
    let scope: SearchScope
    let onClearScope: () -> Void
    let onSelect: (SearchResult) -> Void

    var body: some View {
        VStack(spacing: 8) {
            #if os(iOS)
            VaultSearchField(text: $searchText, focusesOnAppear: true)
            #endif
            if scope != .all {
                // Scoped Siri search (§A-R1): one tap back to every source.
                HStack {
                    Label("Scoped to \(scope.suggestionTitle)",
                          systemImage: "line.3.horizontal.decrease.circle")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Show all", action: onClearScope)
                        .buttonStyle(.borderless)
                }
                .padding(.horizontal)
            }
            resultList
        }
        .navigationTitle("Search Results")
        // Inline (not large) title: on iOS 26 the floating glass back button
        // spills below the navigation bar and overlaps a large title.
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var resultList: some View {
        List {
            if isLoadingLibraries && results.isEmpty {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Loading references...")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else if results.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "magnifyingglass",
                    description: Text("Try a different search term.")
                )
            } else {
                ForEach(results) { result in
                    Button {
                        onSelect(result)
                    } label: {
                        SearchResultRow(result: result)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

struct SearchResultRow: View {
    let result: SearchResult

    var body: some View {
        HStack(spacing: 12) {
            icon
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .fontWeight(.medium)
                Text(category)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    private var icon: some View {
        switch result {
        case .drug: return Image(systemName: "pills")
        .accessibilityHidden(true)
        case .topic: return Image(systemName: "book")
        .accessibilityHidden(true)
        case .dsmTopic: return Image(systemName: "cross.case")
        .accessibilityHidden(true)
        case .book: return Image(systemName: "book.closed")
        .accessibilityHidden(true)
        case .document: return Image(systemName: "doc.text")
        .accessibilityHidden(true)
        }
    }

    private var title: String {
        switch result {
        case .drug(let entry): return entry.drugName
        case .topic(let topic): return topic.title
        case .dsmTopic(let entry): return entry.title
        case .book(let entry): return entry.title
        case .document(let doc): return doc.title ?? "Untitled"
        }
    }

    private var category: String {
        switch result {
        case .drug: return "Drug Reference"
        case .topic: return "Merck Manual"
        case .dsmTopic: return "DSM-5-TR"
        case .book(let entry): return entry.subject.isEmpty ? "Books" : "Books · \(entry.subject)"
        case .document: return "Vault Document"
        }
    }
}
