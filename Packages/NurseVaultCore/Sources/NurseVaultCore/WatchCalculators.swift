import Foundation

// MARK: - Clinical calculator specs (watch)
//
// Native re-implementations of a curated set of the bundled Merck Manual
// Professional Edition calculators (`ClinicalCalculators/Data/*.htm`), for
// surfaces that cannot render the HTML pages — chiefly watchOS, which has no
// WKWebView. Every formula below was transcribed and verified against its
// source file (noted per spec); `id` is the source filename so provenance is
// permanent. Adding a calculator = adding one spec entry here plus nothing
// else; both the watch list and any future native iOS list render from this
// catalog.
//
// SAFETY: these are reference calculations for clinicians, not autonomous
// medical advice. The UI appends a verify-per-protocol disclaimer on every
// result screen.

/// One computed output line shown under the inputs.
public struct WatchCalcRow: Identifiable, Hashable, Sendable {
    public let id = UUID()
    public let label: String
    /// Pre-formatted value (or "—" / a warning when inputs are incomplete).
    public let value: String

    public init(_ label: String, _ value: String) {
        self.label = label
        self.value = value
    }
}

/// The kind of input a calculator field takes.
public enum CalcFieldKind: Hashable, Sendable {
    /// Decimal number entry; `unit` is shown as a suffix (e.g. "kg").
    case number(unit: String?)
    /// Fixed set of labeled options; specs map option strings to values in
    /// their compute closure. The first option is the default selection.
    case choice(options: [String])
    /// Any number of labeled options may be selected (risk-score
    /// checklists). The value is stored comma-joined in option order;
    /// read it back with `calcSelected`. Nothing is pre-selected.
    case multiChoice(options: [String])
}

/// One input row of a calculator form.
public struct CalcField: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let kind: CalcFieldKind
    /// Placeholder for number fields; unused for choices (first option wins).
    public let placeholder: String?

    public init(_ id: String, _ label: String, _ kind: CalcFieldKind, placeholder: String? = nil) {
        self.id = id
        self.label = label
        self.kind = kind
        self.placeholder = placeholder
    }
}

/// A single clinical calculator: form fields + a pure compute closure.
public struct WatchCalculatorSpec: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let category: String
    /// The formula as printed in the source dataset, for transparency.
    public let formulaNote: String
    public let fields: [CalcField]
    /// Returns `nil` when inputs are missing/invalid (UI shows a prompt);
    /// otherwise the result rows, possibly including safety warnings. Closures
    /// must be pure (no captured mutable state) so specs stay Sendable.
    public let compute: @Sendable ([String: String]) -> [WatchCalcRow]?

    public init(
        id: String,
        title: String,
        category: String,
        formulaNote: String,
        fields: [CalcField],
        compute: @escaping @Sendable ([String: String]) -> [WatchCalcRow]?
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.formulaNote = formulaNote
        self.fields = fields
        self.compute = compute
    }

    // Identity is the spec id — closures can't participate in equality, and
    // two specs never share an id.
    public static func == (lhs: WatchCalculatorSpec, rhs: WatchCalculatorSpec) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

// MARK: - Shared helpers for spec closures

/// Parses a field value; tolerates surrounding whitespace, rejects junk.
func calcNumber(_ inputs: [String: String], _ key: String) -> Double? {
    guard let raw = inputs[key]?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { return nil }
    // Reject "inf"/"nan" spellings: Double() parses them, and they would
    // propagate into results like "inf mL/hr" or "nan m²".
    guard let value = Double(raw.replacingOccurrences(of: " ", with: "")),
          value.isFinite else { return nil }
    return value
}

/// Like `calcNumber`, but requires a strictly positive value (weights,
/// heights, areas). Negative inputs would otherwise produce nonsense
/// results (e.g. `pow(-1, 0.725)` is NaN, not a BSA).
func calcPositive(_ inputs: [String: String], _ key: String) -> Double? {
    guard let value = calcNumber(inputs, key), value > 0 else { return nil }
    return value
}

/// Selected options for a `.multiChoice` field (comma-joined value).
func calcSelected(_ inputs: [String: String], _ key: String) -> Set<String> {
    guard let raw = inputs[key], !raw.isEmpty else { return [] }
    return Set(raw.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
        .filter { !$0.isEmpty })
}

/// Fixed-decimal formatting used across all specs.
func calcFixed(_ value: Double, _ decimals: Int = 1) -> String {
    String(format: "%.\(decimals)f", value)
}

