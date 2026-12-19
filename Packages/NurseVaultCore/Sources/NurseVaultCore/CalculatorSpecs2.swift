import Foundation

// MARK: - Native calculators, batch 2
//
// Ported from the bundled Merck dataset HTML calculators (see each spec's
// `formulaNote` for the source file). Score checklists use `.multiChoice`
// fields; radio groups use `.choice`. All formulas were transcribed from
// the source `*_fx` functions and are covered by CalculatorSpecs2Tests.

extension WatchCalculatorCatalog {

    // MARK: Risk scores

    public static let chads2Vasc = WatchCalculatorSpec(
        id: "AtrialFibCHADSVASc",
        title: "CHA2DS2-VASc Score (Atrial Fibrillation)",
        category: "Scores",
        formulaNote: "CHADS2-VASc stroke-risk score — Merck dataset AtrialFibCHADSVASc.htm",
        fields: [
            CalcField("chf", "Congestive heart failure / LV dysfunction", .multiChoice(options: ["Present"])),
            CalcField("hypertension", "Hypertension", .multiChoice(options: ["Present"])),
            CalcField("diabetes", "Diabetes mellitus", .multiChoice(options: ["Present"])),
            CalcField("stroke", "History of stroke, TIA or thromboembolism", .multiChoice(options: ["Present"])),
            CalcField("vascular", "Vascular disease (MI, PVD, aortic atherosclerosis)", .multiChoice(options: ["Present"])),
            CalcField("age", "Age", .choice(options: ["<65", "65–74", "≥75"])),
            CalcField("sex", "Sex", .choice(options: ["Female", "Male"])),
        ],
        compute: { inputs in
            var score = 0
            if !calcSelected(inputs, "chf").isEmpty { score += 1 }
            if !calcSelected(inputs, "hypertension").isEmpty { score += 1 }
            if !calcSelected(inputs, "diabetes").isEmpty { score += 1 }
            if !calcSelected(inputs, "stroke").isEmpty { score += 2 }
            if !calcSelected(inputs, "vascular").isEmpty { score += 1 }
            switch inputs["age"] ?? "<65" {
            case "65–74": score += 1
            case "≥75": score += 2
            default: break
            }
            if inputs["sex"] == "Female" { score += 1 }
            var rows = [WatchCalcRow("CHA2DS2-VASc score", "\(score)")]
            let rates = ["0% per year", "1.3% per year", "2.2% per year", "3.2% per year", "4% per year"]
            if score <= 4 {
                rows.append(WatchCalcRow("Adjusted stroke rate", rates[score]))
            }
            return rows
        }
    )

    public static let apgarScore = WatchCalculatorSpec(
        id: "ApgarScore",
        title: "Apgar Score",
        category: "Scores",
        formulaNote: "Apgar 1/5-minute neonatal score — Merck dataset ApgarScore.htm",
        fields: [
            CalcField("heart", "Heart rate", .choice(options: ["≥100 /min", "<100 /min", "None"])),
            CalcField("respiratory", "Respiratory effort", .choice(options: ["Regular", "Irregular", "None"])),
            CalcField("tone", "Muscle tone", .choice(options: ["Active", "Moderate", "Limp"])),
            CalcField("reflex", "Reflex irritability", .choice(options: ["Crying", "Whimpering", "Silence"])),
            CalcField("color", "Color", .choice(options: ["Pink", "Bluish extremities", "Totally blue"])),
        ],
        compute: { inputs in
            // Each group scores 2 / 1 / 0 in option order.
            func group(_ key: String) -> Double? {
                guard let raw = inputs[key] else { return nil }
                let options = ["≥100 /min", "<100 /min", "None", "Regular", "Irregular", "None",
                               "Active", "Moderate", "Limp", "Crying", "Whimpering",
                               "Silence", "Pink", "Bluish extremities", "Totally blue"]
                guard let idx = options.firstIndex(of: raw) else { return nil }
                return Double(2 - (idx % 3))
            }
            guard let h = group("heart"), let r = group("respiratory"),
                  let t = group("tone"), let rf = group("reflex"), let c = group("color") else { return nil }
            let total = Int(h + r + t + rf + c)
            var rows = [WatchCalcRow("Apgar score", "\(total) / 10")]
            rows.append(WatchCalcRow("Interpretation", total >= 7 ? "Normal" : "Distress"))
            return rows
        }
    )

