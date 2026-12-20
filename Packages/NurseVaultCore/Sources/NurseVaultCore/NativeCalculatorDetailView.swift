import SwiftUI

/// Native calculator form + live results, driven entirely by a
/// `WatchCalculatorSpec`. Shared by watchOS and iOS/macOS so both surfaces
/// render the same formulas identically. Recomputes on every change — the
/// specs are pure arithmetic, so there is nothing to debounce.
public struct NativeCalculatorDetailView: View {
    public let spec: WatchCalculatorSpec

    /// Raw field values keyed by `CalcField.id`; empty = "not entered".
    @State private var inputs: [String: String] = [:]

    public init(spec: WatchCalculatorSpec) {
        self.spec = spec
    }

    public var body: some View {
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
        .toolbar {
            #if !os(watchOS)
            // Reset between patients without reopening the calculator
            // (audit 4th-pass improvement 15). Watch keeps its cramped
            // single-action UI unchanged.
            ToolbarItem(placement: .cancellationAction) {
                Button("Clear") { inputs = [:] }
                    .disabled(inputs.isEmpty)
                    .accessibilityHint("Clears all entered values")
            }
            #endif
        }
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
                    #if os(iOS)
                    .keyboardType(.decimalPad)
                    #endif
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
        case .multiChoice(let options):
            Section(header: Text(field.label)) {
                ForEach(options, id: \.self) { option in
                    Toggle(option, isOn: multiBinding(for: field.id, options: options, option: option))
                        .font(.footnote)
                }
            }
        }
    }

    private func binding(for id: String) -> Binding<String> {
        Binding(get: { inputs[id] ?? "" }, set: { inputs[id] = $0 })
    }

    /// Choice fields default to their first option so `compute` never sees a
    /// missing selection.
    private func choiceBinding(for field: CalcField, options: [String]) -> Binding<String> {
        Binding(
            get: { inputs[field.id] ?? options.first ?? "" },
            set: { inputs[field.id] = $0 }
        )
    }

    /// Multi-choice values are stored comma-joined in option order.
    private func multiBinding(for id: String, options: [String], option: String) -> Binding<Bool> {
        Binding(
            get: { calcSelected(inputs, id).contains(option) },
            set: { isOn in
                var selected = calcSelected(inputs, id)
                if isOn { selected.insert(option) } else { selected.remove(option) }
                inputs[id] = options.filter { selected.contains($0) }.joined(separator: ",")
            }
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
