import XCTest
@testable import NurseVaultCore

/// Batch 6 specs — expected values computed from the original
/// Merck JS via scripts/native_calc/oracle.js (see gen_tests.py).
/// Numeric assertions use 0.11 tolerance (1-decimal formatting).
final class CalculatorSpecs6Tests: XCTestCase {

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

    func testBatch6SpecsAreInCatalog() {
        let ids = Set(WatchCalculatorCatalog.all.map { $0.id })
        for id in ["BenefitIncrease", "BodyMassIndexBoys", "BodyMassIndexGirls", "CommunityAcqPneumonia", "CreatinineCl_Sanaka", "DLCO_Anemia", "GFR_CKD_EPI", "GFR_CKD_EPI_2021", "GFR_CKD_EPI_by_Cystatin_2012", "GRACE2Score", "PediatricETTubeSize", "SolitaryPulmNod_Cummings", "WHOInfantHeadCircForAge", "WHOInfantLengthForAge", "WHOInfantWeightForAge", "WHOInfantWeightForLength", "abc", "acetaminophentox2023", "cirrhosisprobability_mc", "ecog", "fib4_multidx", "gfr_ckd_epi_with_cystatin_2021", "maggic", "meld3", "neonatalsepsis", "pft_gli_22", "qtintervalcorrection"] {
            XCTAssertTrue(ids.contains(id), "missing spec: {id}")
        }
    }

    func testBenefitIncrease() {
        let inputs: [String: String] = ["Control_Event_Rate": "10.0", "Control_Event_Rate_unit": "fraction", "Exp_Event_Rate": "10.0", "Exp_Event_Rate_unit": "fraction"]
        let rows = spec(byID: "BenefitIncrease")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Abs Benefit Increase", 0, accuracy: 0.51)
        assertRow(rows, "Rel Benefit Increase", 0, accuracy: 0.51)
    }

