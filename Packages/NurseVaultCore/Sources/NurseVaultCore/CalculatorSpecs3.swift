import Foundation

// MARK: - Native calculators, batch 3
//
// Ported from the bundled Merck dataset HTML calculators (see each spec's
// `formulaNote` for the source file). Single-formula calculators: unit
// conversions go through the base unit (degC / kg / L), percent outputs
// use `%` (the source default display), and division guards reject
// zero/negative denominators. All formulas transcribed from the source
// `*_fx` functions; covered by CalculatorSpecs3Tests.

extension WatchCalculatorCatalog {

    // MARK: Electrolytes & acid-base

    public static let wintersFormula = WatchCalculatorSpec(
        id: "WinterFormula",
        title: "Winter's Formula for Expected PCO2",
        category: "Electrolytes & Acid-Base",
        formulaNote: "PCO2 = HCO3 * 1.5 + 8 — Merck dataset WinterFormula.htm",
        fields: [
            CalcField("hco3", "HCO3", .number(unit: "mEq/L"), placeholder: "24"),
        ],
        compute: { inputs in
            guard let hco3 = calcNumber(inputs, "hco3"), hco3 > 0 else { return nil }
            return [WatchCalcRow("Expected PCO2", "\(calcFixed(hco3 * 1.5 + 8)) mmHg")]
        }
    )

    // MARK: Hematology

    public static let transferrinSaturation = WatchCalculatorSpec(
        id: "Transferrin",
        title: "Transferrin Saturation",
        category: "Hematology",
        formulaNote: "TS = (Fe / TIBC) * 100 — Merck dataset Transferrin.htm",
        fields: [
            CalcField("fe", "Serum iron (Fe)", .number(unit: "mcg/dL"), placeholder: "100"),
            CalcField("tibc", "TIBC", .number(unit: "mcg/dL"), placeholder: "300"),
        ],
        compute: { inputs in
            guard let fe = calcNumber(inputs, "fe"), fe >= 0,
                  let tibc = calcPositive(inputs, "tibc") else { return nil }
            return [WatchCalcRow("Transferrin Saturation", "\(calcFixed(fe / tibc * 100)) %")]
        }
    )

    public static let reticProductionIndex = WatchCalculatorSpec(
        id: "ReticProdIndex",
        title: "Reticulocyte Production Index",
        category: "Hematology",
        formulaNote: "RPI = (Hct / 45) * Retic / Maturation (1 / 1.5 / 2 / 2.5 for Hct ≥40 / 30–40 / 20–30 / <20) — Merck dataset ReticProdIndex.htm",
        fields: [
            CalcField("hct", "Hematocrit (Hct)", .number(unit: "%"), placeholder: "30"),
            CalcField("retic", "Reticulocytes", .number(unit: "%"), placeholder: "2"),
        ],
        compute: { inputs in
            guard let hct = calcPositive(inputs, "hct"),
                  let retic = calcNumber(inputs, "retic"), retic >= 0 else { return nil }
            let maturation: Double
            switch hct {
            case 40...: maturation = 1
            case 30..<40: maturation = 1.5
            case 20..<30: maturation = 2
            default: maturation = 2.5
            }
            return [WatchCalcRow("Reticulocyte Production Index", "\(calcFixed(hct / 45 * retic / maturation))")]
        }
    )

    // MARK: Renal

    public static let ureaReductionPercent = WatchCalculatorSpec(
        id: "UreaReducPercent",
        title: "Urea Reduction Percentage in Hemodialysis (PRU)",
        category: "Renal",
        formulaNote: "PRU = 100 * (UreaPreHD - UreaPostHD) / UreaPreHD — Merck dataset UreaReducPercent.htm",
        fields: [
            CalcField("pre", "Urea Pre HD", .number(unit: "mg/dL"), placeholder: "80"),
            CalcField("post", "Urea Post HD", .number(unit: "mg/dL"), placeholder: "20"),
        ],
        compute: { inputs in
            guard let pre = calcPositive(inputs, "pre"),
                  let post = calcNumber(inputs, "post"), post >= 0 else { return nil }
            return [WatchCalcRow("Urea Reduction Percentage", "\(calcFixed(100 * (pre - post) / pre)) %")]
        }
    )

