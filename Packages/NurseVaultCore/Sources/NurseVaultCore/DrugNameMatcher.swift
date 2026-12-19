import Foundation

// MARK: - Drug name matching for Siri/Shortcuts entity queries
//
// Pure ranking over the bundled drug reference's queryable names, so the
// AppIntents entity layer (Sources/iOS/Intents/DrugNameIndex.swift) stays a
// thin bundle scanner and the matching rules are unit-testable here.

/// One drug card's queryable names, from its `names.txt` (generic + trade
/// names) and bundle folder name.
public struct DrugQueryCandidate: Hashable, Sendable {
    /// `DrugInfo` folder name — the drug entry's identity (`DrugEntry.id`).
    public let folderName: String
    /// Primary (generic) name, or the folder name when names.txt is absent.
    public let drugName: String
    /// Trade/brand names from names.txt (may be empty).
    public let brandNames: [String]

    /// All queryable names folded through `VaultSearch.normalize` once at
    /// init (case/diacritic-insensitive, priority order: generic, folder,
    /// brands) so ranking a ~2,500-card index per suggestion stays cheap.
    public let foldedNames: [String]

    public init(folderName: String, drugName: String, brandNames: [String]) {
        self.folderName = folderName
        self.drugName = drugName
        self.brandNames = brandNames
        var seen = Set<String>()
        var folded: [String] = []
        for name in [drugName, folderName] + brandNames {
            let f = VaultSearch.normalize(name)
            guard !f.isEmpty, !seen.contains(f) else { continue }
            seen.insert(f)
            folded.append(f)
        }
        self.foldedNames = folded
    }
}

public enum DrugNameMatcher {
    /// Match strength of the query against one folded candidate name.
    /// Lower is better; ties break by shorter name, then display name.
    private enum Strength: Int {
        case exact = 0
        case prefix = 1
        case wordPrefix = 2
        case contains = 3
    }

    /// Ranks `candidates` against a spoken/typed query: exact > prefix >
    /// word-start prefix > substring; non-matches are excluded. An
    /// empty/whitespace-only query matches nothing — callers show their
    /// full suggested list instead (Siri does the same with its own UI).
    public static func rank(
        query: String,
        candidates: [DrugQueryCandidate],
        limit: Int = 12
    ) -> [DrugQueryCandidate] {
        let foldedQuery = VaultSearch.normalize(query)
        guard !foldedQuery.isEmpty else { return [] }

        var scored: [(candidate: DrugQueryCandidate, strength: Int, length: Int)] = []
        for candidate in candidates {
            var best: (strength: Int, length: Int)?
            for name in candidate.foldedNames {
                let strength: Int
                if name == foldedQuery {
                    strength = Strength.exact.rawValue
                } else if name.hasPrefix(foldedQuery) {
                    strength = Strength.prefix.rawValue
                } else if name.split(whereSeparator: { $0 == " " || $0 == "," || $0 == "-" }).contains(where: { $0.hasPrefix(foldedQuery) }) {
                    strength = Strength.wordPrefix.rawValue
                } else if name.contains(foldedQuery) {
                    strength = Strength.contains.rawValue
                } else {
                    continue
                }
                // No force-unwraps: compare against the optional directly
                // (audit 3rd-pass finding 3).
                if let current = best {
                    if strength < current.strength || (strength == current.strength && name.count < current.length) {
                        best = (strength, name.count)
                    }
                } else {
                    best = (strength, name.count)
                }
            }
            if let best {
                scored.append((candidate, best.strength, best.length))
            }
        }

        scored.sort { lhs, rhs in
            if lhs.strength != rhs.strength { return lhs.strength < rhs.strength }
            if lhs.length != rhs.length { return lhs.length < rhs.length }
            return lhs.candidate.drugName < rhs.candidate.drugName
        }
        guard limit > 0 else { return [] }
        return scored.prefix(limit).map { $0.candidate }
    }
}
