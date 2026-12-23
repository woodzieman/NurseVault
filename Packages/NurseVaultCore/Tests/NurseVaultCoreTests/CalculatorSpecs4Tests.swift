import XCTest
@testable import NurseVaultCore

/// Batch 4 specs — expected values computed from the original
/// Merck JS via scripts/native_calc/oracle.js (see gen_tests.py).
/// Numeric assertions use 0.11 tolerance (1-decimal formatting).
final class CalculatorSpecs4Tests: XCTestCase {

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

    func testBatch4SpecsAreInCatalog() {
        let ids = Set(WatchCalculatorCatalog.all.map { $0.id })
        for id in ["AlcoholScreen", "AndrogenDef", "ApacheScore", "BODE", "BayesianAnalysis_1", "BayesianAnalysis_2", "BloodPressurePercentBoys", "BloodPressurePercentGirls", "CDAI", "CDCWeightForAgeBoys", "CDCWeightForAgeGirls", "CDCWeightForHeightBoys", "CDCWeightForHeightGirls", "CIWA", "CSFProtein", "CSF_WBC", "CVDinDM1", "CVRiskRevised2018", "CalciumAlbumin_SI", "CardiacOutput", "CardiacOutput_MC", "ChildTurPuScore", "CreatinineCl_SI", "DMSelfAssess", "EuroSCOREAdd", "FalseNegativeRateSSP", "FalsePositiveRateSSP", "FractExcAmylase", "FractExcSodium_SI", "Friedewald", "Friedewald_SI", "GFR_MDRD_Full", "GIPSS", "GeriatricDepression", "HASBLED", "HIT", "HeightPotential", "HendersonHasselbach", "HepatitisCriteria", "IntracranialBleedingRiskThrombolytics"] {
            XCTAssertTrue(ids.contains(id), "missing spec: {id}")
        }
    }