    public static let glasgowComaScale = WatchCalculatorSpec(
        id: "GlasgowComaScale",
        title: "Glasgow Coma Scale",
        category: "Scores",
        formulaNote: "Eye + verbal + motor response — Merck dataset GlasgowComaScale.htm",
        fields: [
            CalcField("eye", "Eye opening", .choice(options: ["Spontaneous", "To verbal command", "To pain", "None"])),
            CalcField("motor", "Best motor response", .choice(options: [
                "Obeys verbal command", "Localizes painful stimuli",
                "Flexion withdrawal", "Decorticate", "Decerebrate", "None"])),
            CalcField("verbal", "Best verbal response", .choice(options: [
                "Oriented conversation", "Disoriented conversation", "Inappropriate words",
                "Incomprehensible words", "Incomprehensible sounds", "None"])),
        ],
        compute: { inputs in
            let eye: [String: Double] = ["Spontaneous": 4, "To verbal command": 3, "To pain": 2, "None": 1]
            let motor: [String: Double] = [
                "Obeys verbal command": 6, "Localizes painful stimuli": 5,
                "Flexion withdrawal": 4, "Decorticate": 3, "Decerebrate": 2, "None": 1]
            let verbal: [String: Double] = [
                "Oriented conversation": 5, "Disoriented conversation": 4,
                "Inappropriate words": 3, "Incomprehensible words": 3,
                "Incomprehensible sounds": 2, "None": 1]
            guard let e = eye[inputs["eye"] ?? ""], let m = motor[inputs["motor"] ?? ""],
                  let v = verbal[inputs["verbal"] ?? ""] else { return nil }
            let total = Int(e + m + v)
            return [
                WatchCalcRow("Glasgow Coma Scale", "\(total)"),
                WatchCalcRow("Interpretation", total == 15 ? "Normal" : "Abnormal"),
            ]
        }
    )

    public static let bisapScore = WatchCalculatorSpec(
        id: "BISAPScore",
        title: "BISAP Score (Acute Pancreatitis)",
        category: "Scores",
        formulaNote: "BUN >25, altered mental status (GCS <15), SIRS, age >60, pleural effusion — Merck dataset BISAPScore.htm",
        fields: [
            CalcField("bun", "BUN > 25 mg/dL", .multiChoice(options: ["Present"])),
            CalcField("mental", "Abnormal mental status (GCS < 15)", .multiChoice(options: ["Present"])),
            CalcField("sirs", "Evidence of SIRS", .multiChoice(options: ["Present"])),
            CalcField("age", "Age > 60 years", .multiChoice(options: ["Present"])),
            CalcField("effusion", "Pleural effusion on imaging", .multiChoice(options: ["Present"])),
        ],
        compute: { inputs in
            let score = ["bun", "mental", "sirs", "age", "effusion"].reduce(0) {
                $0 + (calcSelected(inputs, $1).isEmpty ? 0 : 1)
            }
            return [
                WatchCalcRow("BISAP score", "\(score) / 5"),
                WatchCalcRow("Interpretation",
                             score <= 2 ? "Lower mortality (<2%)" : "Higher mortality (>15%)"),
            ]
        }
    )

    public static let percScore = WatchCalculatorSpec(
        id: "PERC",
        title: "PERC Rule (Pulmonary Embolism)",
        category: "Scores",
        formulaNote: "8 exclusion criteria; 0 points excludes PE in low-risk patients — Merck dataset PERC.htm",
        fields: [
            CalcField("age", "Age ≥ 50", .multiChoice(options: ["Present"])),
            CalcField("hr", "Heart rate ≥ 100 /min", .multiChoice(options: ["Present"])),
            CalcField("o2", "SpO₂ < 95%", .multiChoice(options: ["Present"])),
            CalcField("swelling", "Unilateral leg swelling", .multiChoice(options: ["Present"])),
            CalcField("hemoptysis", "Hemoptysis", .multiChoice(options: ["Present"])),
            CalcField("surgery", "Recent surgery or trauma", .multiChoice(options: ["Present"])),
            CalcField("history", "History of DVT or PE", .multiChoice(options: ["Present"])),
            CalcField("estrogen", "Use of estrogen hormone", .multiChoice(options: ["Present"])),
        ],
        compute: { inputs in
            let score = ["age", "hr", "o2", "swelling", "hemoptysis", "surgery", "history", "estrogen"]
                .reduce(0) { $0 + (calcSelected(inputs, $1).isEmpty ? 0 : 1) }
            return [
                WatchCalcRow("PERC score", "\(score) / 8"),
                WatchCalcRow("Interpretation",
                             score == 0 ? "Low risk of pulmonary embolism"
                                        : "Increased risk of pulmonary embolism"),
            ]
        }
    )

