import Foundation

// MARK: - names.txt parsing
//
// One implementation of the drug card `names.txt` line rules, shared by
// `DrugLibrary` (the app's search index) and `DrugNameIndex` (the Siri
// entity scan) so the two surfaces can never drift apart (audit 4th-pass
// improvement 1). Pure and side-effect-free apart from the URL reader, so
// it is unit-testable in the Core suite.
//
// Format (one per bundled card):
//
//     Drug: Amoxicillin
//     Generic name: Amoxicillin
//     Trade/Brand names (6):
//       - Amoxil
//       - Robitin

public enum DrugNamesFile {
    /// Parses `names.txt` content.
    ///
    /// - `drugName`: the `Drug:` value; when absent, the first
    ///   `Generic name:` value. An empty result normalizes to nil so
    ///   callers fall back to the folder name.
    /// - `brandNames`: `- ` list entries in file order, deduped, with
    ///   surrounding whitespace and trailing commas trimmed.
    public static func parse(_ text: String) -> (drugName: String?, brandNames: [String]) {
        var drugName: String?
        var brands: [String] = []
        for line in text.split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("Drug:") {
                drugName = trimmed.dropFirst("Drug:".count).trimmingCharacters(in: .whitespaces)
            } else if trimmed.hasPrefix("Generic name:") {
                let generic = trimmed.dropFirst("Generic name:".count).trimmingCharacters(in: .whitespaces)
                if drugName == nil { drugName = generic }
            } else if trimmed.hasPrefix("- ") {
                // Trim whitespace → commas → whitespace again: "- Y ,"
                // must dedupe against "- Y" (the old single-pass order
                // left a trailing space; found by the new unit tests).
                let brand = trimmed.dropFirst(2)
                    .trimmingCharacters(in: .whitespaces)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ","))
                    .trimmingCharacters(in: .whitespaces)
                if !brand.isEmpty, !brands.contains(brand) { brands.append(brand) }
            }
        }
        if drugName?.isEmpty == true { drugName = nil }
        return (drugName, brands)
    }

    /// Reads and parses the `names.txt` at `url`. Missing or unreadable
    /// files yield `(nil, [])` — callers fall back to the folder name.
    public static func parse(url: URL) -> (drugName: String?, brandNames: [String]) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return (nil, [])
        }
        return parse(text)
    }
}
