import AppIntents
import NurseVaultCore
import XCTest
@testable import NurseVault

/// Intent-shell tests (§A-R4): the App Intents in Sources/iOS/Intents/
/// enqueue routes on `AppRouter.shared` and nothing else — this target
/// asserts that wiring directly, without a device. All decision logic
/// lives in NurseVaultCore (unit-tested there); these tests pin the
/// thin shells: parameter trimming/guards, scope defaults, entity
/// round-trips, and query ordering.
///
/// `AppRouter.shared` is a process-wide singleton, so every test drains
/// it in setUp/tearDown — a leaked route from one test must never be
/// mistaken for the next test's result.
@MainActor
final class IntentTests: XCTestCase {

    // async overrides: the class is @MainActor, and a synchronous
    // setUp/tearDown would have to send `self` across isolation to drain
    // the MainActor router.
    override func setUp() async throws {
        drainRouter()
    }

    override func tearDown() async throws {
        drainRouter()
    }

    private func drainRouter() {
        _ = AppRouter.shared.consumeRoute()
        _ = AppRouter.shared.consumeCalculatorSpecID()
        _ = AppRouter.shared.consumeAssistantQuestion()
    }

    private func routeID() -> Int { AppRouter.shared.routeID }

    // MARK: - OpenDrugCardIntent

    func testOpenDrugCardEnqueuesDrugRoute() async throws {
        var intent = OpenDrugCardIntent()
        intent.drug = DrugEntity(folderName: "Epinephrine", drugName: "Epinephrine", brandNames: [])
        let before = routeID()
        _ = try await intent.perform()
        XCTAssertEqual(routeID(), before + 1)
        XCTAssertEqual(AppRouter.shared.pendingRoute, .drug(folderName: "Epinephrine"))
    }

    // MARK: - SearchReferenceIntent

    func testSearchTrimsQueryAndDefaultsToAllScopes() async throws {
        var intent = SearchReferenceIntent()
        intent.query = "  potassium  "
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingRoute, .search(query: "potassium", scope: .all))
    }

    func testSearchHonoursExplicitScope() async throws {
        var intent = SearchReferenceIntent()
        intent.query = "potassium"
        intent.scope = .drugs
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingRoute, .search(query: "potassium", scope: .drugs))
    }

    func testSearchIgnoresEmptyAndWhitespaceQueries() async throws {
        for query in ["", "   ", "\n\t"] {
            let before = routeID()
            var intent = SearchReferenceIntent()
            intent.query = query
            _ = try await intent.perform()
            XCTAssertEqual(routeID(), before, "empty query '\(query)' must not enqueue")
            XCTAssertNil(AppRouter.shared.pendingRoute)
        }
    }

    // MARK: - AskAssistantIntent

    func testAskAssistantTrimsAndEnqueuesQuestion() async throws {
        var intent = AskAssistantIntent()
        intent.question = "  What reverses warfarin? "
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingAssistantQuestion, "What reverses warfarin?")
        XCTAssertEqual(AppRouter.shared.pendingRoute, .assistant(question: "What reverses warfarin?"))
    }

    func testAskAssistantIgnoresEmptyQuestion() async throws {
        let before = routeID()
        var intent = AskAssistantIntent()
        intent.question = "   "
        _ = try await intent.perform()
        XCTAssertEqual(routeID(), before)
        XCTAssertNil(AppRouter.shared.pendingAssistantQuestion)
    }

    // MARK: - OpenReferenceSectionIntent / OpenCalculatorIntent

    func testOpenReferenceSectionEnqueuesSection() async throws {
        var intent = OpenReferenceSectionIntent()
        intent.section = .codeBlue
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingRoute, .section(.codeBlue))
    }

    func testOpenCalculatorEnqueuesCalculatorSideChannel() async throws {
        var intent = OpenCalculatorIntent()
        intent.calculator = CalculatorEntity(id: "MELD", title: "MELD Score")
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingRoute, .calculator(specID: "MELD"))
        XCTAssertEqual(AppRouter.shared.pendingCalculatorSpecID, "MELD")
    }

    // MARK: - Generated calculator intents

    func testGeneratedAnionGapIntentEnqueuesCalculator() async throws {
        var intent = CalcAnionGapIntent()
        intent.na = 140
        intent.cl = 102
        intent.hco3 = 24
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingCalculatorSpecID, "AnionGap")
        XCTAssertEqual(AppRouter.shared.pendingRoute, .calculator(specID: "AnionGap"))
    }

    func testGeneratedIntentWithInvalidInputStillOpensCalculatorForm() async throws {
        // Invalid inputs (negative weight: BSA's calcPositive guard
        // rejects it, so compute() returns nil): the dialog names what's
        // wrong and the route still lands the user on the form to fix it.
        var intent = CalcBodySurfaceAreaIntent()
        intent.height = 170
        intent.weight = -1
        _ = try await intent.perform()
        XCTAssertEqual(AppRouter.shared.pendingCalculatorSpecID, "BodySurfaceArea")
    }

    // MARK: - Entity round-trips

    func testReferenceSectionEntityCoversEveryRouteSection() {
        XCTAssertEqual(ReferenceSectionEntity.allCases.count, ReferenceRouteSection.allCases.count)
        for section in ReferenceRouteSection.allCases {
            let entity = ReferenceSectionEntity(rawValue: section.rawValue)
            XCTAssertEqual(entity?.section, section, "rawValue drift for \(section.rawValue)")
        }
    }

    func testSearchScopeEntityCoversEveryScope() {
        XCTAssertEqual(SearchScopeEntity.allCases.count, SearchScope.allCases.count)
        for scope in SearchScope.allCases {
            XCTAssertEqual(SearchScopeEntity(rawValue: scope.rawValue)?.scope, scope,
                           "rawValue drift for \(scope.rawValue)")
        }
    }

    // MARK: - Entity queries

    func testCalculatorQueryPreservesRequestedOrder() async throws {
        let results = try await CalculatorEntityQuery().entities(for: ["AnionGap", "MELD", "MELD", "Nope"])
        XCTAssertEqual(results.map(\.id), ["AnionGap", "MELD"])
    }

    func testCalculatorQueryTypeaheadMatchesTitle() async throws {
        let results = try await CalculatorEntityQuery().entities(matching: "meld")
        XCTAssertTrue(results.contains { $0.id == "MELD" })
    }

    func testCalculatorQueryDefaultResultIsNil() async {
        let result = await CalculatorEntityQuery().defaultResult()
        XCTAssertNil(result)
    }

    func testDrugQueryEmptyStringReturnsSuggestedSlice() async throws {
        // Bundle-dependent: the DrugInfo scan only runs when the test
        // host bundle carries it. When it does, an empty query returns
        // the capped slice, not the whole 2,500-card index.
        let results = try await DrugEntityQuery().entities(matching: "")
        if !results.isEmpty {
            XCTAssertLessThanOrEqual(results.count, 25)
        }
    }
}