    // MARK: Lipids

    public static let vldl = WatchCalculatorSpec(
        id: "VeryLowDensityLipoprotein",
        title: "Very Low Density Lipoprotein (VLDL)",
        category: "Lipids",
        formulaNote: "VLDL = Triglycerides / 5 — Merck dataset VeryLowDensityLipoprotein.htm",
        fields: [
            CalcField("tg", "Triglycerides", .number(unit: "mg/dL"), placeholder: "150"),
        ],
        compute: { inputs in
            guard let tg = calcNumber(inputs, "tg"), tg >= 0 else { return nil }
            return [WatchCalcRow("VLDL", "\(calcFixed(tg / 5)) mg/dL")]
        }
    )

    // MARK: Body metrics

    public static let leanBodyWeightMale = WatchCalculatorSpec(
        id: "LeanBodyWgtM",
        title: "Lean Body Weight (Male)",
        category: "Body Metrics",
        formulaNote: "LBW[kg] = (0.73 * Height[cm]) - 59.42 — Merck dataset LeanBodyWgtM.htm",
        fields: [
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "175"),
        ],
        compute: { inputs in
            guard let height = calcPositive(inputs, "height") else { return nil }
            return [WatchCalcRow("Lean Body Weight", "\(calcFixed(0.73 * height - 59.42)) kg")]
        }
    )

    public static let leanBodyWeightFemale = WatchCalculatorSpec(
        id: "LeanBodyWgtF",
        title: "Lean Body Weight (Female)",
        category: "Body Metrics",
        formulaNote: "LBW[kg] = (0.65 * Height[cm]) - 50.74 — Merck dataset LeanBodyWgtF.htm",
        fields: [
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "165"),
        ],
        compute: { inputs in
            guard let height = calcPositive(inputs, "height") else { return nil }
            return [WatchCalcRow("Lean Body Weight", "\(calcFixed(0.65 * height - 50.74)) kg")]
        }
    )

    // MARK: Statistics

    public static let probabilityFromOdds = WatchCalculatorSpec(
        id: "ProbOdds",
        title: "Probability from Odds",
        category: "Statistics",
        formulaNote: "Probability = Odds / (1 + Odds) — Merck dataset ProbOdds.htm",
        fields: [
            CalcField("odds", "Odds", .number(unit: "ratio"), placeholder: "0.25"),
        ],
        compute: { inputs in
            guard let odds = calcNumber(inputs, "odds"), odds >= 0 else { return nil }
            return [WatchCalcRow("Probability", "\(calcFixed(odds / (1 + odds) * 100)) %")]
        }
    )

    public static let positivePredictiveValueData = WatchCalculatorSpec(
        id: "PosPredValueData",
        title: "Positive Predictive Value from Raw Data",
        category: "Statistics",
        formulaNote: "PosPredValue = 100 * TruePos / (TruePos + FalsePos) — Merck dataset PosPredValueData.htm",
        fields: [
            CalcField("tp", "True Pos", .number(unit: "#"), placeholder: "40"),
            CalcField("fp", "False Pos", .number(unit: "#"), placeholder: "10"),
        ],
        compute: { inputs in
            guard let tp = calcNumber(inputs, "tp"), tp >= 0,
                  let fp = calcNumber(inputs, "fp"), fp >= 0,
                  tp + fp > 0 else { return nil }
            return [WatchCalcRow("Positive Predictive Value", "\(calcFixed(100 * tp / (tp + fp))) %")]
        }
    )

    public static let negativePredictiveValueData = WatchCalculatorSpec(
        id: "NegPredValueData",
        title: "Negative Predictive Value from Raw Data",
        category: "Statistics",
        formulaNote: "NegPredValue = 100 * TrueNeg / (TrueNeg + FalseNeg) — Merck dataset NegPredValueData.htm",
        fields: [
            CalcField("tn", "True Neg", .number(unit: "#"), placeholder: "90"),
            CalcField("fn", "False Neg", .number(unit: "#"), placeholder: "10"),
        ],
        compute: { inputs in
            guard let tn = calcNumber(inputs, "tn"), tn >= 0,
                  let fn = calcNumber(inputs, "fn"), fn >= 0,
                  tn + fn > 0 else { return nil }
            return [WatchCalcRow("Negative Predictive Value", "\(calcFixed(100 * tn / (tn + fn))) %")]
        }
    )

    // MARK: Unit conversions

    public static let temperatureConversion = WatchCalculatorSpec(
        id: "Temperature",
        title: "Temperature Unit Conversions",
        category: "Conversions",
        formulaNote: "degF = degC * 9/5 + 32 (via degC base) — Merck dataset Temperature.htm",
        fields: [
            CalcField("value", "Value", .number(unit: nil), placeholder: "37"),
            CalcField("from", "From", .choice(options: ["degC", "degF"])),
            CalcField("to", "To", .choice(options: ["degC", "degF"])),
        ],
        compute: { inputs in
            guard let value = calcNumber(inputs, "value") else { return nil }
            let celsius = inputs["from"] == "degF" ? (value - 32) * 5 / 9 : value
            let result = inputs["to"] == "degF" ? celsius * 9 / 5 + 32 : celsius
            return [WatchCalcRow("Converted", "\(calcFixed(result)) \(inputs["to"] ?? "degC")")]
        }
    )

    public static let weightConversion = WatchCalculatorSpec(
        id: "Weight",
        title: "Weight Unit Conversions",
        category: "Conversions",
        formulaNote: "Via kg base (g 1e-3, mg 1e-6, mcg 1e-9, ng 1e-12) — Merck dataset Weight.htm",
        fields: [
            CalcField("value", "Value", .number(unit: nil), placeholder: "70"),
            CalcField("from", "From", .choice(options: ["kilogram", "gram", "milligram", "microgram", "nanogram"])),
            CalcField("to", "To", .choice(options: ["kilogram", "gram", "milligram", "microgram", "nanogram"])),
        ],
        compute: { inputs in
            let factors: [String: Double] = [
                "kilogram": 1, "gram": 1e-3, "milligram": 1e-6,
                "microgram": 1e-9, "nanogram": 1e-12,
            ]
            guard let value = calcNumber(inputs, "value"),
                  let from = factors[inputs["from"] ?? ""],
                  let to = factors[inputs["to"] ?? ""] else { return nil }
            return [WatchCalcRow("Converted", "\(calcFixed(value * from / to, 2)) \(inputs["to"] ?? "kilogram")")]
        }
    )

    public static let volumeConversion = WatchCalculatorSpec(
        id: "Volume",
        title: "Volume Unit Conversions",
        category: "Conversions",
        formulaNote: "Via litre base (US fl oz 2.957352956e-2, US gallon 3.785411784, mL 1e-3, microlitre 1e-6) — Merck dataset Volume.htm",
        fields: [
            CalcField("value", "Value", .number(unit: nil), placeholder: "500"),
            CalcField("from", "From", .choice(options: ["litre", "millilitre", "microlitre", "fluid ounce (US)", "gallon (US, liquid)"])),
            CalcField("to", "To", .choice(options: ["litre", "millilitre", "microlitre", "fluid ounce (US)", "gallon (US, liquid)"])),
        ],
        compute: { inputs in
            let factors: [String: Double] = [
                "litre": 1, "millilitre": 1e-3, "microlitre": 1e-6,
                "fluid ounce (US)": 2.957352956e-2, "gallon (US, liquid)": 3.785411784,
            ]
            guard let value = calcNumber(inputs, "value"),
                  let from = factors[inputs["from"] ?? ""],
                  let to = factors[inputs["to"] ?? ""] else { return nil }
            return [WatchCalcRow("Converted", "\(calcFixed(value * from / to, 2)) \(inputs["to"] ?? "litre")")]
        }
    )
}
