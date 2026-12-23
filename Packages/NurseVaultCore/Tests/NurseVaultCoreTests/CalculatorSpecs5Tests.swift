import XCTest
@testable import NurseVaultCore

/// Batch 5 specs — expected values computed from the original
/// Merck JS via scripts/native_calc/oracle.js (see gen_tests.py).
/// Numeric assertions use 0.11 tolerance (1-decimal formatting).
final class CalculatorSpecs5Tests: XCTestCase {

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

    func testBatch5SpecsAreInCatalog() {
        let ids = Set(WatchCalculatorCatalog.all.map { $0.id })
        for id in ["Kt_V_Formulae_Multi", "Likelihood", "LikelihoodRNData", "LikelihoodRPData", "LungVolumes", "MICriteriaLBBB", "MODS", "MaintenanceFluidChildren", "MartinLDL", "MedsScore", "MifflinStJeor", "Milan", "NIHStrokeScore", "NegPredVal", "PaO2_FIO2Ratio", "PeakExpFlow", "PneumoThorax", "PosPredValue", "ProstatismSymptomScore", "RheumatoidArthritisCDAI", "RheumatoidArthritisDAS28", "RomhiltEstes", "SOFA", "Sensitivity", "SodiumLipids", "SodiumProtein", "Specificity", "TIMI_STEMI", "TIMI_UA_NSTEMI", "TipsRisk", "UrinaryProteinExcretion", "UrineAnionGap", "VolumeDistUrea", "autoImmunehepatitis", "clockdrawing", "epworthsleepscale", "oddsprob", "plasmic", "revisedgenevascore", "westleycroupscore"] {
            XCTAssertTrue(ids.contains(id), "missing spec: {id}")
        }
    }

    func testKtVFormulaeMulti() {
        let inputs: [String: String] = ["BUN_Pre": "15", "BUN_Pre_unit": "mg%", "BUN_Post": "15", "BUN_Post_unit": "mg%", "Hours": "10.0", "Hours_unit": "hr", "UF_Vol": "10.0", "UF_Vol_unit": "L", "Weight_Post": "70", "Weight_Post_unit": "kg"]
        let rows = spec(byID: "Kt_V_Formulae_Multi")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Kt/V Daugirdas", 0.15, accuracy: 0.11)
        assertRow(rows, "Kt/V Lowrie", 0, accuracy: 0.51)
        assertRow(rows, "Kt/V Keshaviah", 0, accuracy: 0.51)
        assertRow(rows, "Kt/V Barth", -0.66, accuracy: 0.11)
        assertRow(rows, "Kt/V Basile", -0.28, accuracy: 0.11)
        assertRow(rows, "Kt/V Jindal", -1.20, accuracy: 0.11)
        assertRow(rows, "Kt/V Kerr", -1.48, accuracy: 0.11)
    }