    public static let centorScore = WatchCalculatorSpec(
        id: "CentorMcIssacSoreThroatCriteria",
        title: "Centor / McIsaac Sore Throat Score",
        category: "Scores",
        formulaNote: "Age, fever >38 °C, no cough, tender nodes, tonsillar swelling/exudate — Merck dataset CentorMcIssacSoreThroatCriteria.htm",
        fields: [
            CalcField("age", "Age", .number(unit: "years"), placeholder: "25"),
            CalcField("temp", "Temperature", .number(unit: "°C"), placeholder: "38.5"),
            CalcField("cough", "Cough present", .choice(options: ["Yes", "No"])),
            CalcField("nodes", "Tender anterior cervical nodes", .choice(options: ["Yes", "No"])),
            CalcField("tonsils", "Tonsillar swelling or exudate", .choice(options: ["Yes", "No"])),
        ],
        compute: { inputs in
            guard let age = calcPositive(inputs, "age"), let temp = calcNumber(inputs, "temp"),
                  let cough = inputs["cough"], let nodes = inputs["nodes"],
                  let tonsils = inputs["tonsils"] else { return nil }
            var score = age >= 45 ? -1 : (age >= 15 ? 0 : 1)
            if temp > 38 { score += 1 }
            if cough == "No" { score += 1 }
            if nodes == "Yes" { score += 1 }
            if tonsils == "Yes" { score += 1 }
            let interpretation: String
            switch score {
            case ...0: interpretation = "2–3% chance of strep; no culture or antibiotics"
            case 1: interpretation = "4–6% chance of strep; no culture or antibiotics"
            case 2: interpretation = "10–12% chance of strep; culture and treat if positive"
            case 3: interpretation = "27–28% chance of strep; culture and treat if positive"
            default: interpretation = "38–63% chance of strep; culture and treat with antibiotic"
            }
            return [WatchCalcRow("Centor / McIsaac score", "\(score)"),
                    WatchCalcRow("Interpretation", interpretation)]
        }
    )

    public static let wellsDVT = WatchCalculatorSpec(
        id: "DVTScoreWells",
        title: "Wells Score — DVT",
        category: "Scores",
        formulaNote: "Wells criteria for deep vein thrombosis (alternative diagnosis −2) — Merck dataset DVTScoreWells.htm",
        fields: [
            CalcField("paralysis", "Paralysis, paresis or recent orthopedic casting", .multiChoice(options: ["Present"])),
            CalcField("bedridden", "Recently bedridden >3 days or major surgery within 12 weeks", .multiChoice(options: ["Present"])),
            CalcField("tenderness", "Localized tenderness in deep vein system", .multiChoice(options: ["Present"])),
            CalcField("entireLeg", "Swelling of entire leg", .multiChoice(options: ["Present"])),
            CalcField("calf", "Calf swelling ≥3 cm greater than other leg", .multiChoice(options: ["Present"])),
            CalcField("edema", "Pitting edema greater in symptomatic leg", .multiChoice(options: ["Present"])),
            CalcField("collateral", "Collateral non-varicose superficial veins", .multiChoice(options: ["Present"])),
            CalcField("cancer", "Active cancer or treated within 6 months", .multiChoice(options: ["Present"])),
            CalcField("alternative", "Alternative diagnosis more likely than DVT", .multiChoice(options: ["Present"])),
        ],
        compute: { inputs in
            let positives = ["paralysis", "bedridden", "tenderness", "entireLeg", "calf", "edema", "collateral", "cancer"]
            var score = positives.reduce(0) { $0 + (calcSelected(inputs, $1).isEmpty ? 0 : 1) }
            if !calcSelected(inputs, "alternative").isEmpty { score -= 2 }
            let interpretation: String
            if score >= 3 { interpretation = "High probability of DVT" }
            else if score >= 1 { interpretation = "Moderate probability" }
            else { interpretation = "Low probability" }
            return [WatchCalcRow("Wells DVT score", "\(score)"),
                    WatchCalcRow("Interpretation", interpretation)]
        }
    )

