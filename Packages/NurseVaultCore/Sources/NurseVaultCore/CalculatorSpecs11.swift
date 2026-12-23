import Foundation

// MARK: - Native calculators, batch 11 (HAND-PORTED)
//
// TreeCalc decision tools — see
// scripts/native_calc/handport_treecalc.py.

extension WatchCalculatorCatalog {

    public static let anthraxScreening = WatchCalculatorSpec(
        id: "AnthraxScreening",
        title: "Anthrax Screening for Exposed Patients TreeCalc<sup>®</sup>",
        category: "Decision Support",
        formulaNote: "Decision tree ported from the Merck dataset TreeCalc — Merck dataset AnthraxScreening.htm",
        fields: [
            CalcField("b1", "Are there any non-headache neurologic symptoms?", .choice(options: ["Yes", "No"])),
            CalcField("b3", "Is there fever, chills or cough present?", .choice(options: ["Yes", "No"])),
            CalcField("b4", "Is there any of these: dyspnea, nausea, vomiting, abnormal lung exam", .choice(options: ["Yes", "No"])),
            CalcField("b5", "Is there any rhinorrhea or sore throat?", .choice(options: ["Yes", "No"])),
        ],
        compute: { inputs in
            let choices: [Int: [(String, Int)]] = [1: [("Yes", 2),("No", 3)], 3: [("Yes", 4),("No", 6)], 4: [("Yes", 2),("No", 5)], 5: [("Yes", 6),("No", 2)]]
            var current = 1
            var visited: Set<Int> = []
            while let options = choices[current] {
                guard visited.insert(current).inserted else { return nil }
                guard let answer = inputs["b\(current)"], let next = options.first(where: { $0.0 == answer })?.1 else { return nil }
                current = next
            }
            let terminals: [String: String] = [
                "2": "Consider health care facility referral for definitive testing and treatment",
                "6": "Consider discharge home with prophylactic antibiotics / follow up instructions",
            ]
            guard let terminal = terminals["\(current)"] else { return nil }
            return [WatchCalcRow("Interpretation", terminal)]
        }
    )

    public static let arterialBloodGas = WatchCalculatorSpec(
        id: "ArterialBloodGas",
        title: "Arterial Blood Gas Interpretation TreeCalc<sup>®</sup>",
        category: "Decision Support",
        formulaNote: "Decision tree ported from the Merck dataset TreeCalc — Merck dataset ArterialBloodGas.htm",
        fields: [
            CalcField("b1", "Click pCO2 (mmHg) in arterial blood", .choice(options: ["<35", "35-45", ">45"])),
            CalcField("b2", "Indicate the pH from the ABG", .choice(options: ["<7.4", ">7.4"])),
            CalcField("b3", "Indicate the pH from the ABG", .choice(options: ["<7.4", "Normal", ">7.4"])),
            CalcField("b4", "Indicate the pH from the ABG", .choice(options: ["<7.4", ">7.4"])),
        ],
        compute: { inputs in
            let choices: [Int: [(String, Int)]] = [1: [("<35", 2),("35-45", 3),(">45", 4)], 2: [("<7.4", 5),(">7.4", 6)], 3: [("<7.4", 7),("Normal", 8),(">7.4", 9)], 4: [("<7.4", 10),(">7.4", 11)]]
            var current = 1
            var visited: Set<Int> = []
            while let options = choices[current] {
                guard visited.insert(current).inserted else { return nil }
                guard let answer = inputs["b\(current)"], let next = options.first(where: { $0.0 == answer })?.1 else { return nil }
                current = next
            }
            let terminals: [String: String] = [
                "5": "Metabolic acidosis with reduced respiratory acid helping to compensate the low pH",
                "6": "Respiratory alkalosis with reduced respiratory acid causing the high pH",
                "7": "Metabolic acidosis not compensated by respiratory change",
                "8": "Normal acid base balance",
                "9": "Metabolic alkalosis not compensated by respiratory change",
                "10": "Respiratory acidosis",
                "11": "Metabolic alkalosis compensated by respiratory acid retention",
            ]
            guard let terminal = terminals["\(current)"] else { return nil }
            return [WatchCalcRow("Interpretation", terminal)]
        }
    )

