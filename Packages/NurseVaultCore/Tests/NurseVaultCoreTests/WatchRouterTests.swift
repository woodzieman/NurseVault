import XCTest
@testable import NurseVaultCore

/// WatchRouter is the watch's Siri→UI route bus (plan §A-R3); it lives in
/// Core so this contract — enqueue sets exactly one channel, consume clears
/// it, a newer route supersedes a pending one — is unit-tested like
/// AppRouter's instead of depending on a watch UI-test runner.
final class WatchRouterTests: XCTestCase {

    @MainActor
    func testEnqueueDrugSetsChannelAndIncrementsID() {
        let router = WatchRouter()
        router.enqueueDrug(entryID: 42)
        XCTAssertEqual(router.routeID, 1)
        XCTAssertEqual(router.pendingDrugEntryID, 42)
        XCTAssertNil(router.pendingCalculatorSpecID)
    }

    @MainActor
    func testEnqueueCalculatorSetsChannelAndIncrementsID() {
        let router = WatchRouter()
        router.enqueueCalculator(specID: "MELD")
        XCTAssertEqual(router.routeID, 1)
        XCTAssertEqual(router.pendingCalculatorSpecID, "MELD")
        XCTAssertNil(router.pendingDrugEntryID)
    }

    @MainActor
    func testNewerRouteSupersedesPendingOne() {
        let router = WatchRouter()
        router.enqueueDrug(entryID: 1)
        router.enqueueCalculator(specID: "MELD")
        XCTAssertNil(router.pendingDrugEntryID)
        XCTAssertEqual(router.pendingCalculatorSpecID, "MELD")
        XCTAssertEqual(router.routeID, 2)
    }

    @MainActor
    func testConsumeClearsExactlyOneChannel() {
        let router = WatchRouter()
        router.enqueueDrug(entryID: 7)
        XCTAssertEqual(router.consumeDrugEntryID(), 7)
        XCTAssertNil(router.pendingDrugEntryID)
        // Second consume is a no-op.
        XCTAssertNil(router.consumeDrugEntryID())
        XCTAssertNil(router.consumeCalculatorSpecID())
    }

    @MainActor
    func testEnqueueSectionSetsChannelAndIncrementsID() {
        let router = WatchRouter()
        router.enqueueSection(id: "calculators")
        XCTAssertEqual(router.routeID, 1)
        XCTAssertEqual(router.pendingSectionID, "calculators")
        XCTAssertNil(router.pendingDrugEntryID)
        XCTAssertNil(router.pendingCalculatorSpecID)
    }

    @MainActor
    func testSectionSupersedesAndIsSuperseded() {
        let router = WatchRouter()
        router.enqueueDrug(entryID: 3)
        router.enqueueSection(id: "drugReference")
        XCTAssertNil(router.pendingDrugEntryID)
        XCTAssertEqual(router.consumeSectionID(), "drugReference")
        XCTAssertNil(router.consumeSectionID())
        router.enqueueSection(id: "calculators")
        router.enqueueCalculator(specID: "MELD")
        XCTAssertNil(router.pendingSectionID)
        XCTAssertEqual(router.pendingCalculatorSpecID, "MELD")
    }

    @MainActor
    func testSharedInstanceExists() {
        XCTAssertNotNil(WatchRouter.shared)
    }
}
