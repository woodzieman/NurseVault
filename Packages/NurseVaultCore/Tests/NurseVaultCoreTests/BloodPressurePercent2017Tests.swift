import XCTest
@testable import NurseVaultCore

/// Hand-written: calcBPP writes results to HTML (ttxt), not _param
/// fields, so oracle_diff cannot compare values. Expected values are
/// from running oracle.js on the default vector (10 y, 140 cm, male,
/// 120/80 mmHg) — see the CalcDiff comparison in the port notes.
final class BloodPressurePercent2017Tests: XCTestCase {

    func testDefaultVectorMatchesOracle() {
        let rows = WatchCalculatorCatalog.bloodPressurePercent2017.compute([
            "Age": "10", "Age_unit": "yr", "Height": "140", "Height_unit": "cm",
            "Systolic_BP": "120", "Systolic_BP_unit": "mmHg",
            "Diastolic_BP": "80", "Diastolic_BP_unit": "mmHg", "Sex": "Male",
        ]) ?? []
        XCTAssertEqual(rows.first { $0.label == "Height Z-score" }?.value, "0.21")
        XCTAssertEqual(rows.first { $0.label == "Height percentile" }?.value, "58.3 %")
        XCTAssertEqual(rows.first { $0.label == "Systolic BP percentile" }?.value, "98.0 %")
        XCTAssertEqual(rows.first { $0.label == "Diastolic BP percentile" }?.value, "97.0 %")
        XCTAssertEqual(rows.first { $0.label == "Systolic classification" }?.value, "Stage 1 HTN")
        XCTAssertEqual(rows.first { $0.label == "Diastolic classification" }?.value, "Stage 1 HTN")
    }

    func testMissingInputReturnsNil() {
        XCTAssertNil(WatchCalculatorCatalog.bloodPressurePercent2017.compute(["Age": "10"]))
    }
}
