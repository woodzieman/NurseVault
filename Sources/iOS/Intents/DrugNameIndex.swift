import Foundation
import NurseVaultCore

/// Scans the bundled `DrugInfo` folder into query candidates for the Siri
/// drug entity. Mirrors `DrugLibrary`'s names.txt parsing, but stands alone
/// as an actor: entity queries run off the main actor (possibly in a
/// background-launched process serving a Siri request) and must never touch
/// UI state. The scan reads ~2,500 tiny files once and is cached for the
/// process lifetime.
actor DrugNameIndex {
    static let shared = DrugNameIndex()

    private var cached: [DrugQueryCandidate]?

    /// All queryable drug cards, sorted by display name.
    func candidates() -> [DrugQueryCandidate] {
        if let cached { return cached }
        let built = Self.scan()
        cached = built
        return built
    }

    /// Walks `DrugInfo/*/names.txt` with the same line rules as
    /// `DrugLibrary.buildEntries` ("Drug:" / "Generic name:" / "- brand"),
    /// falling back to the folder name when names.txt is missing.
    private static func scan() -> [DrugQueryCandidate] {
        // Folder references land in `resourceURL`: the bundle root on
        // iOS, Contents/Resources on macOS.
        guard let directory = Bundle.main.resourceURL?.appendingPathComponent("DrugInfo"),
              let folders = try? FileManager.default.contentsOfDirectory(
                  at: directory,
                  includingPropertiesForKeys: [.isDirectoryKey],
                  options: [.skipsHiddenFiles]
              )
        else { return [] }

        var candidates: [DrugQueryCandidate] = []
        for folder in folders {
            guard (try? folder.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true else {
                continue
            }
            let parsed = parseNamesFile(folder.appendingPathComponent("names.txt"))
            candidates.append(
                DrugQueryCandidate(
                    folderName: folder.lastPathComponent,
                    drugName: parsed.drugName ?? folder.lastPathComponent,
                    brandNames: parsed.brandNames
                )
            )
        }
        // Same tie-break as DrugLibrary so both surfaces order identically.
        candidates.sort {
            let byName = $0.drugName.localizedCaseInsensitiveCompare($1.drugName)
            return byName != .orderedSame ? byName == .orderedAscending : $0.folderName < $1.folderName
        }
        return candidates
    }

    /// Same line rules as `DrugLibrary.parseNamesFile` (kept local so the
    /// intent layer doesn't depend on a @MainActor library).
    private static func parseNamesFile(_ url: URL) -> (drugName: String?, brandNames: [String]) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return (nil, [])
        }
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
                let brand = trimmed.dropFirst(2)
                    .trimmingCharacters(in: .whitespaces)
                    .trimmingCharacters(in: CharacterSet(charactersIn: ","))
                if !brand.isEmpty, !brands.contains(brand) { brands.append(brand) }
            }
        }
        if drugName?.isEmpty == true { drugName = nil }
        return (drugName, brands)
    }
}