    public static let barrettProgRisk = WatchCalculatorSpec(
        id: "BarrettProgRisk",
        title: "Barrett Esophagus Progression Risk TreeCalc<sup>®</sup>",
        category: "Decision Support",
        formulaNote: "Decision tree ported from the Merck dataset TreeCalc — Merck dataset BarrettProgRisk.htm",
        fields: [
            CalcField("b1", "Length of Barrett lesion", .choice(options: ["<6 cm", "≥6 cm"])),
            CalcField("b2", "Dysplasia on biopsy", .choice(options: ["None", "Low grade", "High grade unifocal"])),
            CalcField("b6", "Dysplasia on biopsy", .choice(options: ["None", "Low grade", "High grade unifocal"])),
        ],
        compute: { inputs in
            let choices: [Int: [(String, Int)]] = [1: [("<6 cm", 2),("≥6 cm", 6)], 2: [("None", 3),("Low grade", 4),("High grade unifocal", 5)], 6: [("None", 7),("Low grade", 8),("High grade unifocal", 9)]]
            var current = 1
            var visited: Set<Int> = []
            while let options = choices[current] {
                guard visited.insert(current).inserted else { return nil }
                guard let answer = inputs["b\(current)"], let next = options.first(where: { $0.0 == answer })?.1 else { return nil }
                current = next
            }
            let terminals: [String: String] = [
                "3": "2.4% Risk of progression",
                "4": "5.3% Risk of progression",
                "5": "66.7% Risk of progression",
                "7": "6.8% Risk of progression",
                "8": "35% Risk of progression",
                "9": "77.8% Risk of progression",
            ]
            guard let terminal = terminals["\(current)"] else { return nil }
            return [WatchCalcRow("Interpretation", terminal)]
        }
    )

    public static let smallPox = WatchCalculatorSpec(
        id: "SmallPox",
        title: "Smallpox Risk Assessment  (CDC version 1.0, 2002) TreeCalc<sup>®</sup>",
        category: "Decision Support",
        formulaNote: "Decision tree ported from the Merck dataset TreeCalc — Merck dataset SmallPox.htm",
        fields: [
            CalcField("b1", "Febrile prodrome occuring, occuring 1-4 days before rash onset; fever ≥101 degrees F and at least one of the following: prostration, headache, backache, chills, vomiting or severe abdominal pain", .choice(options: ["Yes", "No"])),
            CalcField("b3", "Classic Smallpox lesions AND lesions in the same state of development", .choice(options: ["Yes", "No"])),
            CalcField("b5", "Classic Smallpox lesions OR lesions in the same state of development", .choice(options: ["Yes", "No"])),
            CalcField("b7", "Number of these minor criteria present: 1) Centrifugal distribution: greatest concentration of lesions on face and distal extremities. 2) First lesions on the oral mucosa/palate, face or forearms 3) Patient toxic or moribund. 4)Slow evolution: lesions evolve from macules to papules to pustules over days (each stage lasts 1-2 days.) 5) Lesions on palms and soles.", .choice(options: ["4 or more Minor Criteria", "Less than 4 Minor Criteria"])),
        ],
        compute: { inputs in
            let choices: [Int: [(String, Int)]] = [1: [("Yes", 3),("No", 2)], 3: [("Yes", 4),("No", 5)], 5: [("Yes", 6),("No", 7)], 7: [("4 or more Minor Criteria", 6),("Less than 4 Minor Criteria", 2)]]
            var current = 1
            var visited: Set<Int> = []
            while let options = choices[current] {
                guard visited.insert(current).inserted else { return nil }
                guard let answer = inputs["b\(current)"], let next = options.first(where: { $0.0 == answer })?.1 else { return nil }
                current = next
            }
            let terminals: [String: String] = [
                "2": "Low risk of Smallpox: Manage as clinically indicated",
                "4": "* * * HIGH RISK OF SMALLPOX: REPORT IMMEDIATELY * * *",
                "6": "* * * MODERATE RISK OF SMALLPOX: URGENT EVALUATION * * *",
            ]
            guard let terminal = terminals["\(current)"] else { return nil }
            return [WatchCalcRow("Interpretation", terminal)]
        }
    )
}
