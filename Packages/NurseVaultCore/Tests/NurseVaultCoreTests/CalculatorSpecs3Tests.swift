import XCTest
@testable import NurseVaultCore

/// Batch 3 single-formula specs — every expected value is hand-computed
/// from the source `*_fx` formula (see each spec's `formulaNote`), so a
/// transcription slip fails here, not in the clinic.
final class CalculatorSpecs3Tests: XCTestCase {

    private func value(_ spec: WatchCalculatorSpec, _ inputs: [String: String]) -> String? {
        spec.compute(inputs)?.first?.value
    }

    func testWintersFormula() {
        // 24 * 1.5 + 8 = 44
        XCTAssertEqual(value(WatchCalculatorCatalog.wintersFormula, ["hco3": "24"]), "44.0 mmHg")
        XCTAssertEqual(value(WatchCalculatorCatalog.wintersFormula, ["hco3": "20"]), "38.0 mmHg")
        XCTAssertNil(WatchCalculatorCatalog.wintersFormula.compute(["hco3": "0"]))
        XCTAssertNil(WatchCalculatorCatalog.wintersFormula.compute([:]))
    }

    func testTransferrinSaturation() {
        // 100 / 300 * 100 = 33.3
        XCTAssertEqual(value(WatchCalculatorCatalog.transferrinSaturation, ["fe": "100", "tibc": "300"]), "33.3 %")
        XCTAssertEqual(value(WatchCalculatorCatalog.transferrinSaturation, ["fe": "150", "tibc": "300"]), "50.0 %")
        XCTAssertNil(WatchCalculatorCatalog.transferrinSaturation.compute(["fe": "100", "tibc": "0"]))
    }

    func testReticProductionIndexBands() {
        // Hct 30, Retic 2 → (30/45)*2/1.5 = 0.888… → 0.9
        XCTAssertEqual(value(WatchCalculatorCatalog.reticProductionIndex, ["hct": "30", "retic": "2"]), "0.9")
        // Hct 45, Retic 1 → (45/45)*1/1 = 1.0
        XCTAssertEqual(value(WatchCalculatorCatalog.reticProductionIndex, ["hct": "45", "retic": "1"]), "1.0")
        // Hct 15, Retic 2.5 → (15/45)*2.5/2.5 = 0.333… → 0.3
        XCTAssertEqual(value(WatchCalculatorCatalog.reticProductionIndex, ["hct": "15", "retic": "2.5"]), "0.3")
        XCTAssertNil(WatchCalculatorCatalog.reticProductionIndex.compute(["hct": "0", "retic": "1"]))
    }

    func testUreaReductionPercent() {
        // 100 * (80 - 20) / 80 = 75
        XCTAssertEqual(value(WatchCalculatorCatalog.ureaReductionPercent, ["pre": "80", "post": "20"]), "75.0 %")
        XCTAssertNil(WatchCalculatorCatalog.ureaReductionPercent.compute(["pre": "0", "post": "0"]))
    }

    func testVLDL() {
        // 150 / 5 = 30
        XCTAssertEqual(value(WatchCalculatorCatalog.vldl, ["tg": "150"]), "30.0 mg/dL")
        XCTAssertNil(WatchCalculatorCatalog.vldl.compute(["tg": "-5"]))
    }

    func testLeanBodyWeight() {
        // Male 175 cm: 0.73*175 - 59.42 = 68.33 → 68.3
        XCTAssertEqual(value(WatchCalculatorCatalog.leanBodyWeightMale, ["height": "175"]), "68.3 kg")
        // Female 165 cm: 0.65*165 - 50.74 = 56.51 → 56.5
        XCTAssertEqual(value(WatchCalculatorCatalog.leanBodyWeightFemale, ["height": "165"]), "56.5 kg")
        XCTAssertNil(WatchCalculatorCatalog.leanBodyWeightMale.compute(["height": "0"]))
    }

    func testProbabilityFromOdds() {
        // 0.25 / 1.25 = 20%
        XCTAssertEqual(value(WatchCalculatorCatalog.probabilityFromOdds, ["odds": "0.25"]), "20.0 %")
        XCTAssertEqual(value(WatchCalculatorCatalog.probabilityFromOdds, ["odds": "1"]), "50.0 %")
        XCTAssertEqual(value(WatchCalculatorCatalog.probabilityFromOdds, ["odds": "0"]), "0.0 %")
        XCTAssertNil(WatchCalculatorCatalog.probabilityFromOdds.compute(["odds": "-1"]))
    }

    func testPredictiveValuesFromRawData() {
        // 100*40/(40+10) = 80; 100*90/(90+10) = 90
        XCTAssertEqual(value(WatchCalculatorCatalog.positivePredictiveValueData, ["tp": "40", "fp": "10"]), "80.0 %")
        XCTAssertEqual(value(WatchCalculatorCatalog.negativePredictiveValueData, ["tn": "90", "fn": "10"]), "90.0 %")
        XCTAssertNil(WatchCalculatorCatalog.positivePredictiveValueData.compute(["tp": "0", "fp": "0"]))
    }

    func testTemperatureConversion() {
        XCTAssertEqual(value(WatchCalculatorCatalog.temperatureConversion,
                             ["value": "37", "from": "degC", "to": "degF"]), "98.6 degF")
        XCTAssertEqual(value(WatchCalculatorCatalog.temperatureConversion,
                             ["value": "32", "from": "degF", "to": "degC"]), "0.0 degC")
        XCTAssertEqual(value(WatchCalculatorCatalog.temperatureConversion,
                             ["value": "100", "from": "degC", "to": "degC"]), "100.0 degC")
    }

    func testWeightConversion() {
        XCTAssertEqual(value(WatchCalculatorCatalog.weightConversion,
                             ["value": "70", "from": "kilogram", "to": "gram"]), "70000.00 gram")
        XCTAssertEqual(value(WatchCalculatorCatalog.weightConversion,
                             ["value": "500", "from": "gram", "to": "kilogram"]), "0.50 kilogram")
        XCTAssertEqual(value(WatchCalculatorCatalog.weightConversion,
                             ["value": "1", "from": "kilogram", "to": "milligram"]), "1000000.00 milligram")
    }

    func testVolumeConversion() {
        XCTAssertEqual(value(WatchCalculatorCatalog.volumeConversion,
                             ["value": "1", "from": "gallon (US, liquid)", "to": "litre"]), "3.79 litre")
        XCTAssertEqual(value(WatchCalculatorCatalog.volumeConversion,
                             ["value": "500", "from": "millilitre", "to": "litre"]), "0.50 litre")
        XCTAssertEqual(value(WatchCalculatorCatalog.volumeConversion,
                             ["value": "1000", "from": "microlitre", "to": "millilitre"]), "1.00 millilitre")
    }

    func testBatch3SpecsAreInCatalog() {
        let ids = Set(WatchCalculatorCatalog.all.map(\.id))
        for id in ["WinterFormula", "Transferrin", "ReticProdIndex", "UreaReducPercent",
                   "VeryLowDensityLipoprotein", "LeanBodyWgtM", "LeanBodyWgtF",
                   "ProbOdds", "PosPredValueData", "NegPredValueData",
                   "Temperature", "Weight", "Volume"] {
            XCTAssertTrue(ids.contains(id), "missing catalog spec \(id)")
        }
    }
}