    public static let wellsPE = WatchCalculatorSpec(
        id: "PulmonaryEmbRisk",
        title: "Wells Score — Pulmonary Embolism",
        category: "Scores",
        formulaNote: "Wells criteria for pulmonary embolism — Merck dataset PulmonaryEmbRisk.htm",
        fields: [
            CalcField("dvtSigns", "Clinical signs/symptoms of DVT", .multiChoice(options: ["Present"])),
            CalcField("noAlternative", "No alternative diagnosis better explains illness", .multiChoice(options: ["Present"])),
            CalcField("tachycardia", "Tachycardia (HR > 100)", .multiChoice(options: ["Present"])),
            CalcField("immobilization", "Immobilization ≥3 days or surgery in previous 4 weeks", .multiChoice(options: ["Present"])),
            CalcField("history", "Prior history of DVT or PE", .multiChoice(options: ["Present"])),
            CalcField("hemoptysis", "Hemoptysis", .multiChoice(options: ["Present"])),
            CalcField("malignancy", "Malignancy", .multiChoice(options: ["Present"])),
        ],
        compute: { inputs in
            var score = 0.0
            if !calcSelected(inputs, "dvtSigns").isEmpty { score += 3 }
            if !calcSelected(inputs, "noAlternative").isEmpty { score += 3 }
            if !calcSelected(inputs, "tachycardia").isEmpty { score += 1.5 }
            if !calcSelected(inputs, "immobilization").isEmpty { score += 1.5 }
            if !calcSelected(inputs, "history").isEmpty { score += 1.5 }
            if !calcSelected(inputs, "hemoptysis").isEmpty { score += 1 }
            if !calcSelected(inputs, "malignancy").isEmpty { score += 1 }
            let interpretation: String
            if score > 6 { interpretation = "High probability" }
            else if score >= 2 { interpretation = "Moderate probability" }
            else { interpretation = "Low probability" }
            return [WatchCalcRow("Wells PE score", calcFixed(score, 1)),
                    WatchCalcRow("Interpretation", interpretation)]
        }
    )

    public static let qsofaScore = WatchCalculatorSpec(
        id: "QSOFA",
        title: "qSOFA Score",
        category: "Scores",
        formulaNote: "GCS <15, SBP ≤100, RR ≥22 — Merck dataset QSOFA.htm",
        fields: [
            CalcField("gcs", "Glasgow Coma Scale < 15", .multiChoice(options: ["Present"])),
            CalcField("sbp", "Systolic BP ≤ 100 mmHg", .multiChoice(options: ["Present"])),
            CalcField("rr", "Respiratory rate ≥ 22/min", .multiChoice(options: ["Present"])),
        ],
        compute: { inputs in
            let score = ["gcs", "sbp", "rr"].reduce(0) {
                $0 + (calcSelected(inputs, $1).isEmpty ? 0 : 1)
            }
            return [WatchCalcRow("qSOFA score", "\(score) / 3"),
                    WatchCalcRow("Interpretation",
                                 score >= 2 ? "≥2: higher risk of poor outcome — evaluate for sepsis"
                                            : "<2: lower risk")]
        }
    )

    // MARK: Cell counts & gradients

    public static let absoluteNeutrophilCount = WatchCalculatorSpec(
        id: "AbsNeutrophileCnt",
        title: "Absolute Neutrophil Count",
        category: "Hematology",
        formulaNote: "ANC = WBC × (Segs% + Bands%)/100 — Merck dataset AbsNeutrophileCnt.htm",
        fields: [
            CalcField("wbc", "WBC", .number(unit: "×10⁹/L"), placeholder: "7.0"),
            CalcField("segs", "Segmented neutrophils", .number(unit: "%"), placeholder: "60"),
            CalcField("bands", "Bands", .number(unit: "%"), placeholder: "2"),
        ],
        compute: { inputs in
            guard let wbc = calcPositive(inputs, "wbc"),
                  let segs = calcNumber(inputs, "segs"), segs >= 0,
                  let bands = calcNumber(inputs, "bands"), bands >= 0 else { return nil }
            return [WatchCalcRow("Absolute neutrophil count",
                                 "\(calcFixed(wbc * (segs + bands) / 100, 2)) ×10⁹/L")]
        }
    )

