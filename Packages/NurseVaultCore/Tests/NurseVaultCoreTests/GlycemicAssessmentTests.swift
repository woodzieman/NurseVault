import XCTest
@testable import NurseVaultCore

/// Hand-written: the source fx keys off `currentvar` (last-edited
/// field), which the Node oracle cannot set. Formulas from the fx
/// body: H2 = 10.929 * (H1 - 2.15); AG = 28.7 * H1 - 46.7;
/// AGS = AG / 18.015.
final class GlycemicAssessmentTests: XCTestCase {

    func testFromH1() {
        // H1 7.0 -> H2 10.929 * 4.85 = 53.0; AG 28.7*7 - 46.7 = 154.2; AGS 154.2/18.015 = 8.56
        let rows = WatchCalculatorCatalog.glycemicAssessment.compute(["H1": "7.0"]) ?? []
        XCTAssertEqual(rows.first { $0.label == "A1C (IFCC, SI units)" }?.value, "53.0 mmol/mol")
        XCTAssertEqual(rows.first { $0.label == "Estimated average glucose" }?.value, "154.2 mg/dL")
        XCTAssertEqual(rows.first { $0.label == "Estimated average glucose (SI units)" }?.value, "8.6 mmol/L")
    }

    func testFromAG() {
        // AG 126 -> H1 (126 + 46.7) / 28.7 = 6.02; H2 10.929 * 3.87 = 42.3
        let rows = WatchCalculatorCatalog.glycemicAssessment.compute(["AG": "126"]) ?? []
        XCTAssertEqual(rows.first { $0.label == "A1C (DCCT)" }?.value, "6.0 %")
        XCTAssertEqual(rows.first { $0.label == "A1C (IFCC, SI units)" }?.value, "42.3 mmol/mol")
    }

    func testEmptyReturnsNil() {
        XCTAssertNil(WatchCalculatorCatalog.glycemicAssessment.compute([:]))
    }
}
