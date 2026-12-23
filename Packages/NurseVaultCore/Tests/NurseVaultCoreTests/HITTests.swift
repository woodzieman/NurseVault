import XCTest
@testable import NurseVaultCore

/// HIT (4 T's) — hand-written because the source page's own script
/// has an unescaped apostrophe (`4 T's`) that prevents oracle.js from
/// parsing it, so no oracle-derived test can be generated. Values are
/// hand-computed from the fx body in HIT.htm: each criterion scores
/// Option 1 = 2, Option 2 = 1, Option 3 = 0; bands are 0–3 Low,
/// 4–5 Intermediate, 6–8 High.
final class HITTests: XCTestCase {

    private func interpretation(_ inputs: [String: String]) -> String? {
        WatchCalculatorCatalog.hit.compute(inputs)?.first?.value
    }

    func testAllHighestScoresIsHigh() {
        // 2 + 2 + 2 + 2 = 8
        XCTAssertEqual(
            interpretation(["cc1": "Option 1", "cc2": "Option 1",
                            "cc3": "Option 1", "cc4": "Option 1"]),
            "4 T's score interpretation: 6 to 8 points: High probability")
    }

    func testAllLowestScoresIsLow() {
        // 0 + 0 + 0 + 0 = 0
        XCTAssertEqual(
            interpretation(["cc1": "Option 3", "cc2": "Option 3",
                            "cc3": "Option 3", "cc4": "Option 3"]),
            "4 T's score interpretation: 0 to 3 points: Low probability")
    }

    func testMixedScoresIsIntermediate() {
        // 2 + 1 + 1 + 0 = 4
        XCTAssertEqual(
            interpretation(["cc1": "Option 1", "cc2": "Option 2",
                            "cc3": "Option 2", "cc4": "Option 3"]),
            "4 T's score interpretation: 4 to 5 points: Intermediate probability")
    }

    func testMissingInputReturnsNil() {
        XCTAssertNil(WatchCalculatorCatalog.hit.compute(["cc1": "Option 1"]))
    }
}
