import SwiftUI
import NurseVaultCore

// MARK: - Clinical calculators on the watch
//
// Native calculator screens driven entirely by `WatchCalculatorCatalog` in
// NurseVaultCore (formulas transcribed from, and verified against, the Merck
// Manual sources — see each spec's `formulaNote`). Since the Part B Phase 3
// cutover (v5.17.0) this is the same full 172-spec native catalog the iPhone
// renders — the HTML/WebView path is gone from both platforms. Adding a
// calculator = adding one spec to the catalog; this UI needs no changes.

/// Browsable, searchable list of the native calculators, grouped by category.
struct WatchCalculatorListView: View {
    @State private var searchText = ""

    private var grouped: [(category: String, specs: [WatchCalculatorSpec])] {
        let filtered = searchText.trimmingCharacters(in: .whitespaces).isEmpty
            ? WatchCalculatorCatalog.all
            : WatchCalculatorCatalog.all.filter {
                $0.title.localizedCaseInsensitiveContains(searchText)
                    || $0.category.localizedCaseInsensitiveContains(searchText)
            }
        let dict = Dictionary(grouping: filtered, by: \.category)
        return dict.keys.sorted().map { ($0, dict[$0]!.sorted { $0.title < $1.title }) }
    }

    var body: some View {
        List {
            if grouped.isEmpty {
                Section {
                    Text(searchText.isEmpty
                         ? "No calculators available."
                         : "No matches for “\(searchText)”.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(grouped, id: \.category) { group in
                    Section(group.category) {
                        ForEach(group.specs) { spec in
                            NavigationLink(value: spec) {
                                Text(spec.title)
                                    .font(.footnote)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Calculators")
        .searchable(text: $searchText, prompt: "Calculator")
        .safeAreaInset(edge: .bottom) {
            Text("\(WatchCalculatorCatalog.all.count) native calculators — the same catalog as on iPhone.")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity)
                .background(.regularMaterial)
        }
    }
}

/// One calculator: input form on top, live results below. Thin wrapper
/// over the shared `NativeCalculatorDetailView` so watch and iPhone render
/// the same specs identically.
struct WatchCalculatorDetailView: View {
    let spec: WatchCalculatorSpec

    var body: some View {
        NativeCalculatorDetailView(spec: spec)
    }
}
