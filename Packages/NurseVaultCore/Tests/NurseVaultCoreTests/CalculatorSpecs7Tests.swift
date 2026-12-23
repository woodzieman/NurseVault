import XCTest
@testable import NurseVaultCore

/// Batch 7 specs — expected values computed from the original
/// Merck JS via scripts/native_calc/oracle.js (see gen_tests.py).
/// Numeric assertions use 0.11 tolerance (1-decimal formatting).
final class CalculatorSpecs7Tests: XCTestCase {

    private func spec(byID id: String) -> WatchCalculatorSpec? {
        WatchCalculatorCatalog.all.first { $0.id == id }
    }

    private func assertRow(_ rows: [WatchCalcRow], _ label: String, _ expected: Double, accuracy: Double = 0.11) {
        guard let row = rows.first(where: { $0.label == label }) else {
            XCTFail("missing row \(label)"); return
        }
        let got = Double(row.value.prefix { $0.isNumber || $0 == "." || $0 == "-" }) ?? .nan
        XCTAssertEqual(got, expected, accuracy: accuracy, "row \(label): \(row.value)")
    }

    func testBatch7SpecsAreInCatalog() {
        let ids = Set(WatchCalculatorCatalog.all.map { $0.id })
        for id in ["aha_prev", "gail2018"] {
            XCTAssertTrue(ids.contains(id), "missing spec: {id}")
        }
    }

    func testAhaprev() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg", "Total_cholesterol": "200", "Total_cholesterol_unit": "mg/dL", "HDL_cholesterol": "50", "HDL_cholesterol_unit": "mg/dL", "Systolic_blood_pressure": "120", "Systolic_blood_pressure_unit": "mmHg", "Serum_creatinine": "1.0", "Serum_creatinine_unit": "mg/dL", "HbA1C": "10.0", "HbA1C_unit": "%", "UACR": "10.0", "Zip_Code": "10.0", "Sex": "Male", "On_Hypertension_Med": "Yes", "On_Statin_Med": "Yes", "Diabetes": "Yes", "Smoker": "Yes"]
        let rows = spec(byID: "aha_prev")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "BMI", 22.9, accuracy: 0.11)
        assertRow(rows, "eGFR", 83.5, accuracy: 0.11)
    }

    func testGail2018() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "NBiop": "1 biopsy", "HyperPlasia": "Yes", "AgeMen": "12 to 13 years old", "Age1st": "20 to 24 years old", "NRels": "1 relative", "REN_pulldown": "African American (2)"]
        let rows = spec(byID: "gail2018")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Relative risk when less than 50 years old", 4.59, accuracy: 0.11)
        assertRow(rows, "Relative risk when 50 or more years old", 4.10, accuracy: 0.11)
        assertRow(rows, "Average 5-year risk of breast cancer", 1.72, accuracy: 0.11)
        assertRow(rows, "Average lifetime risk of breast cancer", 6.12, accuracy: 0.11)
        assertRow(rows, "Patient 5-year risk of breast cancer", 5.17, accuracy: 0.11)
        assertRow(rows, "Patient lifetime risk of breast cancer", 17.31, accuracy: 0.11)
    }
}
