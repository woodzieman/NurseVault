import XCTest
import NurseVaultCore

/// AppRouter is the Siri→UI route bus; its contract (enqueue sets state,
/// consume clears exactly one channel) is what the intent layer and the
/// three consuming views all rely on.
final class AppRouterTests: XCTestCase {

    @MainActor
    func testEnqueueSetsRouteAndIncrementsID() {
        let router = AppRouter()
        let before = router.routeID
        router.enqueue(.search(query: "potassium", scope: .all))
        XCTAssertEqual(router.routeID, before + 1)
        XCTAssertEqual(router.pendingRoute, .search(query: "potassium", scope: .all))
    }

    @MainActor
    func testConsumeRouteClearsPendingButKeepsSideChannels() {
        let router = AppRouter()
        router.enqueue(.calculator(specID: "MELD"))
        XCTAssertEqual(router.consumeRoute(), .calculator(specID: "MELD"))
        XCTAssertNil(router.pendingRoute)
        // The calculator channel belongs to ClinicalCalculatorListView.
        XCTAssertEqual(router.pendingCalculatorSpecID, "MELD")
        XCTAssertEqual(router.consumeCalculatorSpecID(), "MELD")
        XCTAssertNil(router.pendingCalculatorSpecID)
        // Second consume is a no-op.
        XCTAssertNil(router.consumeRoute())
        XCTAssertNil(router.consumeCalculatorSpecID())
    }

    @MainActor
    func testAssistantSideChannel() {
        let router = AppRouter()
        router.enqueue(.assistant(question: "warfarin reversal?"))
        XCTAssertEqual(router.pendingRoute, .assistant(question: "warfarin reversal?"))
        XCTAssertEqual(router.pendingAssistantQuestion, "warfarin reversal?")
        _ = router.consumeRoute()
        XCTAssertEqual(router.pendingAssistantQuestion, "warfarin reversal?")
        XCTAssertEqual(router.consumeAssistantQuestion(), "warfarin reversal?")
        XCTAssertNil(router.pendingAssistantQuestion)
    }

    @MainActor
    func testDrugAndSectionRoutesLeaveSideChannelsEmpty() {
        let router = AppRouter()
        router.enqueue(.drug(folderName: "Metoprolol and Lopressor"))
        router.enqueue(.section(.codeBlue))
        XCTAssertEqual(router.pendingRoute, .section(.codeBlue)) // last wins
        XCTAssertNil(router.pendingCalculatorSpecID)
        XCTAssertNil(router.pendingAssistantQuestion)
        XCTAssertEqual(router.routeID, 2)
    }

    @MainActor
    func testNewerNonDeepLinkRouteClearsStaleSideChannels() {
        // Audit 4th-pass finding 9: a calculator/assistant route that
        // arrived a moment earlier must not fire on a later tab visit —
        // the newest intent wins (last-one-wins semantics).
        let router = AppRouter()
        router.enqueue(.calculator(specID: "MELD"))
        router.enqueue(.search(query: "potassium", scope: .all))
        XCTAssertNil(router.pendingCalculatorSpecID)
        XCTAssertNil(router.pendingAssistantQuestion)
        XCTAssertEqual(router.consumeRoute(), .search(query: "potassium", scope: .all))
    }

    @MainActor
    func testStaleAssistantQuestionCannotAutoSendLater() {
        let router = AppRouter()
        router.enqueue(.assistant(question: "warfarin reversal?"))
        router.enqueue(.section(.codeBlue))
        XCTAssertNil(router.pendingAssistantQuestion)
        XCTAssertEqual(router.pendingRoute, .section(.codeBlue))
    }

    @MainActor
    func testCalculatorRouteClearsStaleAssistantQuestion() {
        // Symmetric last-one-wins: a calculator route must not leave an
        // earlier assistant question pending to auto-send later.
        let router = AppRouter()
        router.enqueue(.assistant(question: "warfarin reversal?"))
        router.enqueue(.calculator(specID: "MELD"))
        XCTAssertNil(router.pendingAssistantQuestion)
        XCTAssertEqual(router.pendingCalculatorSpecID, "MELD")
        XCTAssertEqual(router.consumeRoute(), .calculator(specID: "MELD"))
    }

    @MainActor
    func testAssistantRouteClearsStaleCalculator() {
        let router = AppRouter()
        router.enqueue(.calculator(specID: "MELD"))
        router.enqueue(.assistant(question: "warfarin reversal?"))
        XCTAssertNil(router.pendingCalculatorSpecID)
        XCTAssertEqual(router.pendingAssistantQuestion, "warfarin reversal?")
        XCTAssertEqual(router.consumeRoute(), .assistant(question: "warfarin reversal?"))
    }

    @MainActor
    func testSharedInstanceExists() {
        // Intents and the view environment must resolve to one bus; the
        // instance itself is trivially constructible for tests.
        XCTAssertNotNil(AppRouter.shared)
    }
}
