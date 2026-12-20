import Foundation
import NurseVaultCore
import OSLog

/// Scans the bundled `DrugInfo` folder into query candidates for the Siri
/// drug entity. Mirrors `DrugLibrary`'s names.txt parsing, but stands alone
/// as an actor: entity queries run off the main actor (possibly in a
/// background-launched process serving a Siri request) and must never touch
/// UI state. The scan reads ~2,500 tiny files once and is cached for the
/// process lifetime.
actor DrugNameIndex {
    static let shared = DrugNameIndex()

    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "DrugNameIndex")

    private var cached: [DrugQueryCandidate]?

    /// All queryable drug cards, sorted by display name.
    func candidates() -> [DrugQueryCandidate] {
        if let cached { return cached }
        let built = Self.scan()
        cached = built
        Self.log.debug("scanned \(built.count, privacy: .public) drug cards for entity queries")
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
            // Shared with DrugLibrary so Siri suggestions and in-app search
            // can never disagree about a card's names (audit 4th-pass #1).
            let parsed = DrugNamesFile.parse(url: folder.appendingPathComponent("names.txt"))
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

}
