import Foundation
import Observation

// MARK: - Watch intent routing
//
// Mirrors Core's AppRouter (enqueue/consume + routeID) but lives in the
// watch target: the payloads are watch-local — a drug card is addressed by
// its dataset position (WatchReferenceEntry.id), not the iPhone's folder
// name — and the watch process has its own navigation. Plan §A-R3's
// "duplicate minimal" default, kept deliberately tiny (two destinations).

/// The watch's Siri→UI route bus. Intents enqueue; WatchHomeView consumes.
@MainActor
@Observable
final class WatchRouter {
    static let shared = WatchRouter()

    /// Incremented on every enqueue so views can observe "a route arrived"
    /// (same pattern as Core's AppRouter.routeID).
    private(set) var routeID = 0
    private(set) var pendingDrugEntryID: Int?
    private(set) var pendingCalculatorSpecID: String?

    init() {}

    /// A newer route supersedes a pending one — only the latest matters
    /// (the user just asked for something else).
    func enqueueDrug(entryID: Int) {
        routeID += 1
        pendingDrugEntryID = entryID
        pendingCalculatorSpecID = nil
    }

    func enqueueCalculator(specID: String) {
        routeID += 1
        pendingCalculatorSpecID = specID
        pendingDrugEntryID = nil
    }

    /// Clears and returns the pending drug entry, if any (single-consumer).
    func consumeDrugEntryID() -> Int? {
        defer { pendingDrugEntryID = nil }
        return pendingDrugEntryID
    }

    func consumeCalculatorSpecID() -> String? {
        defer { pendingCalculatorSpecID = nil }
        return pendingCalculatorSpecID
    }
}