// MARK: - Catalog

public enum WatchCalculatorCatalog {

    /// All native watch calculators, grouped-ready (UI sorts by category).
    public static let all: [WatchCalculatorSpec] = [
        anionGap,
        anionGapAlbuminCorrected,
        osmolality,
        sodiumKatz,
        hyponatremiaCorrectionRate,
        sodiumDeficit,
        tbwWeightOnly,
        tbwWatson,
        parkland,
        cockcroftGaultSI,
        creatinineClearanceMeasured,
        fractionalExcretionSodium,
        meldScore,
        calciumCorrected,
        bsaDuBois,
        // Batch 2 (CalculatorSpecs2.swift): scores, cell counts, gradients.
        chads2Vasc,
        apgarScore,
        glasgowComaScale,
        bisapScore,
        percScore,
        centorScore,
        wellsDVT,
        wellsPE,
        qsofaScore,
        absoluteNeutrophilCount,
        absoluteLymphocyteCount,
        absoluteEosinophilCount,
        absoluteReticulocyteCount,
        saag,
        aaGradient,
        anionGapDelta,
        waterDeficit,
        idealBodyWeight,
        bodyMassIndex,
        meanArterialPressure,
        shockIndex,
        // Batch 3 (CalculatorSpecs3.swift): single-formula calculations
        // and unit conversions.
        wintersFormula,
        transferrinSaturation,
        reticProductionIndex,
        ureaReductionPercent,
        vldl,
        leanBodyWeightMale,
        leanBodyWeightFemale,
        probabilityFromOdds,
        positivePredictiveValueData,
        negativePredictiveValueData,
        temperatureConversion,
        weightConversion,
        volumeConversion,
    ]

    /// Folded-contains filter over titles, used by Siri/Shortcuts typeahead
    /// (and any future picker). An empty/whitespace query returns the full
    /// catalog. Lives in Core so the app target's entity query stays a thin
    /// shell and the matching stays unit-tested.
    public static func search(matching string: String) -> [WatchCalculatorSpec] {
        let folded = VaultSearch.normalize(string.trimmingCharacters(in: .whitespacesAndNewlines))
        guard !folded.isEmpty else { return all }
        return all.filter { VaultSearch.normalize($0.title).contains(folded) }
    }

    /// Resolves spec ids in the order the caller requested (Siri resolves
    /// saved selections in the order given, not catalog order), skipping
    /// unknown ids and dropping duplicates after their first occurrence.
    /// The iOS and watch `CalculatorEntityQuery`s both delegate here so
    /// the ordering contract lives in tested Core code, not two shells.
    public static func byIDs(_ identifiers: [String]) -> [WatchCalculatorSpec] {
        var byID: [String: WatchCalculatorSpec] = [:]
        for spec in all where byID[spec.id] == nil { byID[spec.id] = spec }
        var seen = Set<String>()
        return identifiers.compactMap { id in
            guard seen.insert(id).inserted else { return nil }
            return byID[id]
        }
    }

    // MARK: Electrolytes & acid-base

