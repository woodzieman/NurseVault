import NurseVaultCore
import XCTest
@testable import NurseVault

/// Siri tour content integrity: the guide must teach only capabilities
/// that exist (valid routes, real calculator ids), and every example
/// phrase must name the app so Siri picks Nurse Vault over other apps
/// (the gallery's collision-avoidance rule).
final class SiriTourTests: XCTestCase {

    func testTourGateShowsOnFreshInstall() {
        XCTAssertTrue(SiriTourGate.shouldShow(seenVersion: "", currentVersion: "5.18.2"))
    }

    func testTourGateStaysHiddenWithinSameVersion() {
        XCTAssertFalse(SiriTourGate.shouldShow(seenVersion: "5.18.2", currentVersion: "5.18.2"))
    }

    func testTourGateReshowsAfterUpdate() {
        XCTAssertTrue(SiriTourGate.shouldShow(seenVersion: "5.18.1", currentVersion: "5.18.2"))
    }

    func testTourHasStepsWithUniqueIDs() {
        XCTAssertGreaterThanOrEqual(SiriTourStep.steps.count, 8)
        XCTAssertEqual(Set(SiriTourStep.steps.map(\.id)).count, SiriTourStep.steps.count)
    }

    func testEveryStepIsComplete() {
        for step in SiriTourStep.steps {
            XCTAssertFalse(step.title.isEmpty, step.id)
            XCTAssertFalse(step.body.isEmpty, step.id)
            XCTAssertFalse(step.icon.isEmpty, step.id)
        }
    }

    func testPhrasesNameTheApp() {
        for step in SiriTourStep.steps {
            if let phrase = step.phrase {
                XCTAssertTrue(phrase.contains("Nurse Vault"),
                              "\(step.id) phrase omits the app name: \(phrase)")
            }
        }
    }

    func testTryActionsReferenceRealDestinations() {
        let specIDs = Set(WatchCalculatorCatalog.all.map(\.id))
        for step in SiriTourStep.steps {
            guard case .route(let route)? = step.tryAction else { continue }
            switch route {
            case .drug(let folderName):
                XCTAssertFalse(folderName.isEmpty, step.id)
            case .search(let query, _):
                XCTAssertFalse(query.isEmpty, step.id)
            case .section:
                break // enum cases are exhaustive by construction
            case .calculator(let specID):
                XCTAssertTrue(specIDs.contains(specID),
                              "\(step.id) routes to unknown calculator \(specID)")
            case .assistant(let question):
                XCTAssertFalse(question.isEmpty, step.id)
            }
        }
    }

    func testTourCoversTheWholeSiriSurface() {
        // One teaching step per intent family: drug, search, section,
        // open-calculator, voice-calculate, assistant, suggestions,
        // watch, shortcuts.
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "drug" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "search" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "section" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "calculator" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "calculate" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "assistant" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "suggestions" })
        XCTAssertTrue(SiriTourStep.steps.contains { $0.id == "watch" })
    }
}
