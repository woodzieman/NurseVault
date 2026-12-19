import XCTest
@testable import NurseVaultCore

/// Hand-computed expectations for the native watch calculators. These
/// guard the transcribed Merck formulas against regressions — a wrong
/// constant here is a clinical error, not a cosmetic one.
final class WatchCalculatorTests: XCTestCase {

    private func value(_ spec: WatchCalculatorSpec, _ inputs: [String: String], row: Int = 0) -> String? {
        spec.compute(inputs)?[row].value
    }

    func testAnionGap() {
        // 140 - (102 + 24) = 14.0
        XCTAssertEqual(value(WatchCalculatorCatalog.anionGap,
                             ["na": "140", "cl": "102", "hco3": "24"]), "14.0 mmol/L")
        // Missing input -> no result (UI prompts), never a fabricated value.
        XCTAssertNil(WatchCalculatorCatalog.anionGap.compute(["na": "140"]))
        // Out-of-range note appears.
        let rows = WatchCalculatorCatalog.anionGap.compute(["na": "140", "cl": "90", "hco3": "20"])!
        XCTAssertEqual(rows.count, 2)
    }

    func testAnionGapAlbuminCorrected() {
        // AG 14 + 2.5 * (4.0 - 2.5) = 17.8
        let rows = WatchCalculatorCatalog.anionGapAlbuminCorrected.compute([
            "na": "140", "cl": "102", "hco3": "24", "albObs": "2.5", "albNorm": "4.0"])
        XCTAssertEqual(rows?.last?.value, "17.8 mmol/L")
    }

    func testOsmolality() {
        // 2*140 + 90/18 + 14/2.8 = 280 + 5 + 5 = 290.0
        XCTAssertEqual(value(WatchCalculatorCatalog.osmolality,
                             ["na": "140", "glu": "90", "bun": "14"]), "290.0 mOsm/kg")
    }

    func testSodiumKatz() {
        // 130 + 0.016 * (400 - 100) = 134.8
        XCTAssertEqual(value(WatchCalculatorCatalog.sodiumKatz,
                             ["na": "130", "glu": "400"]), "134.8 mmol/L")
    }

    func testParkland() {
        // 4 * 70 * 20 = 5600 mL; first 8 h: 5600/16 = 350; next 16 h: 5600/32 = 175
        let rows = WatchCalculatorCatalog.parkland.compute(["weight": "70", "tbSA": "20"])!
        XCTAssertEqual(rows[0].value, "5600.0 mL")
        XCTAssertEqual(rows[1].value, "350.0 mL/hr")
        XCTAssertEqual(rows[2].value, "175.0 mL/hr")
    }

    func testCockcroftGaultSI() {
        // Male, 60y, 70kg, SCr 90: (140-60)*70/90 * 88.4/72 = 62.22 * 1.2278 = 76.4
        XCTAssertEqual(value(WatchCalculatorCatalog.cockcroftGaultSI,
                             ["sex": "Male", "age": "60", "weight": "70", "scr": "90"]), "76.4 mL/min")
        // Zero creatinine must not divide by zero.
        XCTAssertNil(WatchCalculatorCatalog.cockcroftGaultSI.compute(
            ["sex": "Male", "age": "60", "weight": "70", "scr": "0"]))
    }

    func testMELD() {
        // Cr 1.0, Bili 2.0, INR 1.5: 10*(0 + 0.378*ln2 + 1.12*ln1.5) + 6.43 = 13.6 -> 14
        XCTAssertEqual(value(WatchCalculatorCatalog.meldScore,
                             ["bili": "2.0", "inr": "1.5", "cr": "1.0", "dialysis": "No"]), "14")
        // Dialysis sets Cr = 4 regardless of entry.
        let dialysis = value(WatchCalculatorCatalog.meldScore,
                             ["bili": "2.0", "inr": "1.5", "cr": "1.0", "dialysis": "Yes"])
        let noDialysis = value(WatchCalculatorCatalog.meldScore,
                               ["bili": "2.0", "inr": "1.5", "cr": "1.0", "dialysis": "No"])
        XCTAssertNotEqual(dialysis, noDialysis)
    }

    func testBSARejectsNegativeDimensions() {
        XCTAssertNil(WatchCalculatorCatalog.bsaDuBois.compute(["height": "-170", "weight": "70"]))
        XCTAssertNil(WatchCalculatorCatalog.bsaDuBois.compute(["height": "170", "weight": "nan"]))
        XCTAssertNotNil(WatchCalculatorCatalog.bsaDuBois.compute(["height": "170", "weight": "70"]))
    }

    func testHyponatremiaDenominatorGuard() {
        // 0.9% NaCl (154) cannot raise Na from 160 -> explicit note, no rate.
        let rows = WatchCalculatorCatalog.hyponatremiaCorrectionRate.compute([
            "na": "160", "deltaNa": "0.5", "weight": "70", "waterFract": "Adult Male", "ivNa": "0.9% NaCl", "ivK": "0"])
        XCTAssertTrue(rows?.last?.value.contains("Infusate cannot raise") ?? false)
        // Non-positive target rise is rejected.
        XCTAssertNil(WatchCalculatorCatalog.hyponatremiaCorrectionRate.compute([
            "na": "120", "deltaNa": "0", "weight": "70", "waterFract": "Adult Male", "ivNa": "3% NaCl", "ivK": "0"]))
    }

    func testNonFiniteInputsRejectedEverywhere() {
        XCTAssertNil(WatchCalculatorCatalog.anionGap.compute(["na": "inf", "cl": "102", "hco3": "24"]))
        XCTAssertNil(WatchCalculatorCatalog.anionGap.compute(["na": "140", "cl": "NaN", "hco3": "24"]))
    }

    func testCatalogIsCompleteAndUnique() {
        let ids = WatchCalculatorCatalog.all.map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count, "calculator ids must be unique")
        XCTAssertGreaterThanOrEqual(ids.count, 15)
        for spec in WatchCalculatorCatalog.all {
            XCTAssertFalse(spec.fields.isEmpty, spec.id)
            XCTAssertFalse(spec.formulaNote.isEmpty, spec.id)
        }
    }
}