    func testLikelihood() {
        let inputs: [String: String] = ["Sensitivity": "0.5", "Sensitivity_unit": "fraction", "Specificity": "0.5", "Specificity_unit": "fraction"]
        let rows = spec(byID: "Likelihood")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "LR Pos", 1, accuracy: 0.51)
        assertRow(rows, "LR Neg", 1, accuracy: 0.51)
    }

    func testLikelihoodRNData() {
        let inputs: [String: String] = ["True_Pos": "10.0", "False_Pos": "10.0", "True_Neg": "10.0", "False_Neg": "10.0"]
        let rows = spec(byID: "LikelihoodRNData")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Sensitivity", 0.50, accuracy: 0.11)
        assertRow(rows, "Specificity", 0.50, accuracy: 0.11)
        assertRow(rows, "LR Neg", 1, accuracy: 0.51)
    }

    func testLikelihoodRPData() {
        let inputs: [String: String] = ["True_Pos": "10.0", "False_Pos": "10.0", "True_Neg": "10.0", "False_Neg": "10.0"]
        let rows = spec(byID: "LikelihoodRPData")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Sensitivity", 0.50, accuracy: 0.11)
        assertRow(rows, "Specificity", 0.50, accuracy: 0.11)
        assertRow(rows, "LR Pos", 1, accuracy: 0.51)
    }

    func testLungVolumes() {
        let inputs: [String: String] = ["Exp_Reserve_Vol": "10.0", "Exp_Reserve_Vol_unit": "L", "Residual_Vol": "10.0", "Residual_Vol_unit": "L", "Insp_Reserve_Vol": "10.0", "Insp_Reserve_Vol_unit": "L", "Tidal_Vol": "10.0", "Tidal_Vol_unit": "L", "Closing_Vol": "10.0", "Closing_Vol_unit": "L"]
        let rows = spec(byID: "LungVolumes")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Func Res Cap", 20, accuracy: 0.51)
        assertRow(rows, "Insp Cap", 20, accuracy: 0.51)
        assertRow(rows, "Total Lung Cap", 40, accuracy: 0.51)
        assertRow(rows, "Vital Cap", 30, accuracy: 0.51)
        assertRow(rows, "Closing Cap", 20, accuracy: 0.51)
        assertRow(rows, "CV VC Ratio", 33.33, accuracy: 0.11)
        assertRow(rows, "CC TLC Ratio", 50, accuracy: 0.51)
        assertRow(rows, "RV TLC Ratio", 25, accuracy: 0.51)
    }

    func testMICriteriaLBBB() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "MICriteriaLBBB")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "M.I. Criteria: 5 Points: 88 % MI" }, "missing interpretation M.I. Criteria: 5 Points: 88 % MI")
    }

    func testMODS() {
        let inputs: [String: String] = ["PaO2": "95", "PaO2_unit": "mmHg", "FIO2": "0.21", "FIO2_unit": "%O2", "Central_Venous_Pressure": "80", "Central_Venous_Pressure_unit": "mmHg", "Mean_Arterial_Pressure": "80", "Mean_Arterial_Pressure_unit": "mmHg", "Heart_Rate": "72", "Platelets": "250", "Platelets_unit": "x10(3)/mcL", "Bilirubin": "10.0", "Bilirubin_unit": "mcmol/L", "Creatinine": "1.0", "Creatinine_unit": "mcmol/L", "Glasgow_Coma_Score": "5"]
        let rows = spec(byID: "MODS")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "PaO 2 /FIO 2", 45238.1, accuracy: 0.11)
        assertRow(rows, "Pressure Adjusted Heart Rate", 72, accuracy: 0.51)
        assertRow(rows, "MODS Score", 8, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "MODS Score: 5 to 8 points: ICU Mort 3-5%; Hosp Mort 16%; ICU Stay 6 Days" }, "missing interpretation MODS Score: 5 to 8 points: ICU Mort 3-5%; Hosp Mort 16%; ICU Stay 6 Days")
    }

    func testMaintenanceFluidChildren() {
        let inputs: [String: String] = ["Weight": "35", "Weight_unit": "kg"]
        let rows = spec(byID: "MaintenanceFluidChildren")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Fluid Rate", 75, accuracy: 0.51)
    }

    func testMartinLDL() {
        let inputs: [String: String] = ["Total_Cholesterol": "200", "Total_Cholesterol_unit": "mg/dL", "HDL_Cholesterol": "50", "HDL_Cholesterol_unit": "mg/dL", "Triglycerides": "150"]
        let rows = spec(byID: "MartinLDL")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Non-HDL Cholesterol", 150, accuracy: 0.51)
        assertRow(rows, "Novel Factor", 5.7, accuracy: 0.11)
        assertRow(rows, "LDL Cholesterol", 123.7, accuracy: 0.11)
    }

    func testMedsScore() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "MedsScore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Mortality risk: 5 to 7 points: 2 - 4.4%" }, "missing interpretation Mortality risk: 5 to 7 points: 2 - 4.4%")
    }

    func testMifflinStJeor() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Weight": "70", "Weight_unit": "kg", "Height": "175", "Height_unit": "cm", "Sex": "Male"]
        let rows = spec(byID: "MifflinStJeor")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "REE", 1474, accuracy: 0.51)
    }

    func testMilan() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2"]
        let rows = spec(byID: "Milan")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Milan Criteria Interpretation: 1 to 3 points: Transplantation may be futile" }, "missing interpretation Milan Criteria Interpretation: 1 to 3 points: Transplantation may be futile")
    }

    func testNIHStrokeScore() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2", "cc9": "Option 2", "cc10": "Option 2", "cc11": "Option 2", "cc12": "Option 2", "cc13": "Option 2", "cc14": "Option 2", "cc15": "Option 2"]
        let rows = spec(byID: "NIHStrokeScore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testNegPredVal() {
        let inputs: [String: String] = ["Prevalence": "0.5", "Prevalence_unit": "fraction", "Sensitivity": "0.5", "Sensitivity_unit": "fraction", "Specificity": "0.5", "Specificity_unit": "fraction"]
        let rows = spec(byID: "NegPredVal")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "NPV", 50, accuracy: 0.51)
    }

    func testPaO2FIO2Ratio() {
        let inputs: [String: String] = ["p_aO2": "10.0", "p_aO2_unit": "mmHg", "FIO2": "0.21", "FIO2_unit": "fractionO2"]
        let rows = spec(byID: "PaO2_FIO2Ratio")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "p aO2 FIO2 Ratio", 47.62, accuracy: 0.11)
    }

    func testPeakExpFlow() {
        let inputs: [String: String] = ["Height": "175", "Height_unit": "cm", "Age": "65", "Age_unit": "yr"]
        let rows = spec(byID: "PeakExpFlow")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "PEF Female", 439, accuracy: 0.51)
        assertRow(rows, "PEF Male", 568, accuracy: 0.51)
    }

    func testPneumoThorax() {
        let inputs: [String: String] = ["Lung_Diameter": "10.0", "Lung_Diameter_unit": "cm", "Hemithorax_Diameter": "10.0", "Hemithorax_Diameter_unit": "cm"]
        let rows = spec(byID: "PneumoThorax")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Percent Pneumo", 0, accuracy: 0.51)
    }

    func testPosPredValue() {
        let inputs: [String: String] = ["Prevalence": "0.5", "Prevalence_unit": "fraction", "Sensitivity": "0.5", "Sensitivity_unit": "fraction", "Specificity": "0.5", "Specificity_unit": "fraction"]
        let rows = spec(byID: "PosPredValue")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "PPV", 50, accuracy: 0.51)
    }

    func testProstatismSymptomScore() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2"]
        let rows = spec(byID: "ProstatismSymptomScore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "IPSS Score: 0 to 7 Points: Minimal symptoms" }, "missing interpretation IPSS Score: 0 to 7 Points: Minimal symptoms")
    }

    func testRheumatoidArthritisCDAI() {
        let inputs: [String: String] = ["PGA": "10.0", "EGA": "10.0", "TJC": "10.0", "SJC": "10.0", "TJC_box": "Joint 1,Joint 2,Joint 3,Joint 4,Joint 5,Joint 6,Joint 7,Joint 8,Joint 9,Joint 10,Joint 11,Joint 12,Joint 13,Joint 14,Joint 15,Joint 16,Joint 17,Joint 18,Joint 19,Joint 20,Joint 21,Joint 22,Joint 23,Joint 24,Joint 25,Joint 26,Joint 27,Joint 28", "SJC_box": "Joint 1,Joint 2,Joint 3,Joint 4,Joint 5,Joint 6,Joint 7,Joint 8,Joint 9,Joint 10,Joint 11,Joint 12,Joint 13,Joint 14,Joint 15,Joint 16,Joint 17,Joint 18,Joint 19,Joint 20,Joint 21,Joint 22,Joint 23,Joint 24,Joint 25,Joint 26,Joint 27,Joint 28"]
        let rows = spec(byID: "RheumatoidArthritisCDAI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "TJC", 28, accuracy: 0.51)
        assertRow(rows, "SJC", 28, accuracy: 0.51)
        assertRow(rows, "CDAI", 76, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "CDAI Interpretation: > 22 CDAI: High Disease Activity" }, "missing interpretation CDAI Interpretation: > 22 CDAI: High Disease Activity")
    }

    func testRheumatoidArthritisDAS28() {
        let inputs: [String: String] = ["ESR": "10.0", "GH": "10.0", "TJC": "10.0", "SJC": "10.0", "TJC_box": "Joint 1,Joint 2,Joint 3,Joint 4,Joint 5,Joint 6,Joint 7,Joint 8,Joint 9,Joint 10,Joint 11,Joint 12,Joint 13,Joint 14,Joint 15,Joint 16,Joint 17,Joint 18,Joint 19,Joint 20,Joint 21,Joint 22,Joint 23,Joint 24,Joint 25,Joint 26,Joint 27,Joint 28", "SJC_box": "Joint 1,Joint 2,Joint 3,Joint 4,Joint 5,Joint 6,Joint 7,Joint 8,Joint 9,Joint 10,Joint 11,Joint 12,Joint 13,Joint 14,Joint 15,Joint 16,Joint 17,Joint 18,Joint 19,Joint 20,Joint 21,Joint 22,Joint 23,Joint 24,Joint 25,Joint 26,Joint 27,Joint 28"]
        let rows = spec(byID: "RheumatoidArthritisDAS28")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "TJC", 28, accuracy: 0.51)
        assertRow(rows, "SJC", 28, accuracy: 0.51)
        assertRow(rows, "DAS 28", 6.2, accuracy: 0.11)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "DAS 28 Interpretation: > 5.1 DAS28: High Disease Activity" }, "missing interpretation DAS 28 Interpretation: > 5.1 DAS28: High Disease Activity")
    }

    func testRomhiltEstes() {
        let inputs: [String: String] = ["checklist": "cc1", "cc6": "Option 2"]
        let rows = spec(byID: "RomhiltEstes")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "LVH Score: 4 Points: LVH likely" }, "missing interpretation LVH Score: 4 Points: LVH likely")
    }

    func testSOFA() {
        let inputs: [String: String] = ["PaO2": "95", "PaO2_unit": "mmHg", "FIO2": "0.21", "FIO2_unit": "%O2", "Platelets": "250", "Platelets_unit": "x10(3)/mcL", "Total_Bilirubin": "10.0", "Total_Bilirubin_unit": "mg/dL", "Glasgow_Coma_Score": "5", "Creatinine": "1.0", "Creatinine_unit": "mg/dL", "Urine_Output": "40", "Ventilatory_Support": "No", "Blood_Pressure": "Mean arterial pressure <70 mmHg"]
        let rows = spec(byID: "SOFA")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "PaO 2 /FIO 2", 45238, accuracy: 0.51)
        assertRow(rows, "SOFA Score", 12, accuracy: 0.51)
    }

    func testSensitivity() {
        let inputs: [String: String] = ["True_positives": "10.0", "False_negatives": "10.0"]
        let rows = spec(byID: "Sensitivity")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Sens", 50, accuracy: 0.51)
    }

    func testSodiumLipids() {
        let inputs: [String: String] = ["Triglycerides": "150", "Triglycerides_unit": "mg/dL"]
        let rows = spec(byID: "SodiumLipids")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Na Change", 0.30, accuracy: 0.11)
    }

    func testSodiumProtein() {
        let inputs: [String: String] = ["Serum_Protein": "10.0", "Serum_Protein_unit": "gm/dL"]
        let rows = spec(byID: "SodiumProtein")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Na Change", 0.50, accuracy: 0.11)
    }

    func testSpecificity() {
        let inputs: [String: String] = ["True_Negatives": "10.0", "False_Positives": "10.0"]
        let rows = spec(byID: "Specificity")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Spec", 50, accuracy: 0.51)
    }

    func testTIMISTEMI() {
        let inputs: [String: String] = ["checklist": "cc1", "cc8": "Option 2"]
        let rows = spec(byID: "TIMI_STEMI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "TIMI Risk Score Predicts 30 Day Mortality After an MI: 3 Points: 4.4%" }, "missing interpretation TIMI Risk Score Predicts 30 Day Mortality After an MI: 3 Points: 4.4%")
    }

    func testTIMIUANSTEMI() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "TIMI_UA_NSTEMI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "TIMI Score and 2 week Death / MI Risk ** Death / MI / Urgent Revasc Risk Interpretation: 0 to 1 Point: 3% ** 5%" }, "missing interpretation TIMI Score and 2 week Death / MI Risk ** Death / MI / Urgent Revasc Risk Interpretation: 0 to 1 Point: 3% ** 5%")
    }

    func testTipsRisk() {
        let inputs: [String: String] = ["Creat": "1.0", "Creat_unit": "mg/dL", "Bili": "10.0", "Bili_unit": "mg/dL", "INR": "10.0", "INR_unit": "ratio", "Cause": "Viral or other liver disese", "Days": "7"]
        let rows = spec(byID: "TipsRisk")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Risk Score", 4.09, accuracy: 0.11)
        assertRow(rows, "Survival", 0.51, accuracy: 0.11)
    }

    func testUrinaryProteinExcretion() {
        let inputs: [String: String] = ["Spot_Urine_Protein": "10.0", "Spot_Urine_Protein_unit": "mg/dL", "Spot_Urine_Creat": "1.0", "Spot_Urine_Creat_unit": "mg/dL"]
        let rows = spec(byID: "UrinaryProteinExcretion")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Protein Excreted", 10, accuracy: 0.51)
    }

    func testUrineAnionGap() {
        let inputs: [String: String] = ["Na": "10.0", "K": "10.0", "Cl": "10.0"]
        let rows = spec(byID: "UrineAnionGap")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Urine AG", 10, accuracy: 0.51)
    }

    func testVolumeDistUrea() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg"]
        let rows = spec(byID: "VolumeDistUrea")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "VDU Females", 33.87, accuracy: 0.11)
        assertRow(rows, "VDU Males", 38.59, accuracy: 0.11)
    }

    func testAutoImmunehepatitis() {
        let inputs: [String: String] = ["checklist": "cc5", "cc1": "Option 2", "cc2": "<3", "cc3": "1", "cc4": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2", "cc11": "Option 2", "cc12": "Option 2"]
        let rows = spec(byID: "autoImmunehepatitis")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Pre-treatment AIH prediction: 0 to 9 Points: Less likely AIH" }, "missing interpretation Pre-treatment AIH prediction: 0 to 9 Points: Less likely AIH")
    }

    func testClockdrawing() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "clockdrawing")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "CDT Score: 1 to 3 points: Possible cognitive impairment" }, "missing interpretation CDT Score: 1 to 3 points: Possible cognitive impairment")
    }

    func testEpworthsleepscale() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2"]
        let rows = spec(byID: "epworthsleepscale")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "ESS Interpretation: 7 to 8 points: Average sleepiness" }, "missing interpretation ESS Interpretation: 7 to 8 points: Average sleepiness")
    }

    func testOddsprob() {
        let inputs: [String: String] = ["Probability": "10.0", "Probability_unit": "fraction"]
        let rows = spec(byID: "oddsprob")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Odds", -1.11, accuracy: 0.11)
    }

    func testPlasmic() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "plasmic")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testRevisedgenevascore() {
        let inputs: [String: String] = ["checklist": "cc1", "cc7": "Option 2"]
        let rows = spec(byID: "revisedgenevascore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testWestleycroupscore() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2"]
        let rows = spec(byID: "westleycroupscore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }
}