    public static let anionGap = WatchCalculatorSpec(
        id: "AnionGap",
        title: "Anion Gap",
        category: "Electrolytes & Acid-Base",
        formulaNote: "AG = Na − (Cl + HCO₃) — Merck dataset AnionGap.htm",
        fields: [
            CalcField("na", "Sodium", .number(unit: "mmol/L"), placeholder: "140"),
            CalcField("cl", "Chloride", .number(unit: "mmol/L"), placeholder: "102"),
            CalcField("hco3", "Bicarbonate", .number(unit: "mmol/L"), placeholder: "24"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"),
                  let cl = calcNumber(inputs, "cl"),
                  let hco3 = calcNumber(inputs, "hco3") else { return nil }
            let ag = na - (cl + hco3)
            var rows = [WatchCalcRow("Anion Gap", "\(calcFixed(ag)) mmol/L")]
            if ag > 16 || ag < 8 {
                rows.append(WatchCalcRow("Note", "Outside the typical 8–16 mmol/L range"))
            }
            return rows
        }
    )

    public static let anionGapAlbuminCorrected = WatchCalculatorSpec(
        id: "AnionGapHypoAlb",
        title: "Anion Gap (Albumin-Corrected)",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Adj. AG = AG + 2.5 × (normal Alb − observed Alb) — Merck dataset AnionGapHypoAlb.htm",
        fields: [
            CalcField("na", "Sodium", .number(unit: "mmol/L"), placeholder: "140"),
            CalcField("cl", "Chloride", .number(unit: "mmol/L"), placeholder: "102"),
            CalcField("hco3", "Bicarbonate", .number(unit: "mmol/L"), placeholder: "24"),
            CalcField("albObs", "Albumin (observed)", .number(unit: "g/dL"), placeholder: "2.5"),
            CalcField("albNorm", "Albumin (normal)", .number(unit: "g/dL"), placeholder: "4.0"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"),
                  let cl = calcNumber(inputs, "cl"),
                  let hco3 = calcNumber(inputs, "hco3"),
                  let albObs = calcNumber(inputs, "albObs"),
                  let albNorm = calcNumber(inputs, "albNorm") else { return nil }
            let ag = na - cl - hco3
            let adjusted = ag + 2.5 * (albNorm - albObs)
            return [
                WatchCalcRow("Observed AG", "\(calcFixed(ag)) mmol/L"),
                WatchCalcRow("Corrected AG", "\(calcFixed(adjusted)) mmol/L"),
            ]
        }
    )

    public static let osmolality = WatchCalculatorSpec(
        id: "Osmolality",
        title: "Calculated Serum Osmolality",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Osm = 2×Na + Glu/18 + BUN/2.8 (mg/dL units) — Merck dataset Osmolality.htm",
        fields: [
            CalcField("na", "Sodium", .number(unit: "mmol/L"), placeholder: "140"),
            CalcField("glu", "Glucose", .number(unit: "mg/dL"), placeholder: "90"),
            CalcField("bun", "BUN", .number(unit: "mg/dL"), placeholder: "14"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"),
                  let glu = calcNumber(inputs, "glu"),
                  let bun = calcNumber(inputs, "bun") else { return nil }
            let osm = (na * 2) + (glu / 18) + (bun / 2.8)
            var rows = [WatchCalcRow("Estimated Osm", "\(calcFixed(osm)) mOsm/kg")]
            if osm > 320 {
                rows.append(WatchCalcRow("Note", "Above the typical 275–295 mOsm/kg range"))
            }
            return rows
        }
    )

    public static let sodiumKatz = WatchCalculatorSpec(
        id: "SodiumHyperglycemiaKatz",
        title: "Corrected Sodium (Hyperglycemia)",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Na_corr = Na_measured + 0.016 × (Glu − 100) — Katz 1973, Merck dataset SodiumHyperglycemiaKatz.htm",
        fields: [
            CalcField("na", "Measured Sodium", .number(unit: "mmol/L"), placeholder: "130"),
            CalcField("glu", "Glucose", .number(unit: "mg/dL"), placeholder: "400"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"),
                  let glu = calcNumber(inputs, "glu") else { return nil }
            let corrected = na + 0.016 * (glu - 100)
            return [WatchCalcRow("Corrected Na", "\(calcFixed(corrected)) mmol/L")]
        }
    )

    public static let hyponatremiaCorrectionRate = WatchCalculatorSpec(
        id: "HyponatremiaCorrection",
        title: "Hyponatremia Correction Rate",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Rate = 1000 × ΔNa/hr × (TBW + 1) / (IV_Na + IV_K − Na) — Merck dataset HyponatremiaCorrection.htm",
        fields: [
            CalcField("na", "Current Serum Na", .number(unit: "mmol/L"), placeholder: "120"),
            CalcField("deltaNa", "Target rise / hour", .number(unit: "mEq/L"), placeholder: "0.5"),
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("waterFract", "Body-water fraction", .choice(options: [
                "Child", "Adult Male", "Elderly Male", "Adult Female", "Elderly Female",
            ])),
            CalcField("ivNa", "Infusate sodium", .choice(options: [
                "3% NaCl", "5% NaCl", "0.9% NaCl", "Ringer Lactate (+4 K)",
            ])),
            CalcField("ivK", "Infusate potassium", .number(unit: "mEq/L"), placeholder: "0"),
        ],
        compute: { inputs in
            guard let na = calcNumber(inputs, "na"),
                  let deltaNa = calcPositive(inputs, "deltaNa"),
                  let weight = calcPositive(inputs, "weight") else { return nil }

            // Option → value mappings verified against the source radios.
            let waterFract: Double
            switch inputs["waterFract"] ?? "Adult Male" {
            case "Child", "Adult Male": waterFract = 0.6
            case "Elderly Male", "Adult Female": waterFract = 0.5
            case "Elderly Female": waterFract = 0.45
            default: waterFract = 0.6
            }

            let ivNa: Double
            switch inputs["ivNa"] ?? "3% NaCl" {
            case "5% NaCl": ivNa = 855
            case "0.9% NaCl": ivNa = 154
            case "Ringer Lactate (+4 K)": ivNa = 134
            default: ivNa = 513 // 3% NaCl
            }
            let ivK = calcNumber(inputs, "ivK") ?? 0

            var rows: [WatchCalcRow] = []
            if deltaNa > 2 {
                rows.append(WatchCalcRow("⚠️ Safety", "Correction above 2 mEq/L/hr exceeds recommended limits"))
            }
            let denominator = ivNa + ivK - na
            guard denominator > 0 else {
                rows.append(WatchCalcRow("Result", "—"))
                rows.append(WatchCalcRow("Note", "Infusate cannot raise serum Na (IV Na+K ≤ current Na)"))
                return rows
            }
            let tbw = (waterFract * weight) + 1 // source formula adds 1 L
            let rate = (1000 * deltaNa * tbw) / denominator
            let perLiter = denominator / tbw
            rows.append(WatchCalcRow("Infusate Rate", "\(calcFixed(rate)) mL/hr"))
            rows.append(WatchCalcRow("Na rise per liter", "\(calcFixed(perLiter, 2)) mEq/L"))
            return rows
        }
    )

    // MARK: Fluids & electrolytes support

    public static let sodiumDeficit = WatchCalculatorSpec(
        id: "SodiumDeficit",
        title: "Sodium Deficit",
        category: "Fluids",
        formulaNote: "Deficit = sex factor × normal weight × (desired Na − serum Na) — Merck dataset SodiumDeficit.htm",
        fields: [
            CalcField("sex", "Sex", .choice(options: ["Male", "Female"])),
            CalcField("normalWt", "Normal (target) weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("naNow", "Current sodium", .number(unit: "mmol/L"), placeholder: "120"),
            CalcField("naWant", "Desired sodium", .number(unit: "mmol/L"), placeholder: "135"),
        ],
        compute: { inputs in
            guard let normalWt = calcNumber(inputs, "normalWt"),
                  let naNow = calcNumber(inputs, "naNow"),
                  let naWant = calcNumber(inputs, "naWant") else { return nil }
            // Source radios: Female 0.5, Male 0.6 (fraction of body weight).
            let factor = (inputs["sex"] ?? "Male") == "Female" ? 0.5 : 0.6
            let deficit = factor * normalWt * (naWant - naNow)
            return [WatchCalcRow("Sodium deficit", "\(calcFixed(deficit)) mEq")]
        }
    )

    public static let tbwWeightOnly = WatchCalculatorSpec(
        id: "TBW_58",
        title: "Total Body Water (Weight-Only)",
        category: "Fluids",
        formulaNote: "TBW = 0.58 × weight — Merck dataset TBW_58.htm",
        fields: [
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
        ],
        compute: { inputs in
            guard let weight = calcPositive(inputs, "weight") else { return nil }
            return [WatchCalcRow("Total body water", "\(calcFixed(weight * 0.58)) L")]
        }
    )

    public static let tbwWatson = WatchCalculatorSpec(
        id: "TBW_Watson",
        title: "Total Body Water (Watson)",
        category: "Fluids",
        formulaNote: "M: 2.447 − 0.09156×age + 0.1074×Ht + 0.3362×Wt; F: 0.1069×Ht + 0.2466×Wt − 2.097 — Merck datasets TBW_M_Watson.htm / TBW_W_Watson.htm",
        fields: [
            CalcField("sex", "Sex", .choice(options: ["Male", "Female"])),
            CalcField("age", "Age", .number(unit: "years"), placeholder: "50"),
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "170"),
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
        ],
        compute: { inputs in
            guard let height = calcNumber(inputs, "height"),
                  let weight = calcNumber(inputs, "weight") else { return nil }
            let isMale = (inputs["sex"] ?? "Male") == "Male"
            let tbw: Double
            if isMale {
                guard let age = calcNumber(inputs, "age") else { return nil }
                tbw = 2.447 - (0.09156 * age) + (0.1074 * height) + (0.3362 * weight)
            } else {
                tbw = (0.1069 * height) + (0.2466 * weight) - 2.097
            }
            return [WatchCalcRow("Total body water", "\(calcFixed(tbw)) L")]
        }
    )

    // MARK: Burns / resuscitation

    public static let parkland = WatchCalculatorSpec(
        id: "BurnInjuryFluidParkland",
        title: "Parkland Formula (Burns)",
        category: "Critical Care",
        formulaNote: "24 h crystalloid = 4 mL × kg × %TBSA; half in first 8 h, rest over next 16 h — Merck dataset BurnInjuryFluidParkland.htm. Hour zero is the time of burn.",
        fields: [
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("tbSA", "% TBSA (partial thickness)", .number(unit: "%"), placeholder: "20"),
        ],
        compute: { inputs in
            guard let weight = calcPositive(inputs, "weight"),
                  let tbSa = calcPositive(inputs, "tbSA") else { return nil }
            let total = 4 * weight * tbSa
            return [
                WatchCalcRow("First 24 h total", "\(calcFixed(total)) mL"),
                WatchCalcRow("First 8 h rate", "\(calcFixed(total / 16)) mL/hr"),
                WatchCalcRow("Next 16 h rate", "\(calcFixed(total / 32)) mL/hr"),
            ]
        }
    )

    // MARK: Renal

    public static let cockcroftGaultSI = WatchCalculatorSpec(
        id: "CreatinineCl_CG_SI",
        title: "Creatinine Clearance (Cockcroft-Gault, SI)",
        category: "Renal",
        formulaNote: "CrCl = sex × (140 − age) × wt ÷ SCr(µmol/L) × 88.4/72 → mL/min — Merck dataset CreatinineCl_CG_SI.htm (source computes per-second; constant folded to mL/min)",
        fields: [
            CalcField("sex", "Sex", .choice(options: ["Male", "Female"])),
            CalcField("age", "Age", .number(unit: "years"), placeholder: "60"),
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
            CalcField("scr", "Serum creatinine", .number(unit: "µmol/L"), placeholder: "90"),
        ],
        compute: { inputs in
            guard let age = calcNumber(inputs, "age"),
                  let weight = calcNumber(inputs, "weight"),
                  let scr = calcNumber(inputs, "scr"), scr > 0 else { return nil }
            // Source radios: female ×0.85, male ×1.
            let sexFactor = (inputs["sex"] ?? "Male") == "Female" ? 0.85 : 1.0
            // The source computes per-second with the rounded constant 0.0205 and
            // converts via its unit dropdown; folding 88.4/72 gives mL/min exactly.
            let crCl = sexFactor * (140 - age) * weight / scr * (88.4 / 72)
            return [WatchCalcRow("Creatinine clearance", "\(calcFixed(crCl)) mL/min")]
        }
    )

    public static let creatinineClearanceMeasured = WatchCalculatorSpec(
        id: "CreatinineCl",
        title: "Creatinine Clearance (Measured)",
        category: "Renal",
        formulaNote: "CrCl = UCr × urine volume/day ÷ SCr ÷ 1440 — Merck dataset CreatinineCl.htm. Urine and serum creatinine in the SAME units.",
        fields: [
            CalcField("ucr", "Urine creatinine", .number(unit: ""), placeholder: "80"),
            CalcField("scr", "Serum creatinine", .number(unit: ""), placeholder: "1.0"),
            CalcField("volDay", "Urine volume per day", .number(unit: "mL/day"), placeholder: "1500"),
        ],
        compute: { inputs in
            guard let ucr = calcNumber(inputs, "ucr"),
                  let scr = calcNumber(inputs, "scr"), scr > 0,
                  let volDay = calcNumber(inputs, "volDay") else { return nil }
            // For a multi-day collection, enter the average mL/day.
            let crCl = ucr * volDay / scr / 1440
            return [WatchCalcRow("Creatinine clearance", "\(calcFixed(crCl)) mL/min")]
        }
    )

    public static let fractionalExcretionSodium = WatchCalculatorSpec(
        id: "FractExcSodium",
        title: "Fractional Excretion of Sodium",
        category: "Renal",
        formulaNote: "FENa = (UNa/SNa) ÷ (UCr/SCr) × 100 — Merck dataset FractExcSodium_SI.htm. Urine and serum analytes each in the SAME units.",
        fields: [
            CalcField("una", "Urine sodium", .number(unit: ""), placeholder: "50"),
            CalcField("sna", "Serum sodium", .number(unit: ""), placeholder: "140"),
            CalcField("ucr", "Urine creatinine", .number(unit: ""), placeholder: "100"),
            CalcField("scr", "Serum creatinine", .number(unit: ""), placeholder: "1.0"),
        ],
        compute: { inputs in
            guard let una = calcNumber(inputs, "una"),
                  let sna = calcNumber(inputs, "sna"), sna > 0,
                  let ucr = calcNumber(inputs, "ucr"),
                  let scr = calcNumber(inputs, "scr"), scr > 0 else { return nil }
            let fena = (una / sna) / (ucr / scr) * 100
            var rows = [WatchCalcRow("FENa", "\(calcFixed(fena)) %")]
            if fena < 1 {
                rows.append(WatchCalcRow("Note", "<1% suggests prerenal pattern"))
            } else if fena > 2 {
                rows.append(WatchCalcRow("Note", ">2% suggests tubular (ATN) pattern"))
            }
            return rows
        }
    )

    // MARK: Hepatic

    public static let meldScore = WatchCalculatorSpec(
        id: "MELD",
        title: "MELD Score",
        category: "Hepatic",
        formulaNote: "MELD = 10 × (0.957×ln Cr + 0.378×ln Bili + 1.12×ln INR) + 6.43 — Merck dataset MELD.htm. Dialysis twice-weekly prior week sets Cr = 4.",
        fields: [
            CalcField("bili", "Bilirubin", .number(unit: "mg/dL"), placeholder: "2.0"),
            CalcField("inr", "INR", .number(unit: ""), placeholder: "1.5"),
            CalcField("cr", "Creatinine", .number(unit: "mg/dL"), placeholder: "1.0"),
            CalcField("dialysis", "Hemodialysis 2×/week prior week", .choice(options: ["No", "Yes"])),
        ],
        compute: { inputs in
            guard let bili = calcNumber(inputs, "bili"), bili > 0,
                  let inr = calcNumber(inputs, "inr"), inr > 0,
                  var cr = calcNumber(inputs, "cr"), cr > 0 else { return nil }
            if (inputs["dialysis"] ?? "No") == "Yes" { cr = 4 } // source behavior
            let score = 10 * ((0.957 * log(cr)) + (0.378 * log(bili)) + (1.12 * log(inr))) + 6.43
            return [WatchCalcRow("MELD score", "\(Int(score.rounded()))")]
        }
    )

    // MARK: Minerals / anthropometrics

    public static let calciumCorrected = WatchCalculatorSpec(
        id: "CalciumAlbumin",
        title: "Corrected Calcium",
        category: "Electrolytes & Acid-Base",
        formulaNote: "Ca_corr = Ca + 0.8 × (normal Alb − patient Alb) — Merck dataset CalciumAlbumin.htm",
        fields: [
            CalcField("ca", "Serum calcium", .number(unit: "mg/dL"), placeholder: "8.0"),
            CalcField("albPatient", "Albumin (patient)", .number(unit: "g/dL"), placeholder: "2.5"),
            CalcField("albNormal", "Albumin (normal)", .number(unit: "g/dL"), placeholder: "4.0"),
        ],
        compute: { inputs in
            guard let ca = calcNumber(inputs, "ca"),
                  let albPatient = calcNumber(inputs, "albPatient"),
                  let albNormal = calcNumber(inputs, "albNormal") else { return nil }
            let corrected = ca + 0.8 * (albNormal - albPatient)
            return [WatchCalcRow("Corrected calcium", "\(calcFixed(corrected)) mg/dL")]
        }
    )

    public static let bsaDuBois = WatchCalculatorSpec(
        id: "BodySurfaceArea",
        title: "Body Surface Area (Du Bois)",
        category: "Other",
        formulaNote: "BSA = 0.007184 × Ht(cm)^0.725 × Wt(kg)^0.425 — Merck dataset BodySurfaceArea.htm",
        fields: [
            CalcField("height", "Height", .number(unit: "cm"), placeholder: "170"),
            CalcField("weight", "Weight", .number(unit: "kg"), placeholder: "70"),
        ],
        compute: { inputs in
            guard let height = calcPositive(inputs, "height"),
                  let weight = calcPositive(inputs, "weight") else { return nil }
            let bsa = 0.007184 * pow(height, 0.725) * pow(weight, 0.425)
            return [WatchCalcRow("BSA", "\(calcFixed(bsa, 2)) m²")]
        }
    )
}