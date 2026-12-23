import XCTest
@testable import NurseVaultCore

/// Hand-computed expectations for the batch-2 native calculators, transcribed
/// from the Merck dataset HTML `*_fx` functions. A wrong constant here is a
/// clinical error, so every spec gets at least one worked example.
final class CalculatorSpecs2Tests: XCTestCase {

    private func rows(_ spec: WatchCalculatorSpec, _ inputs: [String: String]) -> [WatchCalcRow]? {
        spec.compute(inputs)
    }

    func testCHADS2Vasc() {
        // CHF + hypertension + age 65–74 + female = 1+1+1+1 = 4 (rate 4%/yr)
        let r = rows(WatchCalculatorCatalog.chads2Vasc, [
            "chf": "Present", "hypertension": "Present", "age": "65–74", "sex": "Female"])
        XCTAssertEqual(r?.first?.value, "4")
        XCTAssertEqual(r?.last?.value, "4% per year")
        // Stroke (2) + age ≥75 (2) = 4
        XCTAssertEqual(rows(WatchCalculatorCatalog.chads2Vasc,
                            ["stroke": "Present", "age": "≥75", "sex": "Male"])?.first?.value, "4")
        // No criteria = 0 (rate 0%)
        XCTAssertEqual(rows(WatchCalculatorCatalog.chads2Vasc, ["age": "<65", "sex": "Male"])?.first?.value, "0")
    }

    func testApgar() {
        // 2+2+2+2+2 = 10 normal; all zeros = 0 distress
        XCTAssertEqual(rows(WatchCalculatorCatalog.apgarScore, [
            "heart": "≥100 /min", "respiratory": "Regular", "tone": "Active",
            "reflex": "Crying", "color": "Pink"])?.first?.value, "10 / 10")
        XCTAssertEqual(rows(WatchCalculatorCatalog.apgarScore, [
            "heart": "None", "respiratory": "None", "tone": "Limp",
            "reflex": "Silence", "color": "Totally blue"])?.last?.value, "Distress")
        // Mixed: 2+1+2+1+0 = 6
        XCTAssertEqual(rows(WatchCalculatorCatalog.apgarScore, [
            "heart": "≥100 /min", "respiratory": "Irregular", "tone": "Active",
            "reflex": "Whimpering", "color": "Totally blue"])?.first?.value, "6 / 10")
    }

    func testGlasgow() {
        XCTAssertEqual(rows(WatchCalculatorCatalog.glasgowComaScale, [
            "eye": "Spontaneous", "motor": "Obeys verbal command",
            "verbal": "Oriented conversation"])?.first?.value, "15")
        // 2 + 4 + 3 = 9
        XCTAssertEqual(rows(WatchCalculatorCatalog.glasgowComaScale, [
            "eye": "To pain", "motor": "Flexion withdrawal",
            "verbal": "Inappropriate words"])?.first?.value, "9")
    }

    func testBISAP() {
        XCTAssertEqual(rows(WatchCalculatorCatalog.bisapScore, ["bun": "Present"])?.last?.value,
                       "Lower mortality (<2%)")
        XCTAssertEqual(rows(WatchCalculatorCatalog.bisapScore,
                            ["bun": "Present", "sirs": "Present", "age": "Present"])?.first?.value, "3 / 5")
    }

    func testPERC() {
        XCTAssertEqual(rows(WatchCalculatorCatalog.percScore, [:])?.last?.value,
                       "Low risk of pulmonary embolism")
        XCTAssertEqual(rows(WatchCalculatorCatalog.percScore, ["age": "Present"])?.first?.value, "1 / 8")
    }

    func testCentor() {
        // Age 10 (+1), temp 39 (+1), no cough (+1), nodes (+1), tonsils (+1) = 5
        XCTAssertEqual(rows(WatchCalculatorCatalog.centorScore, [
            "age": "10", "temp": "39", "cough": "No", "nodes": "Yes", "tonsils": "Yes"])?.first?.value, "5")
        // Age 50 (−1), temp 37 (0), cough present (0) = −1 → lowest band
        XCTAssertEqual(rows(WatchCalculatorCatalog.centorScore, [
            "age": "50", "temp": "37", "cough": "Yes", "nodes": "No", "tonsils": "No"])?.first?.value, "-1")
    }

    func testWellsDVT() {
        // 3 positives = high; alternative diagnosis subtracts 2
        XCTAssertEqual(rows(WatchCalculatorCatalog.wellsDVT, [
            "paralysis": "Present", "tenderness": "Present", "edema": "Present"])?.last?.value,
                       "High probability of DVT")
        XCTAssertEqual(rows(WatchCalculatorCatalog.wellsDVT, [
            "tenderness": "Present", "alternative": "Present"])?.first?.value, "-1")
    }

    func testWellsPE() {
        // DVT signs (3) + no alternative (3) = 6 → moderate
        XCTAssertEqual(rows(WatchCalculatorCatalog.wellsPE, [
            "dvtSigns": "Present", "noAlternative": "Present"])?.last?.value, "Moderate probability")
        // + tachycardia 1.5 = 7.5 → high
        XCTAssertEqual(rows(WatchCalculatorCatalog.wellsPE, [
            "dvtSigns": "Present", "noAlternative": "Present", "tachycardia": "Present"])?.last?.value,
                       "High probability")
    }