    func testAlcoholScreen() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2", "cc9": "Option 2", "cc10": "Option 2"]
        let rows = spec(byID: "AlcoholScreen")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Alcohol Screen Score: 8 to 15 Points: Medium risk" }, "missing interpretation Alcohol Screen Score: 8 to 15 Points: Medium risk")
    }

    func testAndrogenDef() {
        let inputs: [String: String] = ["checklist": "Major Criteria"]
        let rows = spec(byID: "AndrogenDef")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testApacheScore() {
        let inputs: [String: String] = ["cc14": "Option 2", "cc1": "39-40.9 (3 points)", "cc2": "130-159 (3 points)", "cc3": "140-179 (3 points)", "cc4": "35-49 (3 points)", "cc5": "350-499 (3 points)", "cc6": "pH 7.6-7.69 or HCO3 41-51.9 (3 points)", "cc7": "160-179 (3 points)", "cc8": "6-6.9 (3 points)", "cc9": "> 3.5 in ARF (8 points)", "cc10": "50-59.9 (2 points)", "cc11": "20-39.9 (2 points)", "cc12": "14 (1 point)", "cc13": "65-74 (5 points)"]
        let rows = spec(byID: "ApacheScore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Apache II Score / Approximate Mortality: 35 to 100 points: 85% non-op; 88% post-op" }, "missing interpretation Apache II Score / Approximate Mortality: 35 to 100 points: 85% non-op; 88% post-op")
    }

    func testBODE() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2"]
        let rows = spec(byID: "BODE")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testBayesianAnalysis1() {
        let inputs: [String: String] = ["Prevalence": "0.5", "Prevalence_unit": "fraction", "Sensitivity": "0.5", "Sensitivity_unit": "fraction", "Specificity": "0.5", "Specificity_unit": "fraction"]
        let rows = spec(byID: "BayesianAnalysis_1")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "True Pos", 0.250, accuracy: 0.11)
        assertRow(rows, "False Pos", 0.250, accuracy: 0.11)
        assertRow(rows, "True Neg", 0.250, accuracy: 0.11)
        assertRow(rows, "False Neg", 0.250, accuracy: 0.11)
        assertRow(rows, "Pos Pred Value", 50, accuracy: 0.51)
        assertRow(rows, "Neg Pred Value", 50, accuracy: 0.51)
        assertRow(rows, "LR Pos", 1, accuracy: 0.51)
        assertRow(rows, "LR Neg", 1, accuracy: 0.51)
        assertRow(rows, "Pre Test Odds", 1, accuracy: 0.51)
        assertRow(rows, "Post Odds Pos", 1, accuracy: 0.51)
        assertRow(rows, "Post Prob Pos", 0.500, accuracy: 0.11)
        assertRow(rows, "Post Odds Neg", 1, accuracy: 0.51)
        assertRow(rows, "Post Prob Neg", 0.500, accuracy: 0.11)
        assertRow(rows, "False Pos Rate", 50, accuracy: 0.51)
        assertRow(rows, "False Neg Rate", 50, accuracy: 0.51)
        assertRow(rows, "Overall Acc", 50, accuracy: 0.51)
    }

    func testBayesianAnalysis2() {
        let inputs: [String: String] = ["True_Pos": "10.0", "False_Pos": "10.0", "True_Neg": "10.0", "False_Neg": "10.0"]
        let rows = spec(byID: "BayesianAnalysis_2")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Sensitivity", 0.50, accuracy: 0.11)
        assertRow(rows, "Specificity", 0.50, accuracy: 0.11)
        assertRow(rows, "Prevalence", 0.50, accuracy: 0.11)
        assertRow(rows, "Pos Pred Value", 50, accuracy: 0.51)
        assertRow(rows, "Neg Pred Value", 50, accuracy: 0.51)
        assertRow(rows, "LR Pos", 1, accuracy: 0.51)
        assertRow(rows, "LR Neg", 1, accuracy: 0.51)
        assertRow(rows, "Pre Test Odds", 1, accuracy: 0.51)
        assertRow(rows, "Post Odds Pos", 1, accuracy: 0.51)
        assertRow(rows, "Post Prob Pos", 0.50, accuracy: 0.11)
        assertRow(rows, "Post Odds Neg", 1, accuracy: 0.51)
        assertRow(rows, "Post Prob Neg", 0.50, accuracy: 0.11)
        assertRow(rows, "False Pos Rate", 50, accuracy: 0.51)
        assertRow(rows, "False Neg Rate", 50, accuracy: 0.51)
        assertRow(rows, "Overall Acc", 50, accuracy: 0.51)
    }

    func testBloodPressurePercentBoys() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Height": "140", "Height_unit": "cm", "Systolic_BP": "120", "Systolic_BP_unit": "mmHg", "Diastolic_BP": "80", "Diastolic_BP_unit": "mmHg"]
        let rows = spec(byID: "BloodPressurePercentBoys")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Height Percentile", 57, accuracy: 0.51)
        assertRow(rows, "Systolic BP Percentile", 95, accuracy: 0.51)
        assertRow(rows, "Diastolic BP Percentile", 95, accuracy: 0.51)
        assertRow(rows, "SBP Threshold", 133, accuracy: 0.51)
        assertRow(rows, "DBP Threshold", 93, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Systolic BP Percentile Interpretation: >= 90 and < 95 Percentile: Prehypertensive Systolic Blood Pressure" }, "missing interpretation Systolic BP Percentile Interpretation: >= 90 and < 95 Percentile: Prehypertensive Systolic Blood Pressure")
    }

    func testBloodPressurePercentGirls() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Height": "140", "Height_unit": "cm", "Systolic_BP": "120", "Systolic_BP_unit": "mmHg", "Diastolic_BP": "80", "Diastolic_BP_unit": "mmHg"]
        let rows = spec(byID: "BloodPressurePercentGirls")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Height Percentile", 60, accuracy: 0.51)
        assertRow(rows, "Systolic BP Percentile", 95, accuracy: 0.51)
        assertRow(rows, "Diastolic BP Percentile", 96, accuracy: 0.51)
        assertRow(rows, "SBP Threshold", 132, accuracy: 0.51)
        assertRow(rows, "DBP Threshold", 91, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Systolic BP Percentile Interpretation: >= 95 Percentile: Hypertensive Systolic Blood Pressure" }, "missing interpretation Systolic BP Percentile Interpretation: >= 95 Percentile: Hypertensive Systolic Blood Pressure")
    }

    func testCDAI() {
        let inputs: [String: String] = ["checklist": "cc2", "cc3": "Option 2", "cc4": "Option 2", "cc11": "Option 2", "cc1": "10.0", "cc12": "10.0", "cc13": "10.0"]
        let rows = spec(byID: "CDAI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "CDAI Interpretation: 221 to 450 points: Moderately to severely active Crohn's disease" }, "missing interpretation CDAI Interpretation: 221 to 450 points: Moderately to severely active Crohn's disease")
    }

    func testCDCWeightForAgeBoys() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Weight": "35", "Weight_unit": "kg"]
        let rows = spec(byID: "CDCWeightForAgeBoys")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 0.46, accuracy: 0.11)
        assertRow(rows, "Percentile", 67.72, accuracy: 0.11)
    }

    func testCDCWeightForAgeGirls() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Weight": "35", "Weight_unit": "kg"]
        let rows = spec(byID: "CDCWeightForAgeGirls")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 0.28, accuracy: 0.11)
        assertRow(rows, "Percentile", 61.03, accuracy: 0.11)
    }

    func testCDCWeightForHeightBoys() {
        let inputs: [String: String] = ["Height": "100", "Height_unit": "cm", "Weight": "16", "Weight_unit": "kg"]
        let rows = spec(byID: "CDCWeightForHeightBoys")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 0.1, accuracy: 0.11)
        assertRow(rows, "Percentile", 55.2, accuracy: 0.11)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Weight for Height Percentile Interpretation: >= 5 and < 85 Percentile: Healthy weight" }, "missing interpretation Weight for Height Percentile Interpretation: >= 5 and < 85 Percentile: Healthy weight")
    }

    func testCDCWeightForHeightGirls() {
        let inputs: [String: String] = ["Height": "100", "Height_unit": "cm", "Weight": "16", "Weight_unit": "kg"]
        let rows = spec(byID: "CDCWeightForHeightGirls")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 0.3, accuracy: 0.11)
        assertRow(rows, "Percentile", 62.2, accuracy: 0.11)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Weight for Height Percentile Interpretation: >= 5 and < 85 Percentile: Healthy weight" }, "missing interpretation Weight for Height Percentile Interpretation: >= 5 and < 85 Percentile: Healthy weight")
    }

    func testCIWA() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2", "cc9": "Option 2", "cc10": "Option 2"]
        let rows = spec(byID: "CIWA")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "CIWA Score Interpretation: 10 to 15 Points: Mild withdrawal" }, "missing interpretation CIWA Score Interpretation: 10 to 15 Points: Mild withdrawal")
    }

    func testCSFProtein() {
        let inputs: [String: String] = ["Protein_CSF": "10.0", "Protein_CSF_unit": "mg/dL", "Protein_Serum": "10.0", "Protein_Serum_unit": "gm/dL", "HCT": "42", "HCT_unit": "%", "RBC_CSF": "10.0", "RBC_CSF_unit": "/mm^3", "RBC_Blood": "10.0", "RBC_Blood_unit": "million/mm^3"]
        let rows = spec(byID: "CSFProtein")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Protein", 9.99, accuracy: 0.11)
    }

    func testCSFWBC() {
        let inputs: [String: String] = ["WBC_CSF": "8", "WBC_CSF_unit": "/mm^3", "WBC_Blood": "8", "WBC_Blood_unit": "/mm^3", "RBC_CSF": "10.0", "RBC_CSF_unit": "/mm^3", "RBC_Blood": "10.0", "RBC_Blood_unit": "million/mm^3"]
        let rows = spec(byID: "CSF_WBC")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "WBC", 8, accuracy: 0.51)
    }

    func testCVDinDM1() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "years", "DM_Duration": "10.0", "DM_Duration_unit": "years", "Total_Cholesterol": "200", "Total_Cholesterol_unit": "mg/dL", "HDL_Cholesterol": "50", "HDL_Cholesterol_unit": "mg/dL", "HbA1C_DCCT": "10.0", "HbA1C_DCCT_unit": "%", "Systolic_Blood_Pressure": "120", "Systolic_Blood_Pressure_unit": "mmHg", "Smoker": "No", "Macroalbuminuria": "No", "Prior_CVD": "No"]
        let rows = spec(byID: "CVDinDM1")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Terms", 0.50, accuracy: 0.11)
        assertRow(rows, "CVD 5 Year Risk", 4.67, accuracy: 0.11)
    }

    func testCVRiskRevised2018() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Chol": "200", "Chol_unit": "mg/dL", "HDL": "50", "HDL_unit": "mg/dL", "SBP": "120", "SBP_unit": "mmHg", "Race": "Asian", "Sex": "Male", "On_Hypertension_Med": "Yes", "Diabetes": "Yes", "Smoker": "Yes"]
        let rows = spec(byID: "CVRiskRevised2018")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "10-year risk", 34.2, accuracy: 0.11)
    }

    func testCalciumAlbuminSI() {
        let inputs: [String: String] = ["Serum_Ca": "10.0", "Serum_Ca_unit": "mmol/L", "Patient_Albumin": "4.2", "Normal_Albumin": "44 g/L"]
        let rows = spec(byID: "CalciumAlbumin_SI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Ca", 10.80, accuracy: 0.11)
    }

    func testCardiacOutput() {
        let inputs: [String: String] = ["O2_Consumption": "10.0", "O2_Consumption_unit": "mL/min", "Hgb": "14", "Hgb_unit": "gm/dL", "O2Sat": "10.0", "O2Sat_unit": "%", "PaO2": "95", "PaO2_unit": "mmHg", "O2vSat": "10.0", "O2vSat_unit": "%", "PvO2": "10", "PvO2_unit": "mmHg"]
        let rows = spec(byID: "CardiacOutput")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "CaO2", 21.71, accuracy: 0.11)
        assertRow(rows, "CvO2", 19.07, accuracy: 0.11)
        assertRow(rows, "CO", 3.80, accuracy: 0.11)
    }

    func testCardiacOutputMC() {
        let inputs: [String: String] = ["O2_Consump": "10.0", "O2_Consump_unit": "mL/min", "Arterial_O2_Content": "10.0", "Arterial_O2_Content_unit": "mL/L", "Venous_O2_Content": "10.0", "Venous_O2_Content_unit": "mL/L", "HR": "72", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg"]
        let rows = spec(byID: "CardiacOutput_MC")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "BSA", 1.85, accuracy: 0.11)
    }

    func testChildTurPuScore() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2"]
        let rows = spec(byID: "ChildTurPuScore")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testCreatinineClSI() {
        let inputs: [String: String] = ["Urine_Creat": "1.0", "Urine_Creat_unit": "mcmol/L", "Serum_Creat": "1.0", "Serum_Creat_unit": "mcmol/L", "Days_Urine_Volume": "10.0", "Days_Urine_Volume_unit": "mL"]
        let rows = spec(byID: "CreatinineCl_SI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Creat Clear", 0, accuracy: 0.51)
    }

    func testDMSelfAssess() {
        let inputs: [String: String] = ["Weight": "70", "Weight_unit": "lb", "Height": "175", "Height_unit": "in", "checklist": "(-1)", "Age": "40-49 years", "Sex": "Male"]
        let rows = spec(byID: "DMSelfAssess")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "BMI", 2, accuracy: 0.51)
        assertRow(rows, "BMI Points", 0, accuracy: 0.51)
        assertRow(rows, "Diabetes Risk Score", 1, accuracy: 0.51)
    }

    func testEuroSCOREAdd() {
        let inputs: [String: String] = ["checklist": "cc4", "cc2": "Option 2", "cc3": "Option 2", "cc1": "60-64 (1 point)"]
        let rows = spec(byID: "EuroSCOREAdd")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "EuroSCORE: 6 to 45 points: High Risk" }, "missing interpretation EuroSCORE: 6 to 45 points: High Risk")
    }

    func testFalseNegativeRateSSP() {
        let inputs: [String: String] = ["Prevalence": "0.5", "Prevalence_unit": "fraction", "Sensitivity": "0.5", "Sensitivity_unit": "fraction"]
        let rows = spec(byID: "FalseNegativeRateSSP")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "True Pos", 0.250, accuracy: 0.11)
        assertRow(rows, "False Neg", 0.250, accuracy: 0.11)
        assertRow(rows, "Pre Test Odds", 1, accuracy: 0.51)
        assertRow(rows, "False Neg Rate", 50, accuracy: 0.51)
    }

    func testFalsePositiveRateSSP() {
        let inputs: [String: String] = ["Prevalence": "0.5", "Prevalence_unit": "fraction", "Specificity": "0.5", "Specificity_unit": "fraction"]
        let rows = spec(byID: "FalsePositiveRateSSP")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "False Pos", 0.250, accuracy: 0.11)
        assertRow(rows, "True Neg", 0.250, accuracy: 0.11)
        assertRow(rows, "False Pos Rate", 50, accuracy: 0.51)
    }

    func testFractExcAmylase() {
        let inputs: [String: String] = ["Urine_Amylase": "10.0", "Plasma_Creat": "1.0", "Plasma_Creat_unit": "mg/dL", "Plasma_Amylase": "10.0", "Urine_Creat": "1.0", "Urine_Creat_unit": "mg/dL"]
        let rows = spec(byID: "FractExcAmylase")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "FE Amylase", 100, accuracy: 0.51)
    }

    func testFractExcSodiumSI() {
        let inputs: [String: String] = ["Urine_Na": "10.0", "Urine_Na_unit": "mmol/L", "Serum_Na": "10.0", "Serum_Na_unit": "mmol/L", "Urine_Cr": "10.0", "Urine_Cr_unit": "mcmol/L", "Serum_Cr": "10.0", "Serum_Cr_unit": "mcmol/L"]
        let rows = spec(byID: "FractExcSodium_SI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "FENa", 100, accuracy: 0.51)
    }

    func testFriedewald() {
        let inputs: [String: String] = ["Total_Chol": "200", "Total_Chol_unit": "mg/dL", "HDL": "50", "HDL_unit": "mg/dL", "Triglyceride": "150", "Triglyceride_unit": "mg/dL"]
        let rows = spec(byID: "Friedewald")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "LDL", 120, accuracy: 0.51)
    }

    func testFriedewaldSI() {
        let inputs: [String: String] = ["Total_Chol": "200", "HDL": "50", "Triglyceride": "150"]
        let rows = spec(byID: "Friedewald_SI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "LDL", 81.82, accuracy: 0.11)
    }

    func testGFRMDRDFull() {
        let inputs: [String: String] = ["Serum_Creat": "1.0", "Serum_Creat_unit": "mg/dL", "Age": "65", "Age_unit": "yr", "BUN": "15", "BUN_unit": "mg/dL", "Albumin": "4.2", "Albumin_unit": "gm/dL", "Sex": "Male", "Race": "Non-Black"]
        let rows = spec(byID: "GFR_MDRD_Full")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "GFR", 81.21, accuracy: 0.11)
    }

    func testGIPSS() {
        let inputs: [String: String] = ["checklist": "cc2", "cc1": "Option 2"]
        let rows = spec(byID: "GIPSS")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testGeriatricDepression() {
        let inputs: [String: String] = ["cc1": "Option 2", "cc2": "Option 2", "cc3": "Option 2", "cc4": "Option 2", "cc5": "Option 2", "cc6": "Option 2", "cc7": "Option 2", "cc8": "Option 2", "cc9": "Option 2", "cc10": "Option 2", "cc11": "Option 2", "cc12": "Option 2", "cc13": "Option 2", "cc14": "Option 2", "cc15": "Option 2"]
        let rows = spec(byID: "GeriatricDepression")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Depression Scale: 0 to 5 Points: Depression unlikely" }, "missing interpretation Depression Scale: 0 to 5 Points: Depression unlikely")
    }

    func testHASBLED() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "HASBLED")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "HAS-BLED Score Interpretation: 1 point: 1.02 bleeds per 100 patient-years" }, "missing interpretation HAS-BLED Score Interpretation: 1 point: 1.02 bleeds per 100 patient-years")
    }

    func testHeightPotential() {
        let inputs: [String: String] = ["Height_Mother": "140", "Height_Mother_unit": "cm", "Height_Father": "140", "Height_Father_unit": "cm", "Sex": "Male"]
        let rows = spec(byID: "HeightPotential")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Height Potential", 146.5, accuracy: 0.11)
        assertRow(rows, "Z-score", -4.2, accuracy: 0.11)
        assertRow(rows, "Height Percentile", 0.1, accuracy: 0.11)
    }

    func testHendersonHasselbach() {
        let inputs: [String: String] = ["HCO3": "24", "PaCO2": "40", "PaCO2_unit": "mmHg"]
        let rows = spec(byID: "HendersonHasselbach")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "pH", 7.40, accuracy: 0.11)
    }

    func testHepatitisCriteria() {
        let inputs: [String: String] = ["Prothrombin_Time": "72", "Prothrombin_Time_unit": "sec", "Control_Prothrombin_Time": "72", "Control_Prothrombin_Time_unit": "sec", "Bilirubin": "10.0", "Bilirubin_unit": "mg/dL"]
        let rows = spec(byID: "HepatitisCriteria")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Index", 10, accuracy: 0.51)
    }

    func testIntracranialBleedingRiskThrombolytics() {
        let inputs: [String: String] = ["checklist": "cc1"]
        let rows = spec(byID: "IntracranialBleedingRiskThrombolytics")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Risk of Cerebral Bleeding: 0 to 1 point: 0.69% Risk" }, "missing interpretation Risk of Cerebral Bleeding: 0 to 1 point: 0.69% Risk")
    }
}
