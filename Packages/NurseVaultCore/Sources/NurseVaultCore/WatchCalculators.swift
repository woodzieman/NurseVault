import Foundation

// MARK: - Clinical calculator specs (watch + native iOS)
//
// Native re-implementations of the Merck Manual Professional Edition
// calculators — since the Part B Phase 3 cutover (v5.17.0) this catalog is
// the complete set (172 specs) and renders on both iPhone and watchOS; the
// original HTML sources (`ClinicalCalculators/Data/*.htm`, removed with the
// WebView path) live on in git history and in `scripts/native_calc/ir/`.
// Every formula was transcribed and verified against its source file (noted
// per spec); `id` is the source filename stem so provenance is permanent.
// Adding a calculator = adding one spec entry here plus nothing else; both
// the watch list and the iOS list render from this catalog.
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

/// JS template `fixNearest(x, y)`: `Math.round(x / y) * y` — rounds to
/// the nearest multiple of `y` (half toward +INF, JS round semantics).
func calcFixNearest(_ value: Double, _ step: Double) -> Double {
    step == 0 ? value : calcJsRound(value / step) * step
}

/// JavaScript `Math.round`: half toward +INF (unlike Swift's rounded(),
/// which rounds half away from zero — they differ on negative halves).
func calcJsRound(_ value: Double) -> Double {
    floor(value + 0.5)
}

///
/// JS `String.indexOf` (first occurrence index, -1 when absent).
func calcIndexOf(_ string: String, _ substring: String) -> Double {
    guard let range = string.range(of: substring) else { return -1.0 }
    return Double(string.distance(from: string.startIndex, to: range.lowerBound))
}

/// Value of a plain `<select>` from its selected label (pulldown fields
/// store labels in inputs; the JS reads .value, which is this mapping).
func pulldownValue(_ inputs: [String: String], _ key: String, _ byLabel: [String: String]) -> String {
    byLabel[inputs[key] ?? ""] ?? ""
}

/// Z-score to percentile, from the Merck dataset's `ZtoPercentile`
/// helper (shared lookup table, identical across the CDC/WHO/BP
/// percentile pages): clamp to [0.1, 99.9] at |z| >= 3.09, else table
/// lookup at round(|z| * 100), mirrored for negative z.
/// LMS Z-score by linear interpolation between the bracketing table
/// rows — ported from the Merck dataset's `zScoreInterp` helper
/// (scan for the first row with index >= target, then interpolate
/// between it and the previous row).
func calcZScoreInterp(_ table: [[Double]], _ index: Double, _ ptValue: Double) -> Double {
    var upper = 0
    while upper < table.count - 1 && index > table[upper][0] {
        upper += 1
    }
    let zs2 = (pow(ptValue / table[upper][2], table[upper][1]) - 1.0) / (table[upper][1] * table[upper][3])
    if upper == 0 { return zs2 }
    let zs1 = (pow(ptValue / table[upper - 1][2], table[upper - 1][1]) - 1.0) / (table[upper - 1][1] * table[upper - 1][3])
    return zs1 + (zs2 - zs1) * (index - table[upper - 1][0]) / (table[upper][0] - table[upper - 1][0])
}

/// LMS (L, M, S) for the first table row whose index >= target —
/// ported from the Merck dataset's `getLMS` helper.
func calcGetLMS(_ table: [[Double]], _ index: Double) -> (L: Double, M: Double, S: Double) {
    var upper = 0
    while upper < table.count - 1 && index > table[upper][0] {
        upper += 1
    }
    return (L: table[upper][1], M: table[upper][2], S: table[upper][3])
}

/// Linear interpolation between consecutive rows of a spline table —
/// ported from the Merck dataset's `interpSpline` helper (pft_gli_22).
func calcInterpSpline(_ table: [[Double]], _ line1: Double, _ linediff: Double, _ thiscol: Double) -> Double {
    if Int(line1) == 368 { return table[Int(line1)][Int(thiscol)] }
    return (table[Int(line1) + 1][Int(thiscol)] - table[Int(line1)][Int(thiscol)]) * linediff + table[Int(line1)][Int(thiscol)]
}

/// Z-score plus lower/upper limits of normal — ported from the Merck
/// dataset's `zScoreLN` helper. Returns [zScore, LLN, ULN].
func calcZScoreLN(_ measured: Double, _ l: Double, _ m: Double, _ s: Double) -> [Double] {
    let zs = (pow(measured / m, l) - 1.0) / (l * s)
    let lln = m * pow(l * s * -1.645 + 1.0, 1.0 / l)
    let uln = m * pow(l * s * 1.645 + 1.0, 1.0 / l)
    return [zs, lln, uln]
}

