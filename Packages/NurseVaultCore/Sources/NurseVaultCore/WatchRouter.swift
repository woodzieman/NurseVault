import Foundation
import Observation

// MARK: - Watch intent routing (plan §A-R3)
//
// Mirrors Core's AppRouter (enqueue/consume + routeID) but for the watch
// process: the payloads are watch-local — a drug card is addressed by its
// dataset position (WatchReferenceEntry.id), not the iPhone's folder name —
// and the watch has its own navigation. It lives in Core (not the watch
// target) so the enqueue/consume contract is unit-tested like AppRouter's;
// watch intents enqueue on `WatchRouter.shared`, WatchHomeView consumes.
//
// Kept deliberately tiny: two destinations (drug card, calculator).

/// The watch's Siri→UI route bus. Intents enqueue; WatchHomeView consumes.
@MainActor
@Observable
public final class WatchRouter {
    public static let shared = WatchRouter()

    /// Incremented on every enqueue so views can observe "a route arrived"
    /// (same pattern as Core's AppRouter.routeID).
    public private(set) var routeID = 0
    public private(set) var pendingDrugEntryID: Int?
    public private(set) var pendingCalculatorSpecID: String?

    public init() {}

    /// A newer route supersedes a pending one — only the latest matters
    /// (the user just asked for something else).
    public func enqueueDrug(entryID: Int) {
        routeID += 1
        pendingDrugEntryID = entryID
        pendingCalculatorSpecID = nil
    }

    public func enqueueCalculator(specID: String) {
        routeID += 1
        pendingCalculatorSpecID = specID
        pendingDrugEntryID = nil
    }

    /// Clears and returns the pending drug entry, if any (single-consumer).
    public func consumeDrugEntryID() -> Int? {
        defer { pendingDrugEntryID = nil }
        return pendingDrugEntryID
    }

    public func consumeCalculatorSpecID() -> String? {
        defer { pendingCalculatorSpecID = nil }
        return pendingCalculatorSpecID
    }
}