    func testBodyMassIndexBoys() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Height": "140", "Height_unit": "cm", "Weight": "35", "Weight_unit": "kg"]
        let rows = spec(byID: "BodyMassIndexBoys")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "BMI", 17.9, accuracy: 0.11)
        assertRow(rows, "Z-score", 0.5, accuracy: 0.11)
        assertRow(rows, "Percentile", 70.5, accuracy: 0.11)
        assertRow(rows, "BMI 95 th percentile", 22.2, accuracy: 0.11)
    }

    func testBodyMassIndexGirls() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "yr", "Height": "140", "Height_unit": "cm", "Weight": "35", "Weight_unit": "kg"]
        let rows = spec(byID: "BodyMassIndexGirls")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "BMI", 17.9, accuracy: 0.11)
        assertRow(rows, "Z-score", 0.4, accuracy: 0.11)
        assertRow(rows, "Percentile", 65.5, accuracy: 0.11)
        assertRow(rows, "BMI 95 th percentile", 23, accuracy: 0.51)
    }

    func testCommunityAcqPneumonia() {
        let inputs: [String: String] = ["checklist": "cc3", "cc1": "Option 2", "cc2": "10.0"]
        let rows = spec(byID: "CommunityAcqPneumonia")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testCreatinineClSanaka() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Serum_Creat": "1.0", "Serum_Creat_unit": "mg/dL", "Plasma_Albumin": "4.2", "Plasma_Albumin_unit": "gm/dL", "Weight": "70", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "CreatinineCl_Sanaka")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "CrCl", 78.26, accuracy: 0.11)
    }

    func testDLCOAnemia() {
        let inputs: [String: String] = ["Age": "65", "Hgb": "14", "Hgb_unit": "g/dL", "DLCO_Predicted": "25", "Sex": "Male"]
        let rows = spec(byID: "DLCO_Anemia")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "DLCO Predicted Corrected", 24.57, accuracy: 0.11)
    }

    func testGFRCKDEPI() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Serum_creatinine": "1.0", "Serum_creatinine_unit": "mg/dL", "Sex": "Male", "Race": "Black"]
        let rows = spec(byID: "GFR_CKD_EPI")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "GFR", 91.13, accuracy: 0.11)
    }

    func testGFRCKDEPI2021() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Serum_Creatinine": "1.0", "Serum_Creatinine_unit": "mg/dL", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "GFR_CKD_EPI_2021")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "eGFR", 84, accuracy: 0.51)
        assertRow(rows, "BSA", 1.8, accuracy: 0.11)
        assertRow(rows, "eGFR for this BSA", 89, accuracy: 0.51)
    }

    func testGFRCKDEPIbyCystatin2012() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Cystatin_C": "10.0", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "GFR_CKD_EPI_by_Cystatin_2012")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "eGFR", 4, accuracy: 0.51)
        assertRow(rows, "BSA", 1.8, accuracy: 0.11)
        assertRow(rows, "eGFR for this BSA", 4, accuracy: 0.51)
    }

    func testGRACE2Score() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Heart_Rate": "72", "Systolic_BP": "120", "Systolic_BP_unit": "mmHg", "Serum_Creatinine": "1.0", "Serum_Creatinine_unit": "mg/dL", "Killip": "Class 2: pulmonary rales", "Arrest": "Yes", "Enzymes": "Yes", "ST_Seg_Dev": "Yes"]
        let rows = spec(byID: "GRACE2Score")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "GRACE Score", 164, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "GRACE 2.0 Score and Estimation 6-Month Mortality from Admission: 150 to 173 points: 21 to 30% Mortality" }, "missing interpretation GRACE 2.0 Score and Estimation 6-Month Mortality from Admission: 150 to 173 points: 21 to 30% Mortality")
    }

    func testPediatricETTubeSize() {
        let inputs: [String: String] = ["Age": "5", "Age_unit": "yr"]
        let rows = spec(byID: "PediatricETTubeSize")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Uncuffed endotracheal tube size", 5.0, accuracy: 0.11)
        assertRow(rows, "Cuffed endotracheal tube size", 4.5, accuracy: 0.11)
    }

    func testSolitaryPulmNodCummings() {
        let inputs: [String: String] = ["Patient_age_pulldown": "30 to 39 years old (0.24)", "Nodule_size_pulldown": "1.1 to 2 cm (0.74)", "Edge_on_CXR_pulldown": "Well defined, lobular (1.27)", "Tomographic_appearance_pulldown": "Malignant (37.2)", "Edge_by_CT_pulldown": "Smooth (0.3)", "Calcification_on_tomography_pulldown": "Calcified (0)", "Calcification_on_CT_pulldown": "In phantom (benign) (0.07)", "Growth_rate_pulldown": "<7 days (0)", "Location_pulldown": "Upper or middle lobe (1.22)", "Max_cavity_wall_thickness_pulldown": "≤4 mm (0.07)", "Smoking_history_pulldown": "Current cigarette smoker (2.27)", "Hemoptysis_pulldown": "Yes (5.08)", "Previous_malignancy_pulldown": "Yes (4.95)"]
        let rows = spec(byID: "SolitaryPulmNod_Cummings")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Post test odds", 0, accuracy: 0.51)
        assertRow(rows, "Cancer probability", 0, accuracy: 0.51)
    }

    func testWHOInfantHeadCircForAge() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "mo", "Head_circumference": "100", "Head_circumference_unit": "cm", "Sex": "Male"]
        let rows = spec(byID: "WHOInfantHeadCircForAge")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z-score", 43.1, accuracy: 0.11)
        assertRow(rows, "Percentile", 99.9, accuracy: 0.11)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "Head Circumference for Age Percentile Interpretation: >=98 Percentile: Macrocephaly" }, "missing interpretation Head Circumference for Age Percentile Interpretation: >=98 Percentile: Macrocephaly")
    }

    func testWHOInfantLengthForAge() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "mo", "Length": "140", "Length_unit": "cm", "Sex": "Male"]
        let rows = spec(byID: "WHOInfantLengthForAge")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 29.2, accuracy: 0.11)
        assertRow(rows, "Percentile", 99.9, accuracy: 0.11)
    }

    func testWHOInfantWeightForAge() {
        let inputs: [String: String] = ["Age": "10", "Age_unit": "mo", "Weight": "35", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "WHOInfantWeightForAge")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Z Score", 13, accuracy: 0.51)
        assertRow(rows, "Percentile", 99.9, accuracy: 0.11)
    }

    func testWHOInfantWeightForLength() {
        let inputs: [String: String] = ["Length": "140", "Length_unit": "cm", "Weight": "35", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "WHOInfantWeightForLength")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testAbc() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Urea": "15", "Urea_unit": "mmol/L", "Albumin": "4.2", "Albumin_unit": "g/L", "Creatinine": "1.0", "Creatinine_unit": "mcmol/L", "ASA_Score": "5", "Altered_Mental_Status": "Yes", "Cirrhosis": "Yes", "Metastatic_Cancer": "Yes"]
        let rows = spec(byID: "abc")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "ABC Score", 15, accuracy: 0.51)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "ABC Score Interpretation: 8 to 18 points: 34% 30-day mortality" }, "missing interpretation ABC Score Interpretation: 8 to 18 points: 34% 30-day mortality")
    }

    func testAcetaminophentox2023() {
        let inputs: [String: String] = ["Time_After_Ingestion": "5", "Time_After_Ingestion_unit": "Hours", "Acetaminophen_Level": "7.4", "Acetaminophen_Level_unit": "mcg/mL"]
        let rows = spec(byID: "acetaminophentox2023")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
    }

    func testCirrhosisprobabilitymc() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Platelets": "250", "ALT": "30", "AST": "30", "Top_Normal_AST": "30", "INR": "10.0", "INR_unit": "ratio"]
        let rows = spec(byID: "cirrhosisprobability_mc")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "CDS", 6, accuracy: 0.51)
        assertRow(rows, "Lok Index", 1, accuracy: 0.51)
        assertRow(rows, "GUCI", 4, accuracy: 0.51)
        assertRow(rows, "APRI", 0.40, accuracy: 0.11)
        assertRow(rows, "FIB4", 1.42, accuracy: 0.11)
        XCTAssertTrue(rows.contains { $0.label == "Interpretation" && $0.value == "CDS Interpretation: 0 to 7 Points: Cirrhosis less likely" }, "missing interpretation CDS Interpretation: 0 to 7 Points: Cirrhosis less likely")
    }

    func testEcog() {
        let inputs: [String: String] = ["Scale": "Strenuous physical activity restricted; fully ambulatory and able to carry out light work"]
        let rows = spec(byID: "ecog")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "ECOG Performance Status", 1, accuracy: 0.51)
    }

    func testFib4multidx() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Platelets": "250", "Platelets_unit": "count/microL", "AST": "30", "AST_unit": "Units/L", "ALT": "30", "ALT_unit": "Units/L", "Type_of_liver_disease": "Non-MASLD"]
        let rows = spec(byID: "fib4_multidx")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "FIB-4", 1424.08, accuracy: 0.11)
    }

    func testGfrckdepiwithcystatin2021() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Serum_Creatinine": "1.0", "Serum_Creatinine_unit": "mg/dL", "Cystatin_C": "10.0", "Height": "175", "Height_unit": "cm", "Weight": "70", "Weight_unit": "kg", "Sex": "Male"]
        let rows = spec(byID: "gfr_ckd_epi_with_cystatin_2021")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "eGFR", 14, accuracy: 0.51)
        assertRow(rows, "BSA", 1.8, accuracy: 0.11)
        assertRow(rows, "eGFR for this BSA", 15, accuracy: 0.51)
    }

    func testMaggic() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Ejection_Fraction": "10.0", "Ejection_Fraction_unit": "%", "Systolic_Blood_Pressure": "120", "Systolic_Blood_Pressure_unit": "mmHg", "Body_Mass_Index": "10.0", "Creatinine": "1.0", "Creatinine_unit": "mcmol/L", "Sex": "Male", "NYHA_Class": "Class II", "On_Beta_Blocker": "Yes", "On_ACEI_ARB": "Yes", "Smoker": "Yes", "Diabetes": "Yes", "COPD": "Yes", "HF_Dx_Within_18_Months": "Yes"]
        let rows = spec(byID: "maggic")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "MAGGIC Score", 31, accuracy: 0.51)
        assertRow(rows, "1-Year Mortality", 26.9, accuracy: 0.11)
        assertRow(rows, "3-Year Mortality", 55.6, accuracy: 0.11)
    }

    func testMeld3() {
        let inputs: [String: String] = ["Bilirubin": "10.0", "Bilirubin_unit": "mg/dL", "Creatinine": "1.0", "Creatinine_unit": "mg/dL", "INR": "10.0", "Sodium": "140", "Albumin": "4.2", "Albumin_unit": "g/dL", "Sex": "Male"]
        let rows = spec(byID: "meld3")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "MELD 3.0 Score", 37, accuracy: 0.51)
        assertRow(rows, "90-Day Survival Estimation", 33.2, accuracy: 0.11)
        assertRow(rows, "60-Day Survival Estimation", 47.3, accuracy: 0.11)
        assertRow(rows, "30-Day Survival Estimation", 68.3, accuracy: 0.11)
    }

    func testNeonatalsepsis() {
        let inputs: [String: String] = ["Highest_antepartum_maternal_temperature": "37", "Highest_antepartum_maternal_temperature_unit": "degF", "Hours_since_ROM": "10.0", "Hours_since_ROM_unit": "hr", "Maternal_GBS_status": "Positive", "Intrapartum_antibiotics": "Broad spectrum 2 to 3", "Clinical_exam_LR": "Equivocal exam", "Local_incidence_EOS_pulldown": "0.2/1000 births (39.646367)", "Gestation_weeks_pulldown": "35 weeks", "Gestation_days_pulldown": "1 day"]
        let rows = spec(byID: "neonatalsepsis")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "EOS_risk_at_birth", 0, accuracy: 0.51)
        assertRow(rows, "EOS_risk_after_exam", 0, accuracy: 0.51)
    }

    func testPftgli22() {
        let inputs: [String: String] = ["Age": "65", "Age_unit": "yr", "Height": "175", "Height_unit": "cm", "MFEV1": "100", "MFEV1_unit": "L", "MFVC": "3.5", "MFVC_unit": "L", "Sex": "Male"]
        let rows = spec(byID: "pft_gli_22")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "Measured FEV 1 /FVC ratio", 28.57, accuracy: 0.11)
        assertRow(rows, "Predicted FEV 1", 3.10, accuracy: 0.11)
        assertRow(rows, "FEV 1 percent predicted", 3228.24, accuracy: 0.11)
        assertRow(rows, "FEV 1 Z-score", 368.20, accuracy: 0.11)
        assertRow(rows, "FEV 1 LLN", 2.28, accuracy: 0.11)
        assertRow(rows, "FEV 1 ULN", 3.87, accuracy: 0.11)
        assertRow(rows, "Predicted FVC", 4.02, accuracy: 0.11)
        assertRow(rows, "FVC percent predicted", 87.01, accuracy: 0.11)
        assertRow(rows, "FVC Z-score", -0.84, accuracy: 0.11)
        assertRow(rows, "FVC LLN", 3.01, accuracy: 0.11)
        assertRow(rows, "FVC ULN", 5.05, accuracy: 0.11)
        assertRow(rows, "Predicted FEV 1 /FVC ratio", 0.78, accuracy: 0.11)
        assertRow(rows, "FEV 1 /FVC percent predicted", 3684.34, accuracy: 0.11)
        assertRow(rows, "FEV 1 /FVC ratio Z-score", 30470.29, accuracy: 0.11)
        assertRow(rows, "FEV 1 /FVC LLN", 0.65, accuracy: 0.11)
        assertRow(rows, "FEV 1 /FVC ULN", 0.88, accuracy: 0.11)
    }

    func testQtintervalcorrection() {
        let inputs: [String: String] = ["QT_Interval": "10.0", "QT_Interval_unit": "sec", "Heart_Rate": "72"]
        let rows = spec(byID: "qtintervalcorrection")?.compute(inputs)
        guard let rows else { XCTFail("expected non-nil result"); return }
        assertRow(rows, "RR Interval", 0.83, accuracy: 0.11)
        assertRow(rows, "QTI Corrected", 10.95, accuracy: 0.11)
    }
}