    public static let absoluteLymphocyteCount = WatchCalculatorSpec(
        id: "AbsLymphocyteCnt",
        title: "Absolute Lymphocyte Count",
        category: "Hematology",
        formulaNote: "ALC = WBC × Lymphs%/100 — Merck dataset AbsLymphocyteCnt.htm",
        fields: [
            CalcField("wbc", "WBC", .number(unit: "×10⁹/L"), placeholder: "7.0"),
            CalcField("lymphs", "Lymphocytes", .number(unit: "%"), placeholder: "30"),
        ],
        compute: { inputs in
            guard let wbc = calcPositive(inputs, "wbc"),
                  let lymphs = calcNumber(inputs, "lymphs"), lymphs >= 0 else { return nil }
            return [WatchCalcRow("Absolute lymphocyte count",
                                 "\(calcFixed(wbc * lymphs / 100, 2)) ×10⁹/L")]
        }
    )

    public static let absoluteEosinophilCount = WatchCalculatorSpec(
        id: "AbsEoCount",
        title: "Absolute Eosinophil Count",
        category: "Hematology",
        formulaNote: "AEC = WBC × Eosinophils%/100 — Merck dataset AbsEoCount.htm",
        fields: [
            CalcField("wbc", "WBC", .number(unit: "×10⁹/L"), placeholder: "7.0"),
            CalcField("eos", "Eosinophils", .number(unit: "%"), placeholder: "2"),
        ],
        compute: { inputs in
            guard let wbc = calcPositive(inputs, "wbc"),
                  let eos = calcNumber(inputs, "eos"), eos >= 0 else { return nil }
            return [WatchCalcRow("Absolute eosinophil count",
                                 "\(calcFixed(wbc * eos / 100, 2)) ×10⁹/L")]
        }
    )

    public static let absoluteReticulocyteCount = WatchCalculatorSpec(
        id: "AbsReticCnt",
        title: "Absolute Reticulocyte Count",
        category: "Hematology",
        formulaNote: "ARC (%) = Retic% × HCT / 45 — Merck dataset AbsReticCnt.htm",
        fields: [
            CalcField("retic", "Reticulocyte percentage", .number(unit: "%"), placeholder: "1.2"),
            CalcField("hct", "Hematocrit", .number(unit: "%"), placeholder: "40"),
        ],
        compute: { inputs in
            guard let retic = calcPositive(inputs, "retic"),
                  let hct = calcPositive(inputs, "hct") else { return nil }
            return [WatchCalcRow("Absolute reticulocyte count (%)",
                                 "\(calcFixed(retic * hct / 45, 2))%")]
        }
    )

    public static let saag = WatchCalculatorSpec(
        id: "AscitesAlbGradient",
        title: "Serum–Ascites Albumin Gradient (SAAG)",
        category: "Hepatic",
        formulaNote: "SAAG = serum albumin − ascites albumin — Merck dataset AscitesAlbGradient.htm",
        fields: [
            CalcField("serum", "Serum albumin", .number(unit: "g/dL"), placeholder: "3.5"),
            CalcField("ascites", "Ascites albumin", .number(unit: "g/dL"), placeholder: "1.2"),
        ],
        compute: { inputs in
            guard let serum = calcNumber(inputs, "serum"), let ascites = calcNumber(inputs, "ascites") else { return nil }
            let saag = serum - ascites
            var rows = [WatchCalcRow("SAAG", "\(calcFixed(saag, 2)) g/dL")]
            if saag >= 1.1 {
                rows.append(WatchCalcRow("Interpretation", "≥1.1 g/dL suggests portal hypertension"))
            }
            return rows
        }
    )

