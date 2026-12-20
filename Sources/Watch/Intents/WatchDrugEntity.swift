import AppIntents
import Foundation
import NurseVaultCore

// MARK: - Watch drug entity
//
// Resolves against the watch's OWN bundled drug index (built by
// scripts/build_watch_reference.py — 1:1 with the iPhone's DrugInfo/
// folders), so "open X" works on the watch standalone with no iPhone
// dependency (plan §A-R3). Entry ids are dataset positions — the same ids
// the watch UI navigates with.

/// One drug card on the watch's reference index.
struct WatchDrugEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Drug"
    static let defaultQuery = WatchDrugEntityQuery()

    /// String form of the watch index entry id (WatchReferenceEntry.id).
    var id: String { String(entryID) }
    let entryID: Int
    let drugName: String
    let brandNames: [String]

    var displayRepresentation: DisplayRepresentation {
        // Same capping as the iPhone entity: brand walls are unreadable.
        if brandNames.isEmpty {
            return DisplayRepresentation(
                title: "\(drugName)",
                image: .init(systemName: "pills")
            )
        }
        let shown = brandNames.prefix(3).joined(separator: ", ")
        let extra = brandNames.count - 3
        let subtitle = extra > 0 ? "\(shown) +\(extra) more" : shown
        return DisplayRepresentation(
            title: "\(drugName)",
            subtitle: "\(subtitle)",
            image: .init(systemName: "pills")
        )
    }
}

/// Loads the watch drug index once per process and exposes it as ranked
/// query candidates. The index is a few hundred KB; loading follows the
/// DEBUG-jump pattern (loadIfNeeded + brief wait) because Siri entity
/// queries run off the main actor and cannot observe an @Observable store.
actor WatchDrugNameIndex {
    static let shared = WatchDrugNameIndex()
    private var cached: [DrugQueryCandidate]?

    func candidates() async -> [DrugQueryCandidate] {
        if let cached { return cached }
        let entries = await WatchReference.loadEntries(.drugs)
        let built = entries.map { entry in
            DrugQueryCandidate(
                folderName: String(entry.id),
                drugName: entry.title,
                brandNames: entry.extra
                    .split(separator: ",")
                    .map { $0.trimmingCharacters(in: .whitespaces) }
                    .filter { !$0.isEmpty }
            )
        }
        cached = built
        return built
    }
}

extension WatchReference {
    /// Loads the index of a dataset and returns its entries. Used by the
    /// watch's Siri entity queries (off-main, no observation available).
    /// Mirrors loadIfNeeded's semantics; returns whatever loaded (possibly
    /// empty on failure — callers treat empty as "no matches").
    nonisolated static func loadEntries(_ name: Name) async -> [WatchReferenceEntry] {
        // WatchReference is @MainActor, so its initializer must be created
        // inside an actor hop — the same hops the polling loop below uses.
        let store = await MainActor.run { WatchReference(name) }
        await MainActor.run { store.loadIfNeeded() }
        for _ in 0..<75 {
            let (isLoading, entries) = await MainActor.run { (store.isLoading, store.entries) }
            if !isLoading && !entries.isEmpty { return entries }
            try? await Task.sleep(for: .milliseconds(200))
        }
        return await MainActor.run { store.entries }
    }
}

/// Typeahead + resolution for WatchDrugEntity. Ranking reuses Core's
/// DrugNameMatcher (the tested iPhone logic) over the watch's own index —
/// the entity query stays a thin shell (workstream invariant 1).
struct WatchDrugEntityQuery: EntityQuery {

    private static func entity(for candidate: DrugQueryCandidate) -> WatchDrugEntity {
        WatchDrugEntity(
            entryID: Int(candidate.folderName) ?? -1,
            drugName: candidate.drugName,
            brandNames: candidate.brandNames
        )
    }

    func entities(for identifiers: [String]) async throws -> [WatchDrugEntity] {
        let candidates = await WatchDrugNameIndex.shared.candidates()
        var byID: [String: DrugQueryCandidate] = [:]
        for candidate in candidates where byID[candidate.folderName] == nil {
            byID[candidate.folderName] = candidate
        }
        return identifiers.compactMap { byID[$0].map(Self.entity) }
    }

    func suggestedEntities() async throws -> [WatchDrugEntity] {
        (await WatchDrugNameIndex.shared.candidates()).map(Self.entity)
    }

    func entities(matching string: String) async throws -> [WatchDrugEntity] {
        let candidates = await WatchDrugNameIndex.shared.candidates()
        guard !string.trimmingCharacters(in: .whitespaces).isEmpty else {
            // Empty query: a small suggested slice (the full index is huge
            // on a watch); Siri's own UI handles scrolling.
            return Array(candidates.prefix(25)).map(Self.entity)
        }
        return DrugNameMatcher.rank(query: string, candidates: candidates).map(Self.entity)
    }

    func defaultResult() async -> WatchDrugEntity? { nil }
}
