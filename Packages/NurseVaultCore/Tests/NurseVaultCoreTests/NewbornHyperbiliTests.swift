import XCTest
@testable import NurseVaultCore

/// Hand-written: advice text lives in the oracle's rr (ttxt) output,
/// not its values, so threshold rows are asserted from the source
/// tables (pt/et at 48 h, gestation band 3 = 38-39 weeks).
final class NewbornHyperbiliTests: XCTestCase {

    private func rows(_ inputs: [String: String]) -> [WatchCalcRow] {
        WatchCalculatorCatalog.newbornHyperbili2022.compute(inputs) ?? []
    }

    private let base: [String: String] = [
        "Bilirubin": "10.0", "Bilirubin_unit": "mg/dL",
        "Postnatal_Age": "48", "Postnatal_Age_unit": "hr",
        "Weeks_Gestation": "38", "Weeks_Gestation_unit": "wks",
        "instability": "No", "sepsis": "No", "hemolytic": "No", "hypoalb": "No",
    ]

    func testNoRiskThresholds() {
        // pt[48][3] = 10.48; et[48][3] = exchange threshold.
        let r = rows(base)
        XCTAssertEqual(r.first { $0.label == "Phototherapy threshold" }?.value, "16.0 mg/dL")
    }

    func testBelowThresholdAdvice() {
        var inputs = base
        inputs["Bilirubin"] = "5.0"
        let r = rows(inputs)
        XCTAssertTrue((r.first { $0.label == "Advice" }?.value ?? "").contains("BELOW THE THRESHOLD"))
    }

    func testRiskUsesRiskTables() {
        var inputs = base
        inputs["instability"] = "Yes"
        let r = rows(inputs)
        // ptr[48][3] differs from pt[48][3] under risk.
        XCTAssertNotEqual(r.first { $0.label == "Phototherapy threshold" }?.value, "16.0 mg/dL")
    }

    func testAgeOutOfRangeReturnsNil() {
        var inputs = base
        inputs["Postnatal_Age"] = "400"
        XCTAssertNil(WatchCalculatorCatalog.newbornHyperbili2022.compute(inputs))
    }
}