    public static let aaGradient = WatchCalculatorSpec(
        id: "AAGradient",
        title: "Alveolar–Arterial (A-a) Gradient",
        category: "Respiratory",
        formulaNote: "Expected = 2.5 + 0.21×Age; measured from PAO₂ (barometric/altitude + water vapor) — Merck dataset AAGradient.htm",
        fields: [
            CalcField("age", "Age", .number(unit: "years"), placeholder: "40"),
            CalcField("temp", "Patient temperature", .number(unit: "°C"), placeholder: "37"),
            CalcField("elevation", "Elevation", .number(unit: "m"), placeholder: "0"),
            CalcField("fio2", "FiO₂", .number(unit: "%"), placeholder: "21"),
            CalcField("paco2", "PaCO₂", .number(unit: "mmHg"), placeholder: "40"),
            CalcField("rq", "Respiratory quotient", .number(unit: ""), placeholder: "0.8"),
            CalcField("pao2", "PaO₂", .number(unit: "mmHg"), placeholder: "95"),
        ],
        compute: { inputs in
            guard let age = calcPositive(inputs, "age"),
                  let temp = calcNumber(inputs, "temp"),
                  let elevation = calcNumber(inputs, "elevation"), elevation >= 0,
                  let fio2 = calcNumber(inputs, "fio2"), fio2 > 0, fio2 <= 100,
                  let paco2 = calcPositive(inputs, "paco2"),
                  let rq = calcPositive(inputs, "rq"),
                  let pao2 = calcNumber(inputs, "pao2") else { return nil }
            let f = fio2 / 100
            let pAtm = 760 * exp(elevation / -7000)
            let pH2O = 47 * exp((temp - 37) / 18.4)
            let measured = f * (pAtm - pH2O) - paco2 / rq
                + paco2 * f * (1 - rq) / rq - pao2
            return [
                WatchCalcRow("Expected A-a gradient", "\(calcFixed(2.5 + 0.21 * age, 1)) mmHg"),
                WatchCalcRow("Measured A-a gradient", "\(calcFixed(measured, 1)) mmHg"),
            ]
        }
    )

    // MARK: Fluids, renal & anthropometrics

