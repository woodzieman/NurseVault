import SwiftUI
import NurseVaultCore

// MARK: - Clinical calculators on the watch
//
// Native calculator screens driven entirely by `WatchCalculatorCatalog` in
// NurseVaultCore (formulas transcribed from, and verified against, the bundled
// Merck dataset — see each spec's `formulaNote`). The iPhone keeps the full
// 174-calculator HTML collection via WKWebView; watchOS has no WKWebView, so
// the curated native set lives here. Adding a calculator = adding one spec to
// the catalog; this UI needs no changes.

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
    }
}

/// One calculator: input form on top, live results below. Recomputes on every
/// keystroke — the specs are pure arithmetic, so there is nothing to debounce.
struct WatchCalculatorDetailView: View {
    let spec: WatchCalculatorSpec

    /// Raw field values keyed by `CalcField.id`; empty = "not entered".
    @State private var inputs: [String: String] = [:]

    var body: some View {
        Form {
            ForEach(spec.fields) { field in
                fieldRow(field)
            }

            Section("Result") {
                if let rows = spec.compute(inputs) {
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(row.label)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Text(row.value)
                                .font(.footnote.weight(.semibold))
                        }
                    }
                } else {
                    Text("Enter values above to calculate.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                // Transparency + safety: show the formula and its source, and
                // never present a result without the verify-per-protocol note.
                Text(spec.formulaNote)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                Text("Reference only — verify against your institution's protocol.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(spec.title)
        .onAppear { seedDefaults() }
    }

    @ViewBuilder
    private func fieldRow(_ field: CalcField) -> some View {
        switch field.kind {
        case .number(let unit):
            Section(header: Text(unit.map { "\(field.label) (\($0))" } ?? field.label)) {
                TextField(field.placeholder ?? "", text: binding(for: field.id))
                    .font(.footnote)
                    .autocorrectionDisabled()
            }
        case .choice(let options):
            Section(header: Text(field.label)) {
                Picker(field.label, selection: choiceBinding(for: field, options: options)) {
                    ForEach(options, id: \.self) { option in
                        Text(option).tag(option)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
        }
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(
            get: { inputs[id] ?? "" },
            set: { inputs[id] = $0 }
        )
    }

    /// Choice fields default to their first option so `compute` never sees a
    /// missing selection.
    private func choiceBinding(for field: CalcField, options: [String]) -> Binding<String> {
        Binding(
            get: { inputs[field.id] ?? options.first ?? "" },
            set: { inputs[field.id] = $0 }
        )
    }

    private func seedDefaults() {
        guard inputs.isEmpty else { return }
        for field in spec.fields {
            if case .choice(let options) = field.kind, let first = options.first {
                inputs[field.id] = first
            }
        }
    }
}