    func testQSOFA() {
        XCTAssertEqual(rows(WatchCalculatorCatalog.qsofaScore, ["gcs": "Present", "sbp": "Present"])?.last?.value.contains("≥2"), true)
        XCTAssertEqual(rows(WatchCalculatorCatalog.qsofaScore, [:])?.first?.value, "0 / 3")
    }

    func testAbsoluteCounts() {
        // ANC = 7.0 × (60+2)/100 = 4.34
        XCTAssertEqual(rows(WatchCalculatorCatalog.absoluteNeutrophilCount,
                            ["wbc": "7.0", "segs": "60", "bands": "2"])?.first?.value, "4.34 ×10⁹/L")
        // ALC = 7.0 × 30/100 = 2.10; AEC = 7.0 × 2/100 = 0.14
        XCTAssertEqual(rows(WatchCalculatorCatalog.absoluteLymphocyteCount,
                            ["wbc": "7.0", "lymphs": "30"])?.first?.value, "2.10 ×10⁹/L")
        XCTAssertEqual(rows(WatchCalculatorCatalog.absoluteEosinophilCount,
                            ["wbc": "7.0", "eos": "2"])?.first?.value, "0.14 ×10⁹/L")
        // ARC = 1.2 × 40 / 45 = 1.07%
        XCTAssertEqual(rows(WatchCalculatorCatalog.absoluteReticulocyteCount,
                            ["retic": "1.2", "hct": "40"])?.first?.value, "1.07%")
    }

    func testSAAG() {
        XCTAssertEqual(rows(WatchCalculatorCatalog.saag, ["serum": "3.5", "ascites": "1.2"])?.first?.value, "2.30 g/dL")
        XCTAssertNil(rows(WatchCalculatorCatalog.saag, ["serum": "3.5"]))
    }

    func testAnionGapDelta() {
        // AG = 140 − (102+18) = 20; delta gap 20−12 = 8; delta HCO3 25−18 = 7; gradient 1
        let r = rows(WatchCalculatorCatalog.anionGapDelta,
                     ["na": "140", "cl": "102", "hco3": "18", "baseline": "12"])
        XCTAssertEqual(r?.first?.value, "20.0 mmol/L")
        XCTAssertEqual(r?.last?.value, "1.0")
    }

    func testWaterDeficit() {
        // Adult male: 0.6 × 70 × (160−140)/140 = 6.0 L
        XCTAssertEqual(rows(WatchCalculatorCatalog.waterDeficit, [
            "ageSex": "Adult Male", "weight": "70", "naNow": "160", "naWant": "140"])?.first?.value, "6.0 L")
    }

    func testIdealBodyWeightAndBMI() {
        // 1.70² × 23 = 66.47 → 66.5 kg (male)
        XCTAssertEqual(rows(WatchCalculatorCatalog.idealBodyWeight,
                            ["sex": "Male", "height": "170"])?.first?.value, "66.5 kg")
        // 70 / 1.70² = 24.22 → 24.2, Normal
        XCTAssertEqual(rows(WatchCalculatorCatalog.bodyMassIndex,
                            ["weight": "70", "height": "170"])?.first?.value, "24.2 kg/m²")
    }

    func testMAPAndShockIndex() {
        // 80 + (120−80)/3 = 93.3
        XCTAssertEqual(rows(WatchCalculatorCatalog.meanArterialPressure,
                            ["sbp": "120", "dbp": "80"])?.first?.value, "93.3 mmHg")
        XCTAssertNil(rows(WatchCalculatorCatalog.meanArterialPressure, ["sbp": "80", "dbp": "120"]))
        // 120/90 = 1.33 with shock note
        XCTAssertEqual(rows(WatchCalculatorCatalog.shockIndex,
                            ["hr": "120", "sbp": "90"])?.first?.value, "1.33")
    }

    func testAAGradient() {
        // Sea level, 37 °C, room air, PaCO2 40, RQ 0.8, PaO2 95:
        // PAO2 = 0.21×713 − 50 + 10 = 109.7; measured = 109.7 − 95 = 14.7
        let r = rows(WatchCalculatorCatalog.aaGradient, [
            "age": "40", "temp": "37", "elevation": "0", "fio2": "21",
            "paco2": "40", "rq": "0.8", "pao2": "95"])
        XCTAssertEqual(r?.first?.value, "10.9 mmHg") // expected: 2.5 + 0.21×40
        XCTAssertEqual(r?.last?.value, "6.8 mmHg") // PAO2 149.7 − 50 + 2.1 − 95
    }

    func testCatalogIncludesAllBatch2Specs() {
        let ids = Set(WatchCalculatorCatalog.all.map(\.id))
        for id in ["AtrialFibCHADSVASc", "ApgarScore", "GlasgowComaScale", "BISAPScore",
                   "PERC", "CentorMcIssacSoreThroatCriteria", "DVTScoreWells",
                   "PulmonaryEmbRisk", "QSOFA", "AbsNeutrophileCnt", "AbsLymphocyteCnt",
                   "AbsEoCount", "AbsReticCnt", "AscitesAlbGradient", "AAGradient",
                   "AnionGapDeltaGradient", "WaterDeficit", "IdealBodyWgt",
                   "BodyMassIndex", "MeanArterialPressure", "ShockIndex"] {
            XCTAssertTrue(ids.contains(id), "missing spec: \(id)")
        }
        // 36 through batch 2; batch 3 adds 13 (49); batches 4+ add
        // more — assert presence only, never pin the running total.
        XCTAssertGreaterThanOrEqual(WatchCalculatorCatalog.all.count, 49)
    }
}