    public static let anionGapDelta = WatchCalculatorSpec(
        id: "AnionGapDeltaGradient",
        title: "Anion Gap Delta-Delta Gradient",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Delta gap = AG − baseline gap; delta HCO₃ = 25 − HCO₃ — Merck dataset AnionGapDeltaGradient.htm",
        fields: [
            CalcField("na", "Sodium", .number(unit: "mmol/L"), placeholder: "140"),
            CalcField("cl", "Chloride", .number(unit: "mmol/L"), placeholder: "102"),
            CalcField("hco3", "Bicarbonate", .number(unit: "mmol/L"), placeholder: "18"),
            CalcField("baseline", "Baseline (normal) anion gap", .number(unit: "mmol/L"), placeholder: "12"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"), let cl = calcNumber(inputs, "cl"),
                  let hco3 = calcNumber(inputs, "hco3"), let baseline = calcNumber(inputs, "baseline") else { return nil }
            let ag = na - (cl + hco3)
            let deltaGap = ag - baseline
            let deltaHco3 = 25 - hco3
            return [
                WatchCalcRow("Anion gap", "\(calcFixed(ag, 1)) mmol/L"),
                WatchCalcRow("Delta gap", "\(calcFixed(deltaGap, 1))"),
                WatchCalcRow("Delta HCO₃", "\(calcFixed(deltaHco3, 1))"),
                WatchCalcRow("Delta-delta gradient", "\(calcFixed(deltaGap - deltaHco3, 1))"),
            ]
        }
    )

    public static let waterDeficit = WatchCalculatorSpec(
        id: "WaterDeficit",
        title: "Water Deficit (Hypernatremia)",
        category: "Fluids",
        formulaNote: "Deficit = age/sex factor × weight × (serum Na − desired Na) / desired Na — Merck dataset WaterDeficit.htm",
        fields: [
            CalcField("ageSex", "Age / sex group", .choice(options: ["Child", "Adult Male", "Elderly Male", "Adult Female", "Elderly Female"])),
            CalcField("weight", "Normal weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("naNow", "Serum sodium", .number(unit: "mmol/L"), placeholder: "160"),
            CalcField("naWant", "Desired sodium", .number(unit: "mmol/L"), placeholder: "140"),
        ],
        compute: { inputs in
            guard let weight = calcPositive(inputs, "weight"),
                  let naNow = calcPositive(inputs, "naNow"),
                  let naWant = calcPositive(inputs, "naWant") else { return nil }
            let factor: Double
            switch inputs["ageSex"] ?? "Adult Male" {
            case "Child", "Adult Male": factor = 0.6
            case "Elderly Male", "Adult Female": factor = 0.5
            case "Elderly Female": factor = 0.45
            default: factor = 0.6
            }
            let deficit = factor * weight * (naNow - naWant) / naWant
            return [WatchCalcRow("Free water deficit", "\(calcFixed(deficit, 1)) L")]
        }
    )

    public static let idealBodyWeight = WatchCalculatorSpec(
        id: "IdealBodyWgt",
        title: "Ideal Body Weight",
        category: "Other",
        formulaNote: "IBW = height(m)² × 21.5 (female) / 23 (male) — Merck dataset IdealBodyWgt.htm",
        fields: [
            CalcField("sex", "Sex", .choice(options: ["Male", "Female"])),
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "170"),
        ],
        compute: { inputs in
            guard let heightCm = calcPositive(inputs, "height") else { return nil }
            let factor = inputs["sex"] == "Female" ? 21.5 : 23.0
            let ibw = pow(heightCm / 100, 2) * factor
            return [WatchCalcRow("Ideal body weight", "\(calcFixed(ibw, 1)) kg")]
        }
    )

    public static let bodyMassIndex = WatchCalculatorSpec(
        id: "BodyMassIndex",
        title: "Body Mass Index",
        category: "Other",
        formulaNote: "BMI = weight (kg) / height (m)² — Quetelet's index, Merck dataset BodyMassIndex.htm",
        fields: [
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "170"),
        ],
        compute: { inputs in
            guard let weight = calcPositive(inputs, "weight"),
                  let heightCm = calcPositive(inputs, "height") else { return nil }
            let bmi = weight / pow(heightCm / 100, 2)
            let category: String
            if bmi < 18.5 { category = "Underweight" }
            else if bmi < 25 { category = "Normal" }
            else if bmi < 30 { category = "Overweight" }
            else { category = "Obese" }
            return [WatchCalcRow("BMI", "\(calcFixed(bmi, 1)) kg/m²"),
                    WatchCalcRow("Category", category)]
        }
    )

    public static let meanArterialPressure = WatchCalculatorSpec(
        id: "MeanArterialPressure",
        title: "Mean Arterial Pressure",
        category: "Cardiac",
        formulaNote: "MAP = diastolic + (systolic − diastolic)/3 (standard formula)",
        fields: [
            CalcField("sbp", "Systolic BP", .number(unit: "mmHg"), placeholder: "120"),
            CalcField("dbp", "Diastolic BP", .number(unit: "mmHg"), placeholder: "80"),
        ],
        compute: { inputs in
            guard let sbp = calcPositive(inputs, "sbp"), let dbp = calcPositive(inputs, "dbp"),
                  sbp > dbp else { return nil }
            return [WatchCalcRow("Mean arterial pressure", "\(calcFixed(dbp + (sbp - dbp) / 3, 1)) mmHg")]
        }
    )

    public static let shockIndex = WatchCalculatorSpec(
        id: "ShockIndex",
        title: "Shock Index",
        category: "Cardiac",
        formulaNote: "Shock index = heart rate / systolic BP (standard formula); >0.9 suggests compensated shock",
        fields: [
            CalcField("hr", "Heart rate", .number(unit: "/min"), placeholder: "80"),
            CalcField("sbp", "Systolic BP", .number(unit: "mmHg"), placeholder: "120"),
        ],
        compute: { inputs in
            guard let hr = calcPositive(inputs, "hr"), let sbp = calcPositive(inputs, "sbp") else { return nil }
            let index = hr / sbp
            var rows = [WatchCalcRow("Shock index", calcFixed(index, 2))]
            if index > 0.9 {
                rows.append(WatchCalcRow("Interpretation", ">0.9 — possible compensated shock"))
            }
            return rows
        }
    )
}
