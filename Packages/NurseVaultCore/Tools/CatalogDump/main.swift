import Foundation
import NurseVaultCore

// MARK: - CatalogDump
//
// Prints WatchCalculatorCatalog as JSON on stdout — the input for
// scripts/generate_calc_intents.py:
//
//   swift run --package-path Packages/NurseVaultCore CatalogDump \
//     | python3 scripts/generate_calc_intents.py
//
// Reading the compiled catalog (rather than parsing Swift source) means the
// generator can never drift from the specs.

private struct FieldDump: Encodable {
    let id: String
    let label: String
    /// "number" | "choice" | "multiChoice"
    let kind: String
    let unit: String?
    let options: [String]?
    let placeholder: String?
}

private struct SpecDump: Encodable {
    let id: String
    let title: String
    let category: String
    let formulaNote: String
    let fields: [FieldDump]
}

private func dump(_ field: CalcField) -> FieldDump {
    switch field.kind {
    case .number(let unit):
        FieldDump(id: field.id, label: field.label, kind: "number",
                  unit: unit, options: nil, placeholder: field.placeholder)
    case .choice(let options):
        FieldDump(id: field.id, label: field.label, kind: "choice",
                  unit: nil, options: options, placeholder: nil)
    case .multiChoice(let options):
        FieldDump(id: field.id, label: field.label, kind: "multiChoice",
                  unit: nil, options: options, placeholder: nil)
    }
}

private let specs: [SpecDump] = WatchCalculatorCatalog.all.map { spec in
    SpecDump(id: spec.id, title: spec.title, category: spec.category,
             formulaNote: spec.formulaNote, fields: spec.fields.map(dump))
}

do {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(specs)
    // String(decoding:) never fails — no force-unwrap, no exit path.
    print(String(decoding: data, as: UTF8.self))
}