func calcZtoPercentile(_ z: Double) -> Double {
    guard z.isFinite else { return Double.nan }  // propagate NaN like the JS helper (no Int trap)
    if z < -3.09 { return 0.1 }
    if z > 3.09 { return 99.9 }
    let table: [Int: Double] = [0: 50.0, 1: 50.399, 2: 50.798, 3: 51.197, 4: 51.595, 5: 51.994, 6: 52.392, 7: 52.79, 8: 53.188, 9: 53.586, 10: 53.983, 11: 54.38, 12: 54.776, 13: 55.172, 14: 55.567, 15: 55.962, 16: 56.356, 17: 56.749, 18: 57.142, 19: 57.535, 20: 57.926, 21: 58.317, 22: 58.706, 23: 59.095, 24: 59.483, 25: 59.871, 26: 60.257, 27: 60.642, 28: 61.026, 29: 61.409, 30: 61.791, 31: 62.172, 32: 62.552, 33: 62.93, 34: 63.307, 35: 63.683, 36: 64.058, 37: 64.431, 38: 64.803, 39: 65.173, 40: 65.542, 41: 65.91, 42: 66.276, 43: 66.64, 44: 67.003, 45: 67.364, 46: 67.724, 47: 68.082, 48: 68.439, 49: 68.793, 50: 69.146, 51: 69.497, 52: 69.847, 53: 70.194, 54: 70.54, 55: 70.884, 56: 71.226, 57: 71.566, 58: 71.904, 59: 72.24, 60: 72.575, 61: 72.907, 62: 73.237, 63: 73.565, 64: 73.891, 65: 74.215, 66: 74.537, 67: 74.857, 68: 75.175, 69: 75.49, 70: 75.804, 71: 76.115, 72: 76.424, 73: 76.73, 74: 77.035, 75: 77.337, 76: 77.637, 77: 77.935, 78: 78.23, 79: 78.524, 80: 78.814, 81: 79.103, 82: 79.389, 83: 79.673, 84: 79.955, 85: 80.234, 86: 80.511, 87: 80.785, 88: 81.057, 89: 81.327, 90: 81.594, 91: 81.859, 92: 82.121, 93: 82.381, 94: 82.639, 95: 82.894, 96: 83.147, 97: 83.398, 98: 83.646, 99: 83.891, 100: 84.134, 101: 84.375, 102: 84.614, 103: 84.849, 104: 85.083, 105: 85.314, 106: 85.543, 107: 85.769, 108: 85.993, 109: 86.214, 110: 86.433, 111: 86.65, 112: 86.864, 113: 87.076, 114: 87.286, 115: 87.493, 116: 87.698, 117: 87.9, 118: 88.1, 119: 88.298, 120: 88.493, 121: 88.686, 122: 88.877, 123: 89.065, 124: 89.251, 125: 89.435, 126: 89.617, 127: 89.796, 128: 89.973, 129: 90.147, 130: 90.32, 131: 90.49, 132: 90.658, 133: 90.824, 134: 90.988, 135: 91.149, 136: 91.308, 137: 91.466, 138: 91.621, 139: 91.774, 140: 91.924, 141: 92.073, 142: 92.22, 143: 92.364, 144: 92.507, 145: 92.647, 146: 92.785, 147: 92.922, 148: 93.056, 149: 93.189, 150: 93.319, 151: 93.448, 152: 93.574, 153: 93.699, 154: 93.822, 155: 93.943, 156: 94.062, 157: 94.179, 158: 94.295, 159: 94.408, 160: 94.52, 161: 94.63, 162: 94.738, 163: 94.845, 164: 94.95, 165: 95.053, 166: 95.154, 167: 95.254, 168: 95.352, 169: 95.449, 170: 95.543, 171: 95.637, 172: 95.728, 173: 95.818, 174: 95.907, 175: 95.994, 176: 96.08, 177: 96.164, 178: 96.246, 179: 96.327, 180: 96.407, 181: 96.485, 182: 96.562, 183: 96.638, 184: 96.712, 185: 96.784, 186: 96.856, 187: 96.926, 188: 96.995, 189: 97.062, 190: 97.128, 191: 97.193, 192: 97.257, 193: 97.32, 194: 97.381, 195: 97.441, 196: 97.5, 197: 97.558, 198: 97.615, 199: 97.67, 200: 97.725, 201: 97.778, 202: 97.831, 203: 97.882, 204: 97.932, 205: 97.982, 206: 98.03, 207: 98.077, 208: 98.124, 209: 98.169, 210: 98.214, 211: 98.257, 212: 98.3, 213: 98.341, 214: 98.382, 215: 98.422, 216: 98.461, 217: 98.5, 218: 98.537, 219: 98.574, 220: 98.61, 221: 98.645, 222: 98.679, 223: 98.713, 224: 98.745, 225: 98.778, 226: 98.809, 227: 98.84, 228: 98.87, 229: 98.899, 230: 98.928, 231: 98.956, 232: 98.983, 233: 99.01, 234: 99.036, 235: 99.061, 236: 99.086, 237: 99.111, 238: 99.134, 239: 99.158, 240: 99.18, 241: 99.202, 242: 99.224, 243: 99.245, 244: 99.266, 245: 99.286, 246: 99.305, 247: 99.324, 248: 99.343, 249: 99.361, 250: 99.379, 251: 99.396, 252: 99.413, 253: 99.43, 254: 99.446, 255: 99.461, 256: 99.477, 257: 99.492, 258: 99.506, 259: 99.52, 260: 99.534, 261: 99.547, 262: 99.56, 263: 99.573, 264: 99.585, 265: 99.598, 266: 99.609, 267: 99.621, 268: 99.632, 269: 99.643, 270: 99.653, 271: 99.664, 272: 99.674, 273: 99.683, 274: 99.693, 275: 99.702, 276: 99.711, 277: 99.72, 278: 99.728, 279: 99.736, 280: 99.744, 281: 99.752, 282: 99.76, 283: 99.767, 284: 99.774, 285: 99.781, 286: 99.788, 287: 99.795, 288: 99.801, 289: 99.807, 290: 99.813, 291: 99.819, 292: 99.825, 293: 99.831, 294: 99.836, 295: 99.841, 296: 99.846, 297: 99.851, 298: 99.856, 299: 99.861, 300: 99.865, 301: 99.869, 302: 99.874, 303: 99.878, 304: 99.882, 305: 99.886, 306: 99.889, 307: 99.893, 308: 99.896, 309: 99.9]
    let value = table[Int(calcJsRound(abs(z) * 100.0))] ?? 50.0
    return z >= 0 ? value : 100.0 - value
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
        bloodPressurePercent2017,

        newbornHyperbili2022,

        anthraxScreening,
        arterialBloodGas,
        barrettProgRisk,
        smallPox,

        basic,
        flow,
        length,
        oxygen,
        energy,
        peldcr,

        glycemicAssessment,
        gestationDate,

        ahaPrev,
        gail2018,
        benefitIncrease,
        bodyMassIndexBoys,
        bodyMassIndexGirls,
        communityAcqPneumonia,
        creatinineClSanaka,
        dlcoAnemia,
        gfrCKDEPI,
        gfrCKDEPI2021,
        gfrCKDEPIByCystatin2012,
        grace2score,
        pediatricETTubeSize,
        solitaryPulmNodCummings,
        whoInfantHeadCircForAge,
        whoInfantLengthForAge,
        whoInfantWeightForAge,
        whoInfantWeightForLength,
        abc,
        acetaminophentox2023,
        cirrhosisprobabilityMc,
        ecog,
        fib4Multidx,
        gfrCkdEpiWithCystatin2021,
        maggic,
        meld3,
        neonatalsepsis,
        pftGli22,
        qtintervalcorrection,

        ktVFormulaeMulti,
        likelihood,
        likelihoodRNData,
        likelihoodRPData,
        lungVolumes,
        miCriteriaLBBB,
        mods,
        maintenanceFluidChildren,
        martinLDL,
        medsScore,
        mifflinStJeor,
        milan,
        nihStrokeScore,
        negPredVal,
        paO2FIO2Ratio,
        peakExpFlow,
        pneumoThorax,
        posPredValue,
        prostatismSymptomScore,
        rheumatoidArthritisCDAI,
        rheumatoidArthritisDAS28,
        romhiltEstes,
        sofa,
        sensitivity,
        sodiumLipids,
        sodiumProtein,
        specificity,
        timiSTEMI,
        timiUANSTEMI,
        tipsRisk,
        urinaryProteinExcretion,
        urineAnionGap,
        volumeDistUrea,
        autoImmunehepatitis,
        clockdrawing,
        epworthsleepscale,
        oddsprob,
        plasmic,
        revisedgenevascore,
        westleycroupscore,

        alcoholScreen,
        androgenDef,
        apacheScore,
        bode,
        bayesianAnalysis1,
        bayesianAnalysis2,
        bloodPressurePercentBoys,
        bloodPressurePercentGirls,
        cdai,
        cdcWeightForAgeBoys,
        cdcWeightForAgeGirls,
        cdcWeightForHeightBoys,
        cdcWeightForHeightGirls,
        ciwa,
        csfProtein,
        csfWBC,
        cvDinDM1,
        cvRiskRevised2018,
        calciumAlbuminSI,
        cardiacOutput,
        cardiacOutputMC,
        childTurPuScore,
        creatinineClSI,
        dmSelfAssess,
        euroSCOREAdd,
        falseNegativeRateSSP,
        falsePositiveRateSSP,
        fractExcAmylase,
        fractExcSodiumSI,
        friedewald,
        friedewaldSI,
        gfrMDRDFull,
        gipss,
        geriatricDepression,
        hasbled,
        hit,
        heightPotential,
        hendersonHasselbach,
        hepatitisCriteria,
        intracranialBleedingRiskThrombolytics,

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