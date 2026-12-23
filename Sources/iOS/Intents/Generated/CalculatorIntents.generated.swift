import AppIntents
import NurseVaultCore

//  CalculatorIntents.generated.swift
//
//  GENERATED FILE — DO NOT EDIT BY HAND.
//  Source of truth: WatchCalculatorCatalog (Packages/NurseVaultCore).
//  Regenerate:      python3 scripts/generate_calc_intents.py
//  Verify:          python3 scripts/generate_calc_intents.py --check
//                   (Core test GeneratedCalculatorIntentsTests fails on drift)
//
//  Every intent is a thin shell: @Parameters map to the [String: String]
//  input dictionary the calculator UI uses, and all decision logic lives in
//  Core's CalculatorIntentEngine (unit-tested without App Intents/device).
//  Safety: computed values render only in the calculator's detail view
//  under the verify-per-protocol line; the dialog is navigational
//  ("Opening X in Nurse Vault") and never speaks a value.



/// Anion Gap — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAnionGapIntent: AppIntent {
    static let title: LocalizedStringResource = "Anion Gap"
    static let description = IntentDescription(
        "Computes Anion Gap from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AnionGap
    @Parameter(title: "Sodium (mmol/L)")
    var na: Double

    @Parameter(title: "Chloride (mmol/L)")
    var cl: Double

    @Parameter(title: "Bicarbonate (mmol/L)")
    var hco3: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "cl": String(cl),
            "hco3": String(hco3),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AnionGap", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGap"))
            await IntentDonations.donateCalculator(specID: "AnionGap")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGap"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Anion Gap (Albumin-Corrected) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAnionGapHypoAlbIntent: AppIntent {
    static let title: LocalizedStringResource = "Anion Gap (Albumin-Corrected)"
    static let description = IntentDescription(
        "Computes Anion Gap (Albumin-Corrected) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AnionGapHypoAlb
    @Parameter(title: "Sodium (mmol/L)")
    var na: Double

    @Parameter(title: "Chloride (mmol/L)")
    var cl: Double

    @Parameter(title: "Bicarbonate (mmol/L)")
    var hco3: Double

    @Parameter(title: "Albumin (observed) (g/dL)")
    var albObs: Double

    @Parameter(title: "Albumin (normal) (g/dL)")
    var albNorm: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "cl": String(cl),
            "hco3": String(hco3),
            "albObs": String(albObs),
            "albNorm": String(albNorm),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AnionGapHypoAlb", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGapHypoAlb"))
            await IntentDonations.donateCalculator(specID: "AnionGapHypoAlb")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGapHypoAlb"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Calculated Serum Osmolality — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcOsmolalityIntent: AppIntent {
    static let title: LocalizedStringResource = "Calculated Serum Osmolality"
    static let description = IntentDescription(
        "Computes Calculated Serum Osmolality from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Osmolality
    @Parameter(title: "Sodium (mmol/L)")
    var na: Double

    @Parameter(title: "Glucose (mg/dL)")
    var glu: Double

    @Parameter(title: "BUN (mg/dL)")
    var bun: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "glu": String(glu),
            "bun": String(bun),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Osmolality", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Osmolality"))
            await IntentDonations.donateCalculator(specID: "Osmolality")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Osmolality"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Corrected Sodium (Hyperglycemia) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSodiumHyperglycemiaKatzIntent: AppIntent {
    static let title: LocalizedStringResource = "Corrected Sodium (Hyperglycemia)"
    static let description = IntentDescription(
        "Computes Corrected Sodium (Hyperglycemia) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SodiumHyperglycemiaKatz
    @Parameter(title: "Measured Sodium (mmol/L)")
    var na: Double

    @Parameter(title: "Glucose (mg/dL)")
    var glu: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "glu": String(glu),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SodiumHyperglycemiaKatz", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumHyperglycemiaKatz"))
            await IntentDonations.donateCalculator(specID: "SodiumHyperglycemiaKatz")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumHyperglycemiaKatz"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcHyponatremiaCorrectionWaterFractOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Body-water fraction"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcHyponatremiaCorrectionWaterFractOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Child"),
        .option1: DisplayRepresentation(title: "Adult Male"),
        .option2: DisplayRepresentation(title: "Elderly Male"),
        .option3: DisplayRepresentation(title: "Adult Female"),
        .option4: DisplayRepresentation(title: "Elderly Female")
    ]
}

enum CalcHyponatremiaCorrectionIvNaOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Infusate sodium"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcHyponatremiaCorrectionIvNaOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "3% NaCl"),
        .option1: DisplayRepresentation(title: "5% NaCl"),
        .option2: DisplayRepresentation(title: "0.9% NaCl"),
        .option3: DisplayRepresentation(title: "Ringer Lactate (+4 K)")
    ]
}

/// Hyponatremia Correction Rate — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHyponatremiaCorrectionIntent: AppIntent {
    static let title: LocalizedStringResource = "Hyponatremia Correction Rate"
    static let description = IntentDescription(
        "Computes Hyponatremia Correction Rate from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HyponatremiaCorrection
    @Parameter(title: "Current Serum Na (mmol/L)")
    var na: Double

    @Parameter(title: "Target rise / hour (mEq/L)")
    var deltaNa: Double

    @Parameter(title: "Weight (kg)")
    var weight: Double

    @Parameter(title: "Body-water fraction")
    var waterFract: CalcHyponatremiaCorrectionWaterFractOptions

    @Parameter(title: "Infusate sodium")
    var ivNa: CalcHyponatremiaCorrectionIvNaOptions

    @Parameter(title: "Infusate potassium (mEq/L)")
    var ivK: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "deltaNa": String(deltaNa),
            "weight": String(weight),
            "waterFract": waterFract.rawValue,
            "ivNa": ivNa.rawValue,
            "ivK": String(ivK),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HyponatremiaCorrection", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HyponatremiaCorrection"))
            await IntentDonations.donateCalculator(specID: "HyponatremiaCorrection")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HyponatremiaCorrection"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSodiumDeficitSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSodiumDeficitSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Male"),
        .option1: DisplayRepresentation(title: "Female")
    ]
}

/// Sodium Deficit — one of the bundled native calculators (Fluids).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSodiumDeficitIntent: AppIntent {
    static let title: LocalizedStringResource = "Sodium Deficit"
    static let description = IntentDescription(
        "Computes Sodium Deficit from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SodiumDeficit
    @Parameter(title: "Sex")
    var sex: CalcSodiumDeficitSexOptions

    @Parameter(title: "Normal (target) weight (kg)")
    var normalWt: Double

    @Parameter(title: "Current sodium (mmol/L)")
    var naNow: Double

    @Parameter(title: "Desired sodium (mmol/L)")
    var naWant: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "sex": sex.rawValue,
            "normalWt": String(normalWt),
            "naNow": String(naNow),
            "naWant": String(naWant),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SodiumDeficit", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumDeficit"))
            await IntentDonations.donateCalculator(specID: "SodiumDeficit")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumDeficit"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Total Body Water (Weight-Only) — one of the bundled native calculators (Fluids).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTBW_58Intent: AppIntent {
    static let title: LocalizedStringResource = "Total Body Water (Weight-Only)"
    static let description = IntentDescription(
        "Computes Total Body Water (Weight-Only) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: TBW_58
    @Parameter(title: "Weight (kg)")
    var weight: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "weight": String(weight),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "TBW_58", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "TBW_58"))
            await IntentDonations.donateCalculator(specID: "TBW_58")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "TBW_58"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcTBW_WatsonSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcTBW_WatsonSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Male"),
        .option1: DisplayRepresentation(title: "Female")
    ]
}

/// Total Body Water (Watson) — one of the bundled native calculators (Fluids).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTBW_WatsonIntent: AppIntent {
    static let title: LocalizedStringResource = "Total Body Water (Watson)"
    static let description = IntentDescription(
        "Computes Total Body Water (Watson) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: TBW_Watson
    @Parameter(title: "Sex")
    var sex: CalcTBW_WatsonSexOptions

    @Parameter(title: "Age (years)")
    var age: Double

    @Parameter(title: "Height (cm)")
    var height: Double

    @Parameter(title: "Weight (kg)")
    var weight: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "sex": sex.rawValue,
            "age": String(age),
            "height": String(height),
            "weight": String(weight),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "TBW_Watson", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "TBW_Watson"))
            await IntentDonations.donateCalculator(specID: "TBW_Watson")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "TBW_Watson"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Parkland Formula (Burns) — one of the bundled native calculators (Critical Care).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBurnInjuryFluidParklandIntent: AppIntent {
    static let title: LocalizedStringResource = "Parkland Formula (Burns)"
    static let description = IntentDescription(
        "Computes Parkland Formula (Burns) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BurnInjuryFluidParkland
    @Parameter(title: "Weight (kg)")
    var weight: Double

    @Parameter(title: "% TBSA (partial thickness) (%)")
    var tbSA: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "weight": String(weight),
            "tbSA": String(tbSA),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BurnInjuryFluidParkland", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BurnInjuryFluidParkland"))
            await IntentDonations.donateCalculator(specID: "BurnInjuryFluidParkland")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BurnInjuryFluidParkland"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCreatinineCl_CG_SISexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCreatinineCl_CG_SISexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Male"),
        .option1: DisplayRepresentation(title: "Female")
    ]
}

/// Creatinine Clearance (Cockcroft-Gault, SI) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCreatinineCl_CG_SIIntent: AppIntent {
    static let title: LocalizedStringResource = "Creatinine Clearance (Cockcroft-Gault, SI)"
    static let description = IntentDescription(
        "Computes Creatinine Clearance (Cockcroft-Gault, SI) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CreatinineCl_CG_SI
    @Parameter(title: "Sex")
    var sex: CalcCreatinineCl_CG_SISexOptions

    @Parameter(title: "Age (years)")
    var age: Double

    @Parameter(title: "Weight (kg)")
    var weight: Double

    @Parameter(title: "Serum creatinine (µmol/L)")
    var scr: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "sex": sex.rawValue,
            "age": String(age),
            "weight": String(weight),
            "scr": String(scr),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CreatinineCl_CG_SI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_CG_SI"))
            await IntentDonations.donateCalculator(specID: "CreatinineCl_CG_SI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_CG_SI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Creatinine Clearance (Measured) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCreatinineClIntent: AppIntent {
    static let title: LocalizedStringResource = "Creatinine Clearance (Measured)"
    static let description = IntentDescription(
        "Computes Creatinine Clearance (Measured) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CreatinineCl
    @Parameter(title: "Urine creatinine")
    var ucr: Double

    @Parameter(title: "Serum creatinine")
    var scr: Double

    @Parameter(title: "Urine volume per day (mL/day)")
    var volDay: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "ucr": String(ucr),
            "scr": String(scr),
            "volDay": String(volDay),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CreatinineCl", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl"))
            await IntentDonations.donateCalculator(specID: "CreatinineCl")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Fractional Excretion of Sodium — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFractExcSodiumIntent: AppIntent {
    static let title: LocalizedStringResource = "Fractional Excretion of Sodium"
    static let description = IntentDescription(
        "Computes Fractional Excretion of Sodium from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: FractExcSodium
    @Parameter(title: "Urine sodium")
    var una: Double

    @Parameter(title: "Serum sodium")
    var sna: Double

    @Parameter(title: "Urine creatinine")
    var ucr: Double

    @Parameter(title: "Serum creatinine")
    var scr: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "una": String(una),
            "sna": String(sna),
            "ucr": String(ucr),
            "scr": String(scr),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "FractExcSodium", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcSodium"))
            await IntentDonations.donateCalculator(specID: "FractExcSodium")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcSodium"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMELDDialysisOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hemodialysis 2×/week prior week"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMELDDialysisOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

/// MELD Score — one of the bundled native calculators (Hepatic).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMELDIntent: AppIntent {
    static let title: LocalizedStringResource = "MELD Score"
    static let description = IntentDescription(
        "Computes MELD Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MELD
    @Parameter(title: "Bilirubin (mg/dL)")
    var bili: Double

    @Parameter(title: "INR")
    var inr: Double

    @Parameter(title: "Creatinine (mg/dL)")
    var cr: Double

    @Parameter(title: "Hemodialysis 2×/week prior week")
    var dialysis: CalcMELDDialysisOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "bili": String(bili),
            "inr": String(inr),
            "cr": String(cr),
            "dialysis": dialysis.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MELD", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MELD"))
            await IntentDonations.donateCalculator(specID: "MELD")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MELD"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Corrected Calcium — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCalciumAlbuminIntent: AppIntent {
    static let title: LocalizedStringResource = "Corrected Calcium"
    static let description = IntentDescription(
        "Computes Corrected Calcium from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CalciumAlbumin
    @Parameter(title: "Serum calcium (mg/dL)")
    var ca: Double

    @Parameter(title: "Albumin (patient) (g/dL)")
    var albPatient: Double

    @Parameter(title: "Albumin (normal) (g/dL)")
    var albNormal: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "ca": String(ca),
            "albPatient": String(albPatient),
            "albNormal": String(albNormal),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CalciumAlbumin", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CalciumAlbumin"))
            await IntentDonations.donateCalculator(specID: "CalciumAlbumin")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CalciumAlbumin"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Body Surface Area (Du Bois) — one of the bundled native calculators (Other).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBodySurfaceAreaIntent: AppIntent {
    static let title: LocalizedStringResource = "Body Surface Area (Du Bois)"
    static let description = IntentDescription(
        "Computes Body Surface Area (Du Bois) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BodySurfaceArea
    @Parameter(title: "Height (cm)")
    var height: Double

    @Parameter(title: "Weight (kg)")
    var weight: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "height": String(height),
            "weight": String(weight),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BodySurfaceArea", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BodySurfaceArea"))
            await IntentDonations.donateCalculator(specID: "BodySurfaceArea")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BodySurfaceArea"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAtrialFibCHADSVAScAgeOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAtrialFibCHADSVAScAgeOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<65"),
        .option1: DisplayRepresentation(title: "65–74"),
        .option2: DisplayRepresentation(title: "≥75")
    ]
}

enum CalcAtrialFibCHADSVAScSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAtrialFibCHADSVAScSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

/// CHA2DS2-VASc Score (Atrial Fibrillation) — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAtrialFibCHADSVAScIntent: AppIntent {
    static let title: LocalizedStringResource = "CHA2DS2-VASc Score (Atrial Fibrillation)"
    static let description = IntentDescription(
        "Computes CHA2DS2-VASc Score (Atrial Fibrillation) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AtrialFibCHADSVASc
    @Parameter(title: "Congestive heart failure / LV dysfunction?")
    var chf: Bool

    @Parameter(title: "Hypertension?")
    var hypertension: Bool

    @Parameter(title: "Diabetes mellitus?")
    var diabetes: Bool

    @Parameter(title: "History of stroke, TIA or thromboembolism?")
    var stroke: Bool

    @Parameter(title: "Vascular disease (MI, PVD, aortic atherosclerosis)?")
    var vascular: Bool

    @Parameter(title: "Age")
    var age: CalcAtrialFibCHADSVAScAgeOptions

    @Parameter(title: "Sex")
    var sex: CalcAtrialFibCHADSVAScSexOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "chf": chf ? "Present" : "",
            "hypertension": hypertension ? "Present" : "",
            "diabetes": diabetes ? "Present" : "",
            "stroke": stroke ? "Present" : "",
            "vascular": vascular ? "Present" : "",
            "age": age.rawValue,
            "sex": sex.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AtrialFibCHADSVASc", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AtrialFibCHADSVASc"))
            await IntentDonations.donateCalculator(specID: "AtrialFibCHADSVASc")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AtrialFibCHADSVASc"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcApgarScoreHeartOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Heart rate"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcApgarScoreHeartOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "≥100 /min"),
        .option1: DisplayRepresentation(title: "<100 /min"),
        .option2: DisplayRepresentation(title: "None")
    ]
}

enum CalcApgarScoreRespiratoryOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Respiratory effort"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcApgarScoreRespiratoryOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Regular"),
        .option1: DisplayRepresentation(title: "Irregular"),
        .option2: DisplayRepresentation(title: "None")
    ]
}

enum CalcApgarScoreToneOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Muscle tone"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcApgarScoreToneOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Active"),
        .option1: DisplayRepresentation(title: "Moderate"),
        .option2: DisplayRepresentation(title: "Limp")
    ]
}

enum CalcApgarScoreReflexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Reflex irritability"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcApgarScoreReflexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Crying"),
        .option1: DisplayRepresentation(title: "Whimpering"),
        .option2: DisplayRepresentation(title: "Silence")
    ]
}

enum CalcApgarScoreColorOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Color"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcApgarScoreColorOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pink"),
        .option1: DisplayRepresentation(title: "Bluish extremities"),
        .option2: DisplayRepresentation(title: "Totally blue")
    ]
}

/// Apgar Score — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcApgarScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Apgar Score"
    static let description = IntentDescription(
        "Computes Apgar Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ApgarScore
    @Parameter(title: "Heart rate")
    var heart: CalcApgarScoreHeartOptions

    @Parameter(title: "Respiratory effort")
    var respiratory: CalcApgarScoreRespiratoryOptions

    @Parameter(title: "Muscle tone")
    var tone: CalcApgarScoreToneOptions

    @Parameter(title: "Reflex irritability")
    var reflex: CalcApgarScoreReflexOptions

    @Parameter(title: "Color")
    var color: CalcApgarScoreColorOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "heart": heart.rawValue,
            "respiratory": respiratory.rawValue,
            "tone": tone.rawValue,
            "reflex": reflex.rawValue,
            "color": color.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ApgarScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ApgarScore"))
            await IntentDonations.donateCalculator(specID: "ApgarScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ApgarScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGlasgowComaScaleEyeOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Eye opening"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGlasgowComaScaleEyeOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Spontaneous"),
        .option1: DisplayRepresentation(title: "To verbal command"),
        .option2: DisplayRepresentation(title: "To pain"),
        .option3: DisplayRepresentation(title: "None")
    ]
}

enum CalcGlasgowComaScaleMotorOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Best motor response"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGlasgowComaScaleMotorOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Obeys verbal command"),
        .option1: DisplayRepresentation(title: "Localizes painful stimuli"),
        .option2: DisplayRepresentation(title: "Flexion withdrawal"),
        .option3: DisplayRepresentation(title: "Decorticate"),
        .option4: DisplayRepresentation(title: "Decerebrate"),
        .option5: DisplayRepresentation(title: "None")
    ]
}

enum CalcGlasgowComaScaleVerbalOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Best verbal response"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGlasgowComaScaleVerbalOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Oriented conversation"),
        .option1: DisplayRepresentation(title: "Disoriented conversation"),
        .option2: DisplayRepresentation(title: "Inappropriate words"),
        .option3: DisplayRepresentation(title: "Incomprehensible words"),
        .option4: DisplayRepresentation(title: "Incomprehensible sounds"),
        .option5: DisplayRepresentation(title: "None")
    ]
}

/// Glasgow Coma Scale — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGlasgowComaScaleIntent: AppIntent {
    static let title: LocalizedStringResource = "Glasgow Coma Scale"
    static let description = IntentDescription(
        "Computes Glasgow Coma Scale from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GlasgowComaScale
    @Parameter(title: "Eye opening")
    var eye: CalcGlasgowComaScaleEyeOptions

    @Parameter(title: "Best motor response")
    var motor: CalcGlasgowComaScaleMotorOptions

    @Parameter(title: "Best verbal response")
    var verbal: CalcGlasgowComaScaleVerbalOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "eye": eye.rawValue,
            "motor": motor.rawValue,
            "verbal": verbal.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GlasgowComaScale", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GlasgowComaScale"))
            await IntentDonations.donateCalculator(specID: "GlasgowComaScale")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GlasgowComaScale"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// BISAP Score (Acute Pancreatitis) — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBISAPScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "BISAP Score (Acute Pancreatitis)"
    static let description = IntentDescription(
        "Computes BISAP Score (Acute Pancreatitis) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BISAPScore
    @Parameter(title: "BUN > 25 mg/dL?")
    var bun: Bool

    @Parameter(title: "Abnormal mental status (GCS < 15)?")
    var mental: Bool

    @Parameter(title: "Evidence of SIRS?")
    var sirs: Bool

    @Parameter(title: "Age > 60 years?")
    var age: Bool

    @Parameter(title: "Pleural effusion on imaging?")
    var effusion: Bool

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "bun": bun ? "Present" : "",
            "mental": mental ? "Present" : "",
            "sirs": sirs ? "Present" : "",
            "age": age ? "Present" : "",
            "effusion": effusion ? "Present" : "",
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BISAPScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BISAPScore"))
            await IntentDonations.donateCalculator(specID: "BISAPScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BISAPScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// PERC Rule (Pulmonary Embolism) — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPERCIntent: AppIntent {
    static let title: LocalizedStringResource = "PERC Rule (Pulmonary Embolism)"
    static let description = IntentDescription(
        "Computes PERC Rule (Pulmonary Embolism) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PERC
    @Parameter(title: "Age ≥ 50?")
    var age: Bool

    @Parameter(title: "Heart rate ≥ 100 /min?")
    var hr: Bool

    @Parameter(title: "SpO₂ < 95%?")
    var o2: Bool

    @Parameter(title: "Unilateral leg swelling?")
    var swelling: Bool

    @Parameter(title: "Hemoptysis?")
    var hemoptysis: Bool

    @Parameter(title: "Recent surgery or trauma?")
    var surgery: Bool

    @Parameter(title: "History of DVT or PE?")
    var history: Bool

    @Parameter(title: "Use of estrogen hormone?")
    var estrogen: Bool

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "age": age ? "Present" : "",
            "hr": hr ? "Present" : "",
            "o2": o2 ? "Present" : "",
            "swelling": swelling ? "Present" : "",
            "hemoptysis": hemoptysis ? "Present" : "",
            "surgery": surgery ? "Present" : "",
            "history": history ? "Present" : "",
            "estrogen": estrogen ? "Present" : "",
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PERC", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PERC"))
            await IntentDonations.donateCalculator(specID: "PERC")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PERC"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCentorMcIssacSoreThroatCriteriaCoughOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Cough present"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCentorMcIssacSoreThroatCriteriaCoughOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcCentorMcIssacSoreThroatCriteriaNodesOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tender anterior cervical nodes"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCentorMcIssacSoreThroatCriteriaNodesOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcCentorMcIssacSoreThroatCriteriaTonsilsOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tonsillar swelling or exudate"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCentorMcIssacSoreThroatCriteriaTonsilsOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

/// Centor / McIsaac Sore Throat Score — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCentorMcIssacSoreThroatCriteriaIntent: AppIntent {
    static let title: LocalizedStringResource = "Centor / McIsaac Sore Throat Score"
    static let description = IntentDescription(
        "Computes Centor / McIsaac Sore Throat Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CentorMcIssacSoreThroatCriteria
    @Parameter(title: "Age (years)")
    var age: Double

    @Parameter(title: "Temperature (°C)")
    var temp: Double

    @Parameter(title: "Cough present")
    var cough: CalcCentorMcIssacSoreThroatCriteriaCoughOptions

    @Parameter(title: "Tender anterior cervical nodes")
    var nodes: CalcCentorMcIssacSoreThroatCriteriaNodesOptions

    @Parameter(title: "Tonsillar swelling or exudate")
    var tonsils: CalcCentorMcIssacSoreThroatCriteriaTonsilsOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "age": String(age),
            "temp": String(temp),
            "cough": cough.rawValue,
            "nodes": nodes.rawValue,
            "tonsils": tonsils.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CentorMcIssacSoreThroatCriteria", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CentorMcIssacSoreThroatCriteria"))
            await IntentDonations.donateCalculator(specID: "CentorMcIssacSoreThroatCriteria")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CentorMcIssacSoreThroatCriteria"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Wells Score — DVT — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcDVTScoreWellsIntent: AppIntent {
    static let title: LocalizedStringResource = "Wells Score — DVT"
    static let description = IntentDescription(
        "Computes Wells Score — DVT from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: DVTScoreWells
    @Parameter(title: "Paralysis, paresis or recent orthopedic casting?")
    var paralysis: Bool

    @Parameter(title: "Recently bedridden >3 days or major surgery within 12 weeks?")
    var bedridden: Bool

    @Parameter(title: "Localized tenderness in deep vein system?")
    var tenderness: Bool

    @Parameter(title: "Swelling of entire leg?")
    var entireLeg: Bool

    @Parameter(title: "Calf swelling ≥3 cm greater than other leg?")
    var calf: Bool

    @Parameter(title: "Pitting edema greater in symptomatic leg?")
    var edema: Bool

    @Parameter(title: "Collateral non-varicose superficial veins?")
    var collateral: Bool

    @Parameter(title: "Active cancer or treated within 6 months?")
    var cancer: Bool

    @Parameter(title: "Alternative diagnosis more likely than DVT?")
    var alternative: Bool

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "paralysis": paralysis ? "Present" : "",
            "bedridden": bedridden ? "Present" : "",
            "tenderness": tenderness ? "Present" : "",
            "entireLeg": entireLeg ? "Present" : "",
            "calf": calf ? "Present" : "",
            "edema": edema ? "Present" : "",
            "collateral": collateral ? "Present" : "",
            "cancer": cancer ? "Present" : "",
            "alternative": alternative ? "Present" : "",
        ]
        let outcome = CalculatorIntentEngine.run(specID: "DVTScoreWells", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "DVTScoreWells"))
            await IntentDonations.donateCalculator(specID: "DVTScoreWells")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "DVTScoreWells"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Wells Score — Pulmonary Embolism — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPulmonaryEmbRiskIntent: AppIntent {
    static let title: LocalizedStringResource = "Wells Score — Pulmonary Embolism"
    static let description = IntentDescription(
        "Computes Wells Score — Pulmonary Embolism from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PulmonaryEmbRisk
    @Parameter(title: "Clinical signs/symptoms of DVT?")
    var dvtSigns: Bool

    @Parameter(title: "No alternative diagnosis better explains illness?")
    var noAlternative: Bool

    @Parameter(title: "Tachycardia (HR > 100)?")
    var tachycardia: Bool

    @Parameter(title: "Immobilization ≥3 days or surgery in previous 4 weeks?")
    var immobilization: Bool

    @Parameter(title: "Prior history of DVT or PE?")
    var history: Bool

    @Parameter(title: "Hemoptysis?")
    var hemoptysis: Bool

    @Parameter(title: "Malignancy?")
    var malignancy: Bool

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "dvtSigns": dvtSigns ? "Present" : "",
            "noAlternative": noAlternative ? "Present" : "",
            "tachycardia": tachycardia ? "Present" : "",
            "immobilization": immobilization ? "Present" : "",
            "history": history ? "Present" : "",
            "hemoptysis": hemoptysis ? "Present" : "",
            "malignancy": malignancy ? "Present" : "",
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PulmonaryEmbRisk", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PulmonaryEmbRisk"))
            await IntentDonations.donateCalculator(specID: "PulmonaryEmbRisk")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PulmonaryEmbRisk"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// qSOFA Score — one of the bundled native calculators (Scores).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcQSOFAIntent: AppIntent {
    static let title: LocalizedStringResource = "qSOFA Score"
    static let description = IntentDescription(
        "Computes qSOFA Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: QSOFA
    @Parameter(title: "Glasgow Coma Scale < 15?")
    var gcs: Bool

    @Parameter(title: "Systolic BP ≤ 100 mmHg?")
    var sbp: Bool

    @Parameter(title: "Respiratory rate ≥ 22/min?")
    var rr: Bool

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "gcs": gcs ? "Present" : "",
            "sbp": sbp ? "Present" : "",
            "rr": rr ? "Present" : "",
        ]
        let outcome = CalculatorIntentEngine.run(specID: "QSOFA", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "QSOFA"))
            await IntentDonations.donateCalculator(specID: "QSOFA")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "QSOFA"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Absolute Neutrophil Count — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAbsNeutrophileCntIntent: AppIntent {
    static let title: LocalizedStringResource = "Absolute Neutrophil Count"
    static let description = IntentDescription(
        "Computes Absolute Neutrophil Count from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AbsNeutrophileCnt
    @Parameter(title: "WBC (×10⁹/L)")
    var wbc: Double

    @Parameter(title: "Segmented neutrophils (%)")
    var segs: Double

    @Parameter(title: "Bands (%)")
    var bands: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "wbc": String(wbc),
            "segs": String(segs),
            "bands": String(bands),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AbsNeutrophileCnt", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsNeutrophileCnt"))
            await IntentDonations.donateCalculator(specID: "AbsNeutrophileCnt")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsNeutrophileCnt"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Absolute Lymphocyte Count — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAbsLymphocyteCntIntent: AppIntent {
    static let title: LocalizedStringResource = "Absolute Lymphocyte Count"
    static let description = IntentDescription(
        "Computes Absolute Lymphocyte Count from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AbsLymphocyteCnt
    @Parameter(title: "WBC (×10⁹/L)")
    var wbc: Double

    @Parameter(title: "Lymphocytes (%)")
    var lymphs: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "wbc": String(wbc),
            "lymphs": String(lymphs),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AbsLymphocyteCnt", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsLymphocyteCnt"))
            await IntentDonations.donateCalculator(specID: "AbsLymphocyteCnt")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsLymphocyteCnt"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Absolute Eosinophil Count — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAbsEoCountIntent: AppIntent {
    static let title: LocalizedStringResource = "Absolute Eosinophil Count"
    static let description = IntentDescription(
        "Computes Absolute Eosinophil Count from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AbsEoCount
    @Parameter(title: "WBC (×10⁹/L)")
    var wbc: Double

    @Parameter(title: "Eosinophils (%)")
    var eos: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "wbc": String(wbc),
            "eos": String(eos),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AbsEoCount", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsEoCount"))
            await IntentDonations.donateCalculator(specID: "AbsEoCount")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsEoCount"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Absolute Reticulocyte Count — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAbsReticCntIntent: AppIntent {
    static let title: LocalizedStringResource = "Absolute Reticulocyte Count"
    static let description = IntentDescription(
        "Computes Absolute Reticulocyte Count from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AbsReticCnt
    @Parameter(title: "Reticulocyte percentage (%)")
    var retic: Double

    @Parameter(title: "Hematocrit (%)")
    var hct: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "retic": String(retic),
            "hct": String(hct),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AbsReticCnt", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsReticCnt"))
            await IntentDonations.donateCalculator(specID: "AbsReticCnt")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AbsReticCnt"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Serum–Ascites Albumin Gradient (SAAG) — one of the bundled native calculators (Hepatic).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAscitesAlbGradientIntent: AppIntent {
    static let title: LocalizedStringResource = "Serum–Ascites Albumin Gradient (SAAG)"
    static let description = IntentDescription(
        "Computes Serum–Ascites Albumin Gradient (SAAG) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AscitesAlbGradient
    @Parameter(title: "Serum albumin (g/dL)")
    var serum: Double

    @Parameter(title: "Ascites albumin (g/dL)")
    var ascites: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "serum": String(serum),
            "ascites": String(ascites),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AscitesAlbGradient", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AscitesAlbGradient"))
            await IntentDonations.donateCalculator(specID: "AscitesAlbGradient")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AscitesAlbGradient"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Alveolar–Arterial (A-a) Gradient — one of the bundled native calculators (Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAAGradientIntent: AppIntent {
    static let title: LocalizedStringResource = "Alveolar–Arterial (A-a) Gradient"
    static let description = IntentDescription(
        "Computes Alveolar–Arterial (A-a) Gradient from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AAGradient
    @Parameter(title: "Age (years)")
    var age: Double

    @Parameter(title: "Patient temperature (°C)")
    var temp: Double

    @Parameter(title: "Elevation (m)")
    var elevation: Double

    @Parameter(title: "FiO₂ (%)")
    var fio2: Double

    @Parameter(title: "PaCO₂ (mmHg)")
    var paco2: Double

    @Parameter(title: "Respiratory quotient")
    var rq: Double

    @Parameter(title: "PaO₂ (mmHg)")
    var pao2: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "age": String(age),
            "temp": String(temp),
            "elevation": String(elevation),
            "fio2": String(fio2),
            "paco2": String(paco2),
            "rq": String(rq),
            "pao2": String(pao2),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AAGradient", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AAGradient"))
            await IntentDonations.donateCalculator(specID: "AAGradient")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AAGradient"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Anion Gap Delta-Delta Gradient — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAnionGapDeltaGradientIntent: AppIntent {
    static let title: LocalizedStringResource = "Anion Gap Delta-Delta Gradient"
    static let description = IntentDescription(
        "Computes Anion Gap Delta-Delta Gradient from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AnionGapDeltaGradient
    @Parameter(title: "Sodium (mmol/L)")
    var na: Double

    @Parameter(title: "Chloride (mmol/L)")
    var cl: Double

    @Parameter(title: "Bicarbonate (mmol/L)")
    var hco3: Double

    @Parameter(title: "Baseline (normal) anion gap (mmol/L)")
    var baseline: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "na": String(na),
            "cl": String(cl),
            "hco3": String(hco3),
            "baseline": String(baseline),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AnionGapDeltaGradient", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGapDeltaGradient"))
            await IntentDonations.donateCalculator(specID: "AnionGapDeltaGradient")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AnionGapDeltaGradient"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWaterDeficitAgeSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age / sex group"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcWaterDeficitAgeSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Child"),
        .option1: DisplayRepresentation(title: "Adult Male"),
        .option2: DisplayRepresentation(title: "Elderly Male"),
        .option3: DisplayRepresentation(title: "Adult Female"),
        .option4: DisplayRepresentation(title: "Elderly Female")
    ]
}

/// Water Deficit (Hypernatremia) — one of the bundled native calculators (Fluids).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWaterDeficitIntent: AppIntent {
    static let title: LocalizedStringResource = "Water Deficit (Hypernatremia)"
    static let description = IntentDescription(
        "Computes Water Deficit (Hypernatremia) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WaterDeficit
    @Parameter(title: "Age / sex group")
    var ageSex: CalcWaterDeficitAgeSexOptions

    @Parameter(title: "Normal weight (kg)")
    var weight: Double

    @Parameter(title: "Serum sodium (mmol/L)")
    var naNow: Double

    @Parameter(title: "Desired sodium (mmol/L)")
    var naWant: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "ageSex": ageSex.rawValue,
            "weight": String(weight),
            "naNow": String(naNow),
            "naWant": String(naWant),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WaterDeficit", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WaterDeficit"))
            await IntentDonations.donateCalculator(specID: "WaterDeficit")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WaterDeficit"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcIdealBodyWgtSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcIdealBodyWgtSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Male"),
        .option1: DisplayRepresentation(title: "Female")
    ]
}

/// Ideal Body Weight — one of the bundled native calculators (Other).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcIdealBodyWgtIntent: AppIntent {
    static let title: LocalizedStringResource = "Ideal Body Weight"
    static let description = IntentDescription(
        "Computes Ideal Body Weight from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: IdealBodyWgt
    @Parameter(title: "Sex")
    var sex: CalcIdealBodyWgtSexOptions

    @Parameter(title: "Height (cm)")
    var height: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "sex": sex.rawValue,
            "height": String(height),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "IdealBodyWgt", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "IdealBodyWgt"))
            await IntentDonations.donateCalculator(specID: "IdealBodyWgt")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "IdealBodyWgt"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Body Mass Index — one of the bundled native calculators (Other).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBodyMassIndexIntent: AppIntent {
    static let title: LocalizedStringResource = "Body Mass Index"
    static let description = IntentDescription(
        "Computes Body Mass Index from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BodyMassIndex
    @Parameter(title: "Weight (kg)")
    var weight: Double

    @Parameter(title: "Height (cm)")
    var height: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "weight": String(weight),
            "height": String(height),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BodyMassIndex", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndex"))
            await IntentDonations.donateCalculator(specID: "BodyMassIndex")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndex"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Mean Arterial Pressure — one of the bundled native calculators (Cardiac).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMeanArterialPressureIntent: AppIntent {
    static let title: LocalizedStringResource = "Mean Arterial Pressure"
    static let description = IntentDescription(
        "Computes Mean Arterial Pressure from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MeanArterialPressure
    @Parameter(title: "Systolic BP (mmHg)")
    var sbp: Double

    @Parameter(title: "Diastolic BP (mmHg)")
    var dbp: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "sbp": String(sbp),
            "dbp": String(dbp),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MeanArterialPressure", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MeanArterialPressure"))
            await IntentDonations.donateCalculator(specID: "MeanArterialPressure")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MeanArterialPressure"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Shock Index — one of the bundled native calculators (Cardiac).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcShockIndexIntent: AppIntent {
    static let title: LocalizedStringResource = "Shock Index"
    static let description = IntentDescription(
        "Computes Shock Index from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ShockIndex
    @Parameter(title: "Heart rate (/min)")
    var hr: Double

    @Parameter(title: "Systolic BP (mmHg)")
    var sbp: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "hr": String(hr),
            "sbp": String(sbp),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ShockIndex", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ShockIndex"))
            await IntentDonations.donateCalculator(specID: "ShockIndex")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ShockIndex"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Winter's Formula for Expected PCO2 — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWinterFormulaIntent: AppIntent {
    static let title: LocalizedStringResource = "Winter's Formula for Expected PCO2"
    static let description = IntentDescription(
        "Computes Winter's Formula for Expected PCO2 from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WinterFormula
    @Parameter(title: "HCO3 (mEq/L)")
    var hco3: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "hco3": String(hco3),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WinterFormula", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WinterFormula"))
            await IntentDonations.donateCalculator(specID: "WinterFormula")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WinterFormula"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Transferrin Saturation — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTransferrinIntent: AppIntent {
    static let title: LocalizedStringResource = "Transferrin Saturation"
    static let description = IntentDescription(
        "Computes Transferrin Saturation from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Transferrin
    @Parameter(title: "Serum iron (Fe) (mcg/dL)")
    var fe: Double

    @Parameter(title: "TIBC (mcg/dL)")
    var tibc: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "fe": String(fe),
            "tibc": String(tibc),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Transferrin", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Transferrin"))
            await IntentDonations.donateCalculator(specID: "Transferrin")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Transferrin"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Reticulocyte Production Index — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcReticProdIndexIntent: AppIntent {
    static let title: LocalizedStringResource = "Reticulocyte Production Index"
    static let description = IntentDescription(
        "Computes Reticulocyte Production Index from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ReticProdIndex
    @Parameter(title: "Hematocrit (Hct) (%)")
    var hct: Double

    @Parameter(title: "Reticulocytes (%)")
    var retic: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "hct": String(hct),
            "retic": String(retic),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ReticProdIndex", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ReticProdIndex"))
            await IntentDonations.donateCalculator(specID: "ReticProdIndex")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ReticProdIndex"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Urea Reduction Percentage in Hemodialysis (PRU) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcUreaReducPercentIntent: AppIntent {
    static let title: LocalizedStringResource = "Urea Reduction Percentage in Hemodialysis (PRU)"
    static let description = IntentDescription(
        "Computes Urea Reduction Percentage in Hemodialysis (PRU) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: UreaReducPercent
    @Parameter(title: "Urea Pre HD (mg/dL)")
    var pre: Double

    @Parameter(title: "Urea Post HD (mg/dL)")
    var post: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "pre": String(pre),
            "post": String(post),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "UreaReducPercent", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "UreaReducPercent"))
            await IntentDonations.donateCalculator(specID: "UreaReducPercent")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "UreaReducPercent"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Very Low Density Lipoprotein (VLDL) — one of the bundled native calculators (Lipids).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcVeryLowDensityLipoproteinIntent: AppIntent {
    static let title: LocalizedStringResource = "Very Low Density Lipoprotein (VLDL)"
    static let description = IntentDescription(
        "Computes Very Low Density Lipoprotein (VLDL) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: VeryLowDensityLipoprotein
    @Parameter(title: "Triglycerides (mg/dL)")
    var tg: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "tg": String(tg),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "VeryLowDensityLipoprotein", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "VeryLowDensityLipoprotein"))
            await IntentDonations.donateCalculator(specID: "VeryLowDensityLipoprotein")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "VeryLowDensityLipoprotein"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Lean Body Weight (Male) — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLeanBodyWgtMIntent: AppIntent {
    static let title: LocalizedStringResource = "Lean Body Weight (Male)"
    static let description = IntentDescription(
        "Computes Lean Body Weight (Male) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: LeanBodyWgtM
    @Parameter(title: "Height (cm)")
    var height: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "height": String(height),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "LeanBodyWgtM", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "LeanBodyWgtM"))
            await IntentDonations.donateCalculator(specID: "LeanBodyWgtM")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "LeanBodyWgtM"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Lean Body Weight (Female) — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLeanBodyWgtFIntent: AppIntent {
    static let title: LocalizedStringResource = "Lean Body Weight (Female)"
    static let description = IntentDescription(
        "Computes Lean Body Weight (Female) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: LeanBodyWgtF
    @Parameter(title: "Height (cm)")
    var height: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "height": String(height),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "LeanBodyWgtF", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "LeanBodyWgtF"))
            await IntentDonations.donateCalculator(specID: "LeanBodyWgtF")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "LeanBodyWgtF"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Probability from Odds — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcProbOddsIntent: AppIntent {
    static let title: LocalizedStringResource = "Probability from Odds"
    static let description = IntentDescription(
        "Computes Probability from Odds from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ProbOdds
    @Parameter(title: "Odds (ratio)")
    var odds: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "odds": String(odds),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ProbOdds", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ProbOdds"))
            await IntentDonations.donateCalculator(specID: "ProbOdds")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ProbOdds"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Positive Predictive Value from Raw Data — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPosPredValueDataIntent: AppIntent {
    static let title: LocalizedStringResource = "Positive Predictive Value from Raw Data"
    static let description = IntentDescription(
        "Computes Positive Predictive Value from Raw Data from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PosPredValueData
    @Parameter(title: "True Pos (#)")
    var tp: Double

    @Parameter(title: "False Pos (#)")
    var fp: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "tp": String(tp),
            "fp": String(fp),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PosPredValueData", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PosPredValueData"))
            await IntentDonations.donateCalculator(specID: "PosPredValueData")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PosPredValueData"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Negative Predictive Value from Raw Data — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcNegPredValueDataIntent: AppIntent {
    static let title: LocalizedStringResource = "Negative Predictive Value from Raw Data"
    static let description = IntentDescription(
        "Computes Negative Predictive Value from Raw Data from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: NegPredValueData
    @Parameter(title: "True Neg (#)")
    var tn: Double

    @Parameter(title: "False Neg (#)")
    var fn: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "tn": String(tn),
            "fn": String(fn),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "NegPredValueData", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "NegPredValueData"))
            await IntentDonations.donateCalculator(specID: "NegPredValueData")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "NegPredValueData"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcTemperatureFromOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcTemperatureFromOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "degC"),
        .option1: DisplayRepresentation(title: "degF")
    ]
}

enum CalcTemperatureToOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcTemperatureToOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "degC"),
        .option1: DisplayRepresentation(title: "degF")
    ]
}

/// Temperature Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTemperatureIntent: AppIntent {
    static let title: LocalizedStringResource = "Temperature Unit Conversions"
    static let description = IntentDescription(
        "Computes Temperature Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Temperature
    @Parameter(title: "Value")
    var value: Double

    @Parameter(title: "From")
    var from: CalcTemperatureFromOptions

    @Parameter(title: "To")
    var to: CalcTemperatureToOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "value": String(value),
            "from": from.rawValue,
            "to": to.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Temperature", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Temperature"))
            await IntentDonations.donateCalculator(specID: "Temperature")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Temperature"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWeightFromOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcWeightFromOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kilogram"),
        .option1: DisplayRepresentation(title: "gram"),
        .option2: DisplayRepresentation(title: "milligram"),
        .option3: DisplayRepresentation(title: "microgram"),
        .option4: DisplayRepresentation(title: "nanogram")
    ]
}

enum CalcWeightToOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcWeightToOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kilogram"),
        .option1: DisplayRepresentation(title: "gram"),
        .option2: DisplayRepresentation(title: "milligram"),
        .option3: DisplayRepresentation(title: "microgram"),
        .option4: DisplayRepresentation(title: "nanogram")
    ]
}

/// Weight Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWeightIntent: AppIntent {
    static let title: LocalizedStringResource = "Weight Unit Conversions"
    static let description = IntentDescription(
        "Computes Weight Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Weight
    @Parameter(title: "Value")
    var value: Double

    @Parameter(title: "From")
    var from: CalcWeightFromOptions

    @Parameter(title: "To")
    var to: CalcWeightToOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "value": String(value),
            "from": from.rawValue,
            "to": to.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Weight", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Weight"))
            await IntentDonations.donateCalculator(specID: "Weight")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Weight"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcVolumeFromOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcVolumeFromOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "litre"),
        .option1: DisplayRepresentation(title: "millilitre"),
        .option2: DisplayRepresentation(title: "microlitre"),
        .option3: DisplayRepresentation(title: "fluid ounce (US)"),
        .option4: DisplayRepresentation(title: "gallon (US, liquid)")
    ]
}

enum CalcVolumeToOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcVolumeToOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "litre"),
        .option1: DisplayRepresentation(title: "millilitre"),
        .option2: DisplayRepresentation(title: "microlitre"),
        .option3: DisplayRepresentation(title: "fluid ounce (US)"),
        .option4: DisplayRepresentation(title: "gallon (US, liquid)")
    ]
}

/// Volume Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcVolumeIntent: AppIntent {
    static let title: LocalizedStringResource = "Volume Unit Conversions"
    static let description = IntentDescription(
        "Computes Volume Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Volume
    @Parameter(title: "Value")
    var value: Double

    @Parameter(title: "From")
    var from: CalcVolumeFromOptions

    @Parameter(title: "To")
    var to: CalcVolumeToOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "value": String(value),
            "from": from.rawValue,
            "to": to.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Volume", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Volume"))
            await IntentDonations.donateCalculator(specID: "Volume")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Volume"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBloodPressurePercent2017Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercent2017Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBloodPressurePercent2017Height_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcBloodPressurePercent2017Height_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcBloodPressurePercent2017Systolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic BP unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcBloodPressurePercent2017Systolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "cmH2O"),
        .option2: DisplayRepresentation(title: "mm/Hg"),
        .option3: DisplayRepresentation(title: "mmHg"),
        .option4: DisplayRepresentation(title: "mm[Hg]"),
        .option5: DisplayRepresentation(title: "torr")
    ]
}

enum CalcBloodPressurePercent2017Diastolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Diastolic BP unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcBloodPressurePercent2017Diastolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "cmH2O"),
        .option2: DisplayRepresentation(title: "mm/Hg"),
        .option3: DisplayRepresentation(title: "mmHg"),
        .option4: DisplayRepresentation(title: "mm[Hg]"),
        .option5: DisplayRepresentation(title: "torr")
    ]
}

enum CalcBloodPressurePercent2017SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercent2017SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

/// Blood pressure percentiles, 0 to 17 years (2017 standard) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBloodPressurePercent2017Intent: AppIntent {
    static let title: LocalizedStringResource = "Blood pressure percentiles, 0 to 17 years (2017 standard)"
    static let description = IntentDescription(
        "Computes Blood pressure percentiles, 0 to 17 years (2017 standard) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BloodPressurePercent2017
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcBloodPressurePercent2017Age_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcBloodPressurePercent2017Height_unitOptions

    @Parameter(title: "Systolic BP")
    var Systolic_BP: Double

    @Parameter(title: "Systolic BP unit")
    var Systolic_BP_unit: CalcBloodPressurePercent2017Systolic_BP_unitOptions

    @Parameter(title: "Diastolic BP")
    var Diastolic_BP: Double

    @Parameter(title: "Diastolic BP unit")
    var Diastolic_BP_unit: CalcBloodPressurePercent2017Diastolic_BP_unitOptions

    @Parameter(title: "Sex")
    var Sex: CalcBloodPressurePercent2017SexOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Systolic_BP": String(Systolic_BP),
            "Systolic_BP_unit": Systolic_BP_unit.rawValue,
            "Diastolic_BP": String(Diastolic_BP),
            "Diastolic_BP_unit": Diastolic_BP_unit.rawValue,
            "Sex": Sex.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BloodPressurePercent2017", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercent2017"))
            await IntentDonations.donateCalculator(specID: "BloodPressurePercent2017")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercent2017"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcNewbornhyperbili2022Bilirubin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total bilirubin level unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022Bilirubin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "micromol/L")
    ]
}

enum CalcNewbornhyperbili2022Postnatal_Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Newborn's age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022Postnatal_Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "hr"),
        .option1: DisplayRepresentation(title: "day")
    ]
}

enum CalcNewbornhyperbili2022InstabilityOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Clinical instability within 24 hours?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022InstabilityOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcNewbornhyperbili2022SepsisOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Concern for sepsis?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022SepsisOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcNewbornhyperbili2022HemolyticOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hemolytic condition?"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022HemolyticOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No"),
        .option2: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcNewbornhyperbili2022HypoalbOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum albumin less than 3.0 g/dL?"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNewbornhyperbili2022HypoalbOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No"),
        .option2: DisplayRepresentation(title: "Unknown")
    ]
}

/// Newborn Hyperbilirubinemia — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcNewbornhyperbili2022Intent: AppIntent {
    static let title: LocalizedStringResource = "Newborn Hyperbilirubinemia"
    static let description = IntentDescription(
        "Computes Newborn Hyperbilirubinemia from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: newbornhyperbili2022
    @Parameter(title: "Total bilirubin level")
    var Bilirubin: Double

    @Parameter(title: "Total bilirubin level unit")
    var Bilirubin_unit: CalcNewbornhyperbili2022Bilirubin_unitOptions

    @Parameter(title: "Newborn's age")
    var Postnatal_Age: Double

    @Parameter(title: "Newborn's age unit")
    var Postnatal_Age_unit: CalcNewbornhyperbili2022Postnatal_Age_unitOptions

    @Parameter(title: "Gestational age (weeks completed)")
    var Weeks_Gestation: Double

    @Parameter(title: "Clinical instability within 24 hours?")
    var instability: CalcNewbornhyperbili2022InstabilityOptions

    @Parameter(title: "Concern for sepsis?")
    var sepsis: CalcNewbornhyperbili2022SepsisOptions

    @Parameter(title: "Hemolytic condition?")
    var hemolytic: CalcNewbornhyperbili2022HemolyticOptions

    @Parameter(title: "Serum albumin less than 3.0 g/dL?")
    var hypoalb: CalcNewbornhyperbili2022HypoalbOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Bilirubin": String(Bilirubin),
            "Bilirubin_unit": Bilirubin_unit.rawValue,
            "Postnatal_Age": String(Postnatal_Age),
            "Postnatal_Age_unit": Postnatal_Age_unit.rawValue,
            "Weeks_Gestation": String(Weeks_Gestation),
            "instability": instability.rawValue,
            "sepsis": sepsis.rawValue,
            "hemolytic": hemolytic.rawValue,
            "hypoalb": hypoalb.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "newbornhyperbili2022", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "newbornhyperbili2022"))
            await IntentDonations.donateCalculator(specID: "newbornhyperbili2022")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "newbornhyperbili2022"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAnthraxScreeningB1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Are there any non-headache neurologic symptoms?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAnthraxScreeningB1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcAnthraxScreeningB3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Is there fever, chills or cough present?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAnthraxScreeningB3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcAnthraxScreeningB4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Is there any of these: dyspnea, nausea, vomiting, abnormal lung exam"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAnthraxScreeningB4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcAnthraxScreeningB5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Is there any rhinorrhea or sore throat?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAnthraxScreeningB5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

/// Anthrax Screening for Exposed Patients TreeCalc<sup>®</sup> — one of the bundled native calculators (Decision Support).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAnthraxScreeningIntent: AppIntent {
    static let title: LocalizedStringResource = "Anthrax Screening for Exposed Patients TreeCalc<sup>®</sup>"
    static let description = IntentDescription(
        "Computes Anthrax Screening for Exposed Patients TreeCalc<sup>®</sup> from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AnthraxScreening
    @Parameter(title: "Are there any non-headache neurologic symptoms?")
    var b1: CalcAnthraxScreeningB1Options

    @Parameter(title: "Is there fever, chills or cough present?")
    var b3: CalcAnthraxScreeningB3Options

    @Parameter(title: "Is there any of these: dyspnea, nausea, vomiting, abnormal lung exam")
    var b4: CalcAnthraxScreeningB4Options

    @Parameter(title: "Is there any rhinorrhea or sore throat?")
    var b5: CalcAnthraxScreeningB5Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "b1": b1.rawValue,
            "b3": b3.rawValue,
            "b4": b4.rawValue,
            "b5": b5.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AnthraxScreening", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AnthraxScreening"))
            await IntentDonations.donateCalculator(specID: "AnthraxScreening")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AnthraxScreening"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcArterialBloodGasB1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Click pCO2 (mmHg) in arterial blood"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcArterialBloodGasB1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<35"),
        .option1: DisplayRepresentation(title: "35-45"),
        .option2: DisplayRepresentation(title: ">45")
    ]
}

enum CalcArterialBloodGasB2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Indicate the pH from the ABG"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcArterialBloodGasB2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<7.4"),
        .option1: DisplayRepresentation(title: ">7.4")
    ]
}

enum CalcArterialBloodGasB3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Indicate the pH from the ABG"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcArterialBloodGasB3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<7.4"),
        .option1: DisplayRepresentation(title: "Normal"),
        .option2: DisplayRepresentation(title: ">7.4")
    ]
}

enum CalcArterialBloodGasB4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Indicate the pH from the ABG"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcArterialBloodGasB4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<7.4"),
        .option1: DisplayRepresentation(title: ">7.4")
    ]
}

/// Arterial Blood Gas Interpretation TreeCalc<sup>®</sup> — one of the bundled native calculators (Decision Support).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcArterialBloodGasIntent: AppIntent {
    static let title: LocalizedStringResource = "Arterial Blood Gas Interpretation TreeCalc<sup>®</sup>"
    static let description = IntentDescription(
        "Computes Arterial Blood Gas Interpretation TreeCalc<sup>®</sup> from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ArterialBloodGas
    @Parameter(title: "Click pCO2 (mmHg) in arterial blood")
    var b1: CalcArterialBloodGasB1Options

    @Parameter(title: "Indicate the pH from the ABG")
    var b2: CalcArterialBloodGasB2Options

    @Parameter(title: "Indicate the pH from the ABG")
    var b3: CalcArterialBloodGasB3Options

    @Parameter(title: "Indicate the pH from the ABG")
    var b4: CalcArterialBloodGasB4Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "b1": b1.rawValue,
            "b2": b2.rawValue,
            "b3": b3.rawValue,
            "b4": b4.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ArterialBloodGas", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ArterialBloodGas"))
            await IntentDonations.donateCalculator(specID: "ArterialBloodGas")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ArterialBloodGas"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBarrettProgRiskB1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Length of Barrett lesion"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBarrettProgRiskB1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<6 cm"),
        .option1: DisplayRepresentation(title: "≥6 cm")
    ]
}

enum CalcBarrettProgRiskB2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Dysplasia on biopsy"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBarrettProgRiskB2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "None"),
        .option1: DisplayRepresentation(title: "Low grade"),
        .option2: DisplayRepresentation(title: "High grade unifocal")
    ]
}

enum CalcBarrettProgRiskB6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Dysplasia on biopsy"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBarrettProgRiskB6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "None"),
        .option1: DisplayRepresentation(title: "Low grade"),
        .option2: DisplayRepresentation(title: "High grade unifocal")
    ]
}

/// Barrett Esophagus Progression Risk TreeCalc<sup>®</sup> — one of the bundled native calculators (Decision Support).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBarrettProgRiskIntent: AppIntent {
    static let title: LocalizedStringResource = "Barrett Esophagus Progression Risk TreeCalc<sup>®</sup>"
    static let description = IntentDescription(
        "Computes Barrett Esophagus Progression Risk TreeCalc<sup>®</sup> from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BarrettProgRisk
    @Parameter(title: "Length of Barrett lesion")
    var b1: CalcBarrettProgRiskB1Options

    @Parameter(title: "Dysplasia on biopsy")
    var b2: CalcBarrettProgRiskB2Options

    @Parameter(title: "Dysplasia on biopsy")
    var b6: CalcBarrettProgRiskB6Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "b1": b1.rawValue,
            "b2": b2.rawValue,
            "b6": b6.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BarrettProgRisk", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BarrettProgRisk"))
            await IntentDonations.donateCalculator(specID: "BarrettProgRisk")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BarrettProgRisk"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSmallPoxB1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Febrile prodrome occuring, occuring 1-4 days before rash onset; fever ≥101 degrees F and at least one of the following: prostration, headache, backache, chills, vomiting or severe abdominal pain"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSmallPoxB1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcSmallPoxB3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Classic Smallpox lesions AND lesions in the same state of development"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSmallPoxB3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcSmallPoxB5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Classic Smallpox lesions OR lesions in the same state of development"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSmallPoxB5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcSmallPoxB7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Number of these minor criteria present: 1) Centrifugal distribution: greatest concentration of lesions on face and distal extremities. 2) First lesions on the oral mucosa/palate, face or forearms 3) Patient toxic or moribund. 4)Slow evolution: lesions evolve from macules to papules to pustules over days (each stage lasts 1-2 days.) 5) Lesions on palms and soles."

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSmallPoxB7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "4 or more Minor Criteria"),
        .option1: DisplayRepresentation(title: "Less than 4 Minor Criteria")
    ]
}

/// Smallpox Risk Assessment  (CDC version 1.0, 2002) TreeCalc<sup>®</sup> — one of the bundled native calculators (Decision Support).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSmallPoxIntent: AppIntent {
    static let title: LocalizedStringResource = "Smallpox Risk Assessment  (CDC version 1.0, 2002) TreeCalc<sup>®</sup>"
    static let description = IntentDescription(
        "Computes Smallpox Risk Assessment  (CDC version 1.0, 2002) TreeCalc<sup>®</sup> from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SmallPox
    @Parameter(title: "Febrile prodrome occuring, occuring 1-4 days before rash onset; fever ≥101 degrees F and at least one of the following: prostration, headache, backache, chills, vomiting or severe abdominal pain")
    var b1: CalcSmallPoxB1Options

    @Parameter(title: "Classic Smallpox lesions AND lesions in the same state of development")
    var b3: CalcSmallPoxB3Options

    @Parameter(title: "Classic Smallpox lesions OR lesions in the same state of development")
    var b5: CalcSmallPoxB5Options

    @Parameter(title: "Number of these minor criteria present: 1) Centrifugal distribution: greatest concentration of lesions on face and distal extremities. 2) First lesions on the oral mucosa/palate, face or forearms 3) Patient toxic or moribund. 4)Slow evolution: lesions evolve from macules to papules to pustules over days (each stage lasts 1-2 days.) 5) Lesions on palms and soles.")
    var b7: CalcSmallPoxB7Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "b1": b1.rawValue,
            "b3": b3.rawValue,
            "b5": b5.rawValue,
            "b7": b7.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SmallPox", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SmallPox"))
            await IntentDonations.donateCalculator(specID: "SmallPox")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SmallPox"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBasicFrom_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31
    case option32
    case option33
    case option34
    case option35
    case option36
    case option37
    case option38
    case option39
    case option40
    case option41
    case option42
    case option43
    case option44
    case option45
    case option46
    case option47
    case option48
    case option49
    case option50
    case option51
    case option52
    case option53
    case option54
    case option55
    case option56
    case option57
    case option58
    case option59
    case option60
    case option61
    case option62
    case option63
    case option64
    case option65
    case option66
    case option67
    case option68
    case option69
    case option70
    case option71
    case option72
    case option73
    case option74
    case option75
    case option76
    case option77
    case option78
    case option79
    case option80
    case option81
    case option82
    case option83
    case option84
    case option85
    case option86
    case option87
    case option88
    case option89
    case option90
    case option91
    case option92
    case option93
    case option94
    case option95
    case option96
    case option97
    case option98
    case option99
    case option100
    case option101
    case option102
    case option103
    case option104
    case option105
    case option106
    case option107
    case option108
    case option109
    case option110
    case option111
    case option112
    case option113
    case option114
    case option115
    case option116
    case option117
    case option118
    case option119
    case option120
    case option121
    case option122
    case option123
    case option124
    case option125
    case option126
    case option127
    case option128
    case option129
    case option130
    case option131
    case option132
    case option133
    case option134
    case option135
    case option136
    case option137
    case option138
    case option139
    case option140
    case option141
    case option142
    case option143
    case option144
    case option145
    case option146

    static let caseDisplayRepresentations: [CalcBasicFrom_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "#"),
        .option1: DisplayRepresentation(title: "$"),
        .option2: DisplayRepresentation(title: "%O2"),
        .option3: DisplayRepresentation(title: "%"),
        .option4: DisplayRepresentation(title: "/mm^3"),
        .option5: DisplayRepresentation(title: "10^12/L"),
        .option6: DisplayRepresentation(title: "10^3/microL"),
        .option7: DisplayRepresentation(title: "10^3/mm^3"),
        .option8: DisplayRepresentation(title: "10^9/L"),
        .option9: DisplayRepresentation(title: "atm"),
        .option10: DisplayRepresentation(title: "bar"),
        .option11: DisplayRepresentation(title: "beats/min"),
        .option12: DisplayRepresentation(title: "bpm"),
        .option13: DisplayRepresentation(title: "breaths/min"),
        .option14: DisplayRepresentation(title: "centimeters"),
        .option15: DisplayRepresentation(title: "cents"),
        .option16: DisplayRepresentation(title: "cmH2O"),
        .option17: DisplayRepresentation(title: "cmHg"),
        .option18: DisplayRepresentation(title: "cm^2"),
        .option19: DisplayRepresentation(title: "cm"),
        .option20: DisplayRepresentation(title: "days"),
        .option21: DisplayRepresentation(title: "degC"),
        .option22: DisplayRepresentation(title: "degF"),
        .option23: DisplayRepresentation(title: "dyn-sec-cm-5"),
        .option24: DisplayRepresentation(title: "eq"),
        .option25: DisplayRepresentation(title: "fL"),
        .option26: DisplayRepresentation(title: "fractionO2"),
        .option27: DisplayRepresentation(title: "fraction"),
        .option28: DisplayRepresentation(title: "ftH2O"),
        .option29: DisplayRepresentation(title: "ft"),
        .option30: DisplayRepresentation(title: "g/dL_Alb"),
        .option31: DisplayRepresentation(title: "g/dL"),
        .option32: DisplayRepresentation(title: "g/L_Alb"),
        .option33: DisplayRepresentation(title: "gallon"),
        .option34: DisplayRepresentation(title: "gm/day"),
        .option35: DisplayRepresentation(title: "gm/day"),
        .option36: DisplayRepresentation(title: "gm/dL"),
        .option37: DisplayRepresentation(title: "gm/kg/day"),
        .option38: DisplayRepresentation(title: "gm/kg"),
        .option39: DisplayRepresentation(title: "gm/L"),
        .option40: DisplayRepresentation(title: "gm/sqcm"),
        .option41: DisplayRepresentation(title: "gm_BUN"),
        .option42: DisplayRepresentation(title: "gm"),
        .option43: DisplayRepresentation(title: "hrs"),
        .option44: DisplayRepresentation(title: "hr"),
        .option45: DisplayRepresentation(title: "inches"),
        .option46: DisplayRepresentation(title: "index"),
        .option47: DisplayRepresentation(title: "inH2O"),
        .option48: DisplayRepresentation(title: "inHg"),
        .option49: DisplayRepresentation(title: "in"),
        .option50: DisplayRepresentation(title: "IU/L"),
        .option51: DisplayRepresentation(title: "kcal/day"),
        .option52: DisplayRepresentation(title: "kg"),
        .option53: DisplayRepresentation(title: "kilograms"),
        .option54: DisplayRepresentation(title: "km/hr"),
        .option55: DisplayRepresentation(title: "km/sec"),
        .option56: DisplayRepresentation(title: "knots"),
        .option57: DisplayRepresentation(title: "kPa"),
        .option58: DisplayRepresentation(title: "L/min"),
        .option59: DisplayRepresentation(title: "L/sec"),
        .option60: DisplayRepresentation(title: "lb"),
        .option61: DisplayRepresentation(title: "Liter"),
        .option62: DisplayRepresentation(title: "litresO2"),
        .option63: DisplayRepresentation(title: "L"),
        .option64: DisplayRepresentation(title: "m/sec"),
        .option65: DisplayRepresentation(title: "mbar"),
        .option66: DisplayRepresentation(title: "mcg/dL"),
        .option67: DisplayRepresentation(title: "mcg/kg"),
        .option68: DisplayRepresentation(title: "mcgm/mL"),
        .option69: DisplayRepresentation(title: "mcmol/L_Bili"),
        .option70: DisplayRepresentation(title: "mcmol/L_Cr"),
        .option71: DisplayRepresentation(title: "mEq/L/hr"),
        .option72: DisplayRepresentation(title: "mEq/L_Na"),
        .option73: DisplayRepresentation(title: "meq/L"),
        .option74: DisplayRepresentation(title: "mEq/L"),
        .option75: DisplayRepresentation(title: "mEq"),
        .option76: DisplayRepresentation(title: "mg%_Bili"),
        .option77: DisplayRepresentation(title: "mg%_Cr"),
        .option78: DisplayRepresentation(title: "mg%"),
        .option79: DisplayRepresentation(title: "mg/day"),
        .option80: DisplayRepresentation(title: "mg/dL_Bili"),
        .option81: DisplayRepresentation(title: "mg/dL_BUN"),
        .option82: DisplayRepresentation(title: "mg/dL_Ca"),
        .option83: DisplayRepresentation(title: "mg/dL_Chol"),
        .option84: DisplayRepresentation(title: "mg/dL_Cr"),
        .option85: DisplayRepresentation(title: "mg/dL_Glu"),
        .option86: DisplayRepresentation(title: "mg/dL_HDL"),
        .option87: DisplayRepresentation(title: "mg/dL"),
        .option88: DisplayRepresentation(title: "mg/kg"),
        .option89: DisplayRepresentation(title: "mg/mL"),
        .option90: DisplayRepresentation(title: "mg"),
        .option91: DisplayRepresentation(title: "micm"),
        .option92: DisplayRepresentation(title: "miles/hr"),
        .option93: DisplayRepresentation(title: "miles/sec"),
        .option94: DisplayRepresentation(title: "million/mm^3"),
        .option95: DisplayRepresentation(title: "mins"),
        .option96: DisplayRepresentation(title: "min"),
        .option97: DisplayRepresentation(title: "mIU/mL"),
        .option98: DisplayRepresentation(title: "mL/dL"),
        .option99: DisplayRepresentation(title: "mL/hr"),
        .option100: DisplayRepresentation(title: "mL/L"),
        .option101: DisplayRepresentation(title: "mL/min"),
        .option102: DisplayRepresentation(title: "mL/sec"),
        .option103: DisplayRepresentation(title: "mL/sqm"),
        .option104: DisplayRepresentation(title: "mL"),
        .option105: DisplayRepresentation(title: "mm/hr"),
        .option106: DisplayRepresentation(title: "mmHg"),
        .option107: DisplayRepresentation(title: "mmol/L_BUN"),
        .option108: DisplayRepresentation(title: "mmol/L_Ca"),
        .option109: DisplayRepresentation(title: "mmol/L_Chol"),
        .option110: DisplayRepresentation(title: "mmol/L_Glu"),
        .option111: DisplayRepresentation(title: "mmol/L_HDL"),
        .option112: DisplayRepresentation(title: "mmol/L_Na"),
        .option113: DisplayRepresentation(title: "mmol/L"),
        .option114: DisplayRepresentation(title: "mmol_BUN"),
        .option115: DisplayRepresentation(title: "mm"),
        .option116: DisplayRepresentation(title: "months"),
        .option117: DisplayRepresentation(title: "mOsm/dL"),
        .option118: DisplayRepresentation(title: "mOsm/kg"),
        .option119: DisplayRepresentation(title: "mo"),
        .option120: DisplayRepresentation(title: "m"),
        .option121: DisplayRepresentation(title: "ng/kg/min"),
        .option122: DisplayRepresentation(title: "ng/mL"),
        .option123: DisplayRepresentation(title: "nm"),
        .option124: DisplayRepresentation(title: "none"),
        .option125: DisplayRepresentation(title: "number"),
        .option126: DisplayRepresentation(title: "Pascal"),
        .option127: DisplayRepresentation(title: "pg"),
        .option128: DisplayRepresentation(title: "ph"),
        .option129: DisplayRepresentation(title: "points"),
        .option130: DisplayRepresentation(title: "pounds"),
        .option131: DisplayRepresentation(title: "psi"),
        .option132: DisplayRepresentation(title: "ratio"),
        .option133: DisplayRepresentation(title: "score"),
        .option134: DisplayRepresentation(title: "secs"),
        .option135: DisplayRepresentation(title: "sec"),
        .option136: DisplayRepresentation(title: "sqcm"),
        .option137: DisplayRepresentation(title: "sqm"),
        .option138: DisplayRepresentation(title: "sqrcm"),
        .option139: DisplayRepresentation(title: "sqrm"),
        .option140: DisplayRepresentation(title: "torr"),
        .option141: DisplayRepresentation(title: "u/L"),
        .option142: DisplayRepresentation(title: "Vol%"),
        .option143: DisplayRepresentation(title: "weeks"),
        .option144: DisplayRepresentation(title: "yd"),
        .option145: DisplayRepresentation(title: "years"),
        .option146: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBasicTo_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31
    case option32
    case option33
    case option34
    case option35
    case option36
    case option37
    case option38
    case option39
    case option40
    case option41
    case option42
    case option43
    case option44
    case option45
    case option46
    case option47
    case option48
    case option49
    case option50
    case option51
    case option52
    case option53
    case option54
    case option55
    case option56
    case option57
    case option58
    case option59
    case option60
    case option61
    case option62
    case option63
    case option64
    case option65
    case option66
    case option67
    case option68
    case option69
    case option70
    case option71
    case option72
    case option73
    case option74
    case option75
    case option76
    case option77
    case option78
    case option79
    case option80
    case option81
    case option82
    case option83
    case option84
    case option85
    case option86
    case option87
    case option88
    case option89
    case option90
    case option91
    case option92
    case option93
    case option94
    case option95
    case option96
    case option97
    case option98
    case option99
    case option100
    case option101
    case option102
    case option103
    case option104
    case option105
    case option106
    case option107
    case option108
    case option109
    case option110
    case option111
    case option112
    case option113
    case option114
    case option115
    case option116
    case option117
    case option118
    case option119
    case option120
    case option121
    case option122
    case option123
    case option124
    case option125
    case option126
    case option127
    case option128
    case option129
    case option130
    case option131
    case option132
    case option133
    case option134
    case option135
    case option136
    case option137
    case option138
    case option139
    case option140
    case option141
    case option142
    case option143
    case option144
    case option145
    case option146

    static let caseDisplayRepresentations: [CalcBasicTo_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "#"),
        .option1: DisplayRepresentation(title: "$"),
        .option2: DisplayRepresentation(title: "%O2"),
        .option3: DisplayRepresentation(title: "%"),
        .option4: DisplayRepresentation(title: "/mm^3"),
        .option5: DisplayRepresentation(title: "10^12/L"),
        .option6: DisplayRepresentation(title: "10^3/microL"),
        .option7: DisplayRepresentation(title: "10^3/mm^3"),
        .option8: DisplayRepresentation(title: "10^9/L"),
        .option9: DisplayRepresentation(title: "atm"),
        .option10: DisplayRepresentation(title: "bar"),
        .option11: DisplayRepresentation(title: "beats/min"),
        .option12: DisplayRepresentation(title: "bpm"),
        .option13: DisplayRepresentation(title: "breaths/min"),
        .option14: DisplayRepresentation(title: "centimeters"),
        .option15: DisplayRepresentation(title: "cents"),
        .option16: DisplayRepresentation(title: "cmH2O"),
        .option17: DisplayRepresentation(title: "cmHg"),
        .option18: DisplayRepresentation(title: "cm^2"),
        .option19: DisplayRepresentation(title: "cm"),
        .option20: DisplayRepresentation(title: "days"),
        .option21: DisplayRepresentation(title: "degC"),
        .option22: DisplayRepresentation(title: "degF"),
        .option23: DisplayRepresentation(title: "dyn-sec-cm-5"),
        .option24: DisplayRepresentation(title: "eq"),
        .option25: DisplayRepresentation(title: "fL"),
        .option26: DisplayRepresentation(title: "fractionO2"),
        .option27: DisplayRepresentation(title: "fraction"),
        .option28: DisplayRepresentation(title: "ftH2O"),
        .option29: DisplayRepresentation(title: "ft"),
        .option30: DisplayRepresentation(title: "g/dL_Alb"),
        .option31: DisplayRepresentation(title: "g/dL"),
        .option32: DisplayRepresentation(title: "g/L_Alb"),
        .option33: DisplayRepresentation(title: "gallon"),
        .option34: DisplayRepresentation(title: "gm/day"),
        .option35: DisplayRepresentation(title: "gm/day"),
        .option36: DisplayRepresentation(title: "gm/dL"),
        .option37: DisplayRepresentation(title: "gm/kg/day"),
        .option38: DisplayRepresentation(title: "gm/kg"),
        .option39: DisplayRepresentation(title: "gm/L"),
        .option40: DisplayRepresentation(title: "gm/sqcm"),
        .option41: DisplayRepresentation(title: "gm_BUN"),
        .option42: DisplayRepresentation(title: "gm"),
        .option43: DisplayRepresentation(title: "hrs"),
        .option44: DisplayRepresentation(title: "hr"),
        .option45: DisplayRepresentation(title: "inches"),
        .option46: DisplayRepresentation(title: "index"),
        .option47: DisplayRepresentation(title: "inH2O"),
        .option48: DisplayRepresentation(title: "inHg"),
        .option49: DisplayRepresentation(title: "in"),
        .option50: DisplayRepresentation(title: "IU/L"),
        .option51: DisplayRepresentation(title: "kcal/day"),
        .option52: DisplayRepresentation(title: "kg"),
        .option53: DisplayRepresentation(title: "kilograms"),
        .option54: DisplayRepresentation(title: "km/hr"),
        .option55: DisplayRepresentation(title: "km/sec"),
        .option56: DisplayRepresentation(title: "knots"),
        .option57: DisplayRepresentation(title: "kPa"),
        .option58: DisplayRepresentation(title: "L/min"),
        .option59: DisplayRepresentation(title: "L/sec"),
        .option60: DisplayRepresentation(title: "lb"),
        .option61: DisplayRepresentation(title: "Liter"),
        .option62: DisplayRepresentation(title: "litresO2"),
        .option63: DisplayRepresentation(title: "L"),
        .option64: DisplayRepresentation(title: "m/sec"),
        .option65: DisplayRepresentation(title: "mbar"),
        .option66: DisplayRepresentation(title: "mcg/dL"),
        .option67: DisplayRepresentation(title: "mcg/kg"),
        .option68: DisplayRepresentation(title: "mcgm/mL"),
        .option69: DisplayRepresentation(title: "mcmol/L_Bili"),
        .option70: DisplayRepresentation(title: "mcmol/L_Cr"),
        .option71: DisplayRepresentation(title: "mEq/L/hr"),
        .option72: DisplayRepresentation(title: "mEq/L_Na"),
        .option73: DisplayRepresentation(title: "meq/L"),
        .option74: DisplayRepresentation(title: "mEq/L"),
        .option75: DisplayRepresentation(title: "mEq"),
        .option76: DisplayRepresentation(title: "mg%_Bili"),
        .option77: DisplayRepresentation(title: "mg%_Cr"),
        .option78: DisplayRepresentation(title: "mg%"),
        .option79: DisplayRepresentation(title: "mg/day"),
        .option80: DisplayRepresentation(title: "mg/dL_Bili"),
        .option81: DisplayRepresentation(title: "mg/dL_BUN"),
        .option82: DisplayRepresentation(title: "mg/dL_Ca"),
        .option83: DisplayRepresentation(title: "mg/dL_Chol"),
        .option84: DisplayRepresentation(title: "mg/dL_Cr"),
        .option85: DisplayRepresentation(title: "mg/dL_Glu"),
        .option86: DisplayRepresentation(title: "mg/dL_HDL"),
        .option87: DisplayRepresentation(title: "mg/dL"),
        .option88: DisplayRepresentation(title: "mg/kg"),
        .option89: DisplayRepresentation(title: "mg/mL"),
        .option90: DisplayRepresentation(title: "mg"),
        .option91: DisplayRepresentation(title: "micm"),
        .option92: DisplayRepresentation(title: "miles/hr"),
        .option93: DisplayRepresentation(title: "miles/sec"),
        .option94: DisplayRepresentation(title: "million/mm^3"),
        .option95: DisplayRepresentation(title: "mins"),
        .option96: DisplayRepresentation(title: "min"),
        .option97: DisplayRepresentation(title: "mIU/mL"),
        .option98: DisplayRepresentation(title: "mL/dL"),
        .option99: DisplayRepresentation(title: "mL/hr"),
        .option100: DisplayRepresentation(title: "mL/L"),
        .option101: DisplayRepresentation(title: "mL/min"),
        .option102: DisplayRepresentation(title: "mL/sec"),
        .option103: DisplayRepresentation(title: "mL/sqm"),
        .option104: DisplayRepresentation(title: "mL"),
        .option105: DisplayRepresentation(title: "mm/hr"),
        .option106: DisplayRepresentation(title: "mmHg"),
        .option107: DisplayRepresentation(title: "mmol/L_BUN"),
        .option108: DisplayRepresentation(title: "mmol/L_Ca"),
        .option109: DisplayRepresentation(title: "mmol/L_Chol"),
        .option110: DisplayRepresentation(title: "mmol/L_Glu"),
        .option111: DisplayRepresentation(title: "mmol/L_HDL"),
        .option112: DisplayRepresentation(title: "mmol/L_Na"),
        .option113: DisplayRepresentation(title: "mmol/L"),
        .option114: DisplayRepresentation(title: "mmol_BUN"),
        .option115: DisplayRepresentation(title: "mm"),
        .option116: DisplayRepresentation(title: "months"),
        .option117: DisplayRepresentation(title: "mOsm/dL"),
        .option118: DisplayRepresentation(title: "mOsm/kg"),
        .option119: DisplayRepresentation(title: "mo"),
        .option120: DisplayRepresentation(title: "m"),
        .option121: DisplayRepresentation(title: "ng/kg/min"),
        .option122: DisplayRepresentation(title: "ng/mL"),
        .option123: DisplayRepresentation(title: "nm"),
        .option124: DisplayRepresentation(title: "none"),
        .option125: DisplayRepresentation(title: "number"),
        .option126: DisplayRepresentation(title: "Pascal"),
        .option127: DisplayRepresentation(title: "pg"),
        .option128: DisplayRepresentation(title: "ph"),
        .option129: DisplayRepresentation(title: "points"),
        .option130: DisplayRepresentation(title: "pounds"),
        .option131: DisplayRepresentation(title: "psi"),
        .option132: DisplayRepresentation(title: "ratio"),
        .option133: DisplayRepresentation(title: "score"),
        .option134: DisplayRepresentation(title: "secs"),
        .option135: DisplayRepresentation(title: "sec"),
        .option136: DisplayRepresentation(title: "sqcm"),
        .option137: DisplayRepresentation(title: "sqm"),
        .option138: DisplayRepresentation(title: "sqrcm"),
        .option139: DisplayRepresentation(title: "sqrm"),
        .option140: DisplayRepresentation(title: "torr"),
        .option141: DisplayRepresentation(title: "u/L"),
        .option142: DisplayRepresentation(title: "Vol%"),
        .option143: DisplayRepresentation(title: "weeks"),
        .option144: DisplayRepresentation(title: "yd"),
        .option145: DisplayRepresentation(title: "years"),
        .option146: DisplayRepresentation(title: "yr")
    ]
}

/// Basic Unit Coversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBasicIntent: AppIntent {
    static let title: LocalizedStringResource = "Basic Unit Coversions"
    static let description = IntentDescription(
        "Computes Basic Unit Coversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Basic
    @Parameter(title: "Value")
    var from: Double

    @Parameter(title: "From")
    var from_unit: CalcBasicFrom_unitOptions

    @Parameter(title: "To")
    var to_unit: CalcBasicTo_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "from": String(from),
            "from_unit": from_unit.rawValue,
            "to_unit": to_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Basic", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Basic"))
            await IntentDonations.donateCalculator(specID: "Basic")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Basic"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFlowFrom_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcFlowFrom_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L/min"),
        .option1: DisplayRepresentation(title: "L/sec"),
        .option2: DisplayRepresentation(title: "mL/hr"),
        .option3: DisplayRepresentation(title: "mL/min"),
        .option4: DisplayRepresentation(title: "mL/sec")
    ]
}

enum CalcFlowTo_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcFlowTo_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L/min"),
        .option1: DisplayRepresentation(title: "L/sec"),
        .option2: DisplayRepresentation(title: "mL/hr"),
        .option3: DisplayRepresentation(title: "mL/min"),
        .option4: DisplayRepresentation(title: "mL/sec")
    ]
}

/// Flow Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFlowIntent: AppIntent {
    static let title: LocalizedStringResource = "Flow Unit Conversions"
    static let description = IntentDescription(
        "Computes Flow Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Flow
    @Parameter(title: "Value")
    var from: Double

    @Parameter(title: "From")
    var from_unit: CalcFlowFrom_unitOptions

    @Parameter(title: "To")
    var to_unit: CalcFlowTo_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "from": String(from),
            "from_unit": from_unit.rawValue,
            "to_unit": to_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Flow", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Flow"))
            await IntentDonations.donateCalculator(specID: "Flow")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Flow"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcLengthFrom_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcLengthFrom_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "centimetre"),
        .option1: DisplayRepresentation(title: "foot (US, survey)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "metre")
    ]
}

enum CalcLengthTo_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcLengthTo_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "centimetre"),
        .option1: DisplayRepresentation(title: "foot (US, survey)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "metre")
    ]
}

/// Length Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLengthIntent: AppIntent {
    static let title: LocalizedStringResource = "Length Unit Conversions"
    static let description = IntentDescription(
        "Computes Length Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Length
    @Parameter(title: "Value")
    var from: Double

    @Parameter(title: "From")
    var from_unit: CalcLengthFrom_unitOptions

    @Parameter(title: "To")
    var to_unit: CalcLengthTo_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "from": String(from),
            "from_unit": from_unit.rawValue,
            "to_unit": to_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Length", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Length"))
            await IntentDonations.donateCalculator(specID: "Length")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Length"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcOxygenFrom_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcOxygenFrom_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%O2"),
        .option1: DisplayRepresentation(title: "litresO2(nasal)")
    ]
}

enum CalcOxygenTo_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcOxygenTo_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%O2"),
        .option1: DisplayRepresentation(title: "litresO2(nasal)")
    ]
}

/// Oxygen Delivery Units Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcOxygenIntent: AppIntent {
    static let title: LocalizedStringResource = "Oxygen Delivery Units Conversions"
    static let description = IntentDescription(
        "Computes Oxygen Delivery Units Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Oxygen
    @Parameter(title: "Value")
    var from: Double

    @Parameter(title: "From")
    var from_unit: CalcOxygenFrom_unitOptions

    @Parameter(title: "To")
    var to_unit: CalcOxygenTo_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "from": String(from),
            "from_unit": from_unit.rawValue,
            "to_unit": to_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Oxygen", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Oxygen"))
            await IntentDonations.donateCalculator(specID: "Oxygen")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Oxygen"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcEnergyFrom_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "From"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31
    case option32
    case option33
    case option34
    case option35
    case option36
    case option37
    case option38
    case option39
    case option40
    case option41

    static let caseDisplayRepresentations: [CalcEnergyFrom_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "barrel oil equiv."),
        .option1: DisplayRepresentation(title: "billion electronvolt (GeV)"),
        .option2: DisplayRepresentation(title: "British thermal unit (39.2&#176;F)"),
        .option3: DisplayRepresentation(title: "British thermal unit (60&#176;C)"),
        .option4: DisplayRepresentation(title: "British thermal unit (Gas ins. act reg.)"),
        .option5: DisplayRepresentation(title: "British thermal unit (ISO/TC 12)"),
        .option6: DisplayRepresentation(title: "British thermal unit (IST)"),
        .option7: DisplayRepresentation(title: "British thermal unit (mean)"),
        .option8: DisplayRepresentation(title: "British thermal unit (thermochem.)"),
        .option9: DisplayRepresentation(title: "British thermal unit (UK gas)"),
        .option10: DisplayRepresentation(title: "calorie (15&#176;C)"),
        .option11: DisplayRepresentation(title: "calorie (20&#176;C)"),
        .option12: DisplayRepresentation(title: "calorie (4&#176;C)"),
        .option13: DisplayRepresentation(title: "calorie (IST)"),
        .option14: DisplayRepresentation(title: "calorie (mean)"),
        .option15: DisplayRepresentation(title: "calorie (thermochem.)"),
        .option16: DisplayRepresentation(title: "Celsius heat unit (15&#176;C)"),
        .option17: DisplayRepresentation(title: "Celsius heat unit"),
        .option18: DisplayRepresentation(title: "electronvolt"),
        .option19: DisplayRepresentation(title: "erg"),
        .option20: DisplayRepresentation(title: "foot-pound-force (duty)"),
        .option21: DisplayRepresentation(title: "foot-poundal"),
        .option22: DisplayRepresentation(title: "frigorie"),
        .option23: DisplayRepresentation(title: "hartree (u.a. of energy)"),
        .option24: DisplayRepresentation(title: "joule (int.)"),
        .option25: DisplayRepresentation(title: "joule"),
        .option26: DisplayRepresentation(title: "kilocalorie (therm.)"),
        .option27: DisplayRepresentation(title: "kilogram-force-metre"),
        .option28: DisplayRepresentation(title: "kiloton (TNT)"),
        .option29: DisplayRepresentation(title: "kilowatt-hour"),
        .option30: DisplayRepresentation(title: "litre-atmosphere"),
        .option31: DisplayRepresentation(title: "megaton (TNT)"),
        .option32: DisplayRepresentation(title: "pound centigrade unit (15&#176;C)"),
        .option33: DisplayRepresentation(title: "prout"),
        .option34: DisplayRepresentation(title: "Q unit"),
        .option35: DisplayRepresentation(title: "quad (quadrillion, Btu)"),
        .option36: DisplayRepresentation(title: "rydberg"),
        .option37: DisplayRepresentation(title: "therm (EEG)"),
        .option38: DisplayRepresentation(title: "therm (US)"),
        .option39: DisplayRepresentation(title: "thermie (15&#176;C)"),
        .option40: DisplayRepresentation(title: "ton coal equiv."),
        .option41: DisplayRepresentation(title: "ton oil equiv.")
    ]
}

enum CalcEnergyTo_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "To"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31
    case option32
    case option33
    case option34
    case option35
    case option36
    case option37
    case option38
    case option39
    case option40
    case option41

    static let caseDisplayRepresentations: [CalcEnergyTo_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "barrel oil equiv."),
        .option1: DisplayRepresentation(title: "billion electronvolt (GeV)"),
        .option2: DisplayRepresentation(title: "British thermal unit (39.2&#176;F)"),
        .option3: DisplayRepresentation(title: "British thermal unit (60&#176;C)"),
        .option4: DisplayRepresentation(title: "British thermal unit (Gas ins. act reg.)"),
        .option5: DisplayRepresentation(title: "British thermal unit (ISO/TC 12)"),
        .option6: DisplayRepresentation(title: "British thermal unit (IST)"),
        .option7: DisplayRepresentation(title: "British thermal unit (mean)"),
        .option8: DisplayRepresentation(title: "British thermal unit (thermochem.)"),
        .option9: DisplayRepresentation(title: "British thermal unit (UK gas)"),
        .option10: DisplayRepresentation(title: "calorie (15&#176;C)"),
        .option11: DisplayRepresentation(title: "calorie (20&#176;C)"),
        .option12: DisplayRepresentation(title: "calorie (4&#176;C)"),
        .option13: DisplayRepresentation(title: "calorie (IST)"),
        .option14: DisplayRepresentation(title: "calorie (mean)"),
        .option15: DisplayRepresentation(title: "calorie (thermochem.)"),
        .option16: DisplayRepresentation(title: "Celsius heat unit (15&#176;C)"),
        .option17: DisplayRepresentation(title: "Celsius heat unit"),
        .option18: DisplayRepresentation(title: "electronvolt"),
        .option19: DisplayRepresentation(title: "erg"),
        .option20: DisplayRepresentation(title: "foot-pound-force (duty)"),
        .option21: DisplayRepresentation(title: "foot-poundal"),
        .option22: DisplayRepresentation(title: "frigorie"),
        .option23: DisplayRepresentation(title: "hartree (u.a. of energy)"),
        .option24: DisplayRepresentation(title: "joule (int.)"),
        .option25: DisplayRepresentation(title: "joule"),
        .option26: DisplayRepresentation(title: "kilocalorie (therm.)"),
        .option27: DisplayRepresentation(title: "kilogram-force-metre"),
        .option28: DisplayRepresentation(title: "kiloton (TNT)"),
        .option29: DisplayRepresentation(title: "kilowatt-hour"),
        .option30: DisplayRepresentation(title: "litre-atmosphere"),
        .option31: DisplayRepresentation(title: "megaton (TNT)"),
        .option32: DisplayRepresentation(title: "pound centigrade unit (15&#176;C)"),
        .option33: DisplayRepresentation(title: "prout"),
        .option34: DisplayRepresentation(title: "Q unit"),
        .option35: DisplayRepresentation(title: "quad (quadrillion, Btu)"),
        .option36: DisplayRepresentation(title: "rydberg"),
        .option37: DisplayRepresentation(title: "therm (EEG)"),
        .option38: DisplayRepresentation(title: "therm (US)"),
        .option39: DisplayRepresentation(title: "thermie (15&#176;C)"),
        .option40: DisplayRepresentation(title: "ton coal equiv."),
        .option41: DisplayRepresentation(title: "ton oil equiv.")
    ]
}

/// Energy Unit Conversions — one of the bundled native calculators (Conversions).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcEnergyIntent: AppIntent {
    static let title: LocalizedStringResource = "Energy Unit Conversions"
    static let description = IntentDescription(
        "Computes Energy Unit Conversions from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Energy
    @Parameter(title: "Value")
    var from: Double

    @Parameter(title: "From")
    var from_unit: CalcEnergyFrom_unitOptions

    @Parameter(title: "To")
    var to_unit: CalcEnergyTo_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "from": String(from),
            "from_unit": from_unit.rawValue,
            "to_unit": to_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Energy", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Energy"))
            await IntentDonations.donateCalculator(specID: "Energy")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Energy"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPeldcrWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPeldcrWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

enum CalcPeldcrHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcPeldcrHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcPeldcrAlbumin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Albumin unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcPeldcrAlbumin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/L"),
        .option1: DisplayRepresentation(title: "g/dL"),
        .option2: DisplayRepresentation(title: "gm/L"),
        .option3: DisplayRepresentation(title: "gm/dL"),
        .option4: DisplayRepresentation(title: "mg/L"),
        .option5: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcPeldcrBili_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total bilirubin unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPeldcrBili_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcPeldcrCreat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPeldcrCreat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcPeldcrAday_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Assessment date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcPeldcrAday_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcPeldcrAday_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Assessment date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcPeldcrAday_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcPeldcrAday_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Assessment date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcPeldcrAday_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcPeldcrDob_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Date of birth - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcPeldcrDob_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcPeldcrDob_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Date of birth - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcPeldcrDob_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcPeldcrDob_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Date of birth - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcPeldcrDob_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcPeldcrDow_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight measurement date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcPeldcrDow_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcPeldcrDow_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight measurement date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcPeldcrDow_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcPeldcrDow_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight measurement date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcPeldcrDow_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcPeldcrDoh_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height measurement date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcPeldcrDoh_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcPeldcrDoh_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height measurement date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcPeldcrDoh_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcPeldcrDoh_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height measurement date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcPeldcrDoh_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcPeldcrDol_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Most recent lab report date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcPeldcrDol_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcPeldcrDol_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Most recent lab report date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcPeldcrDol_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcPeldcrDol_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Most recent lab report date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcPeldcrDol_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcPeldcrSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Birth sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPeldcrSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcPeldcrHDOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hemodialysis twice or >=24 hours of CVVHD in the week prior to creatinine level"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPeldcrHDOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// Pediatric End-Stage Liver Disease (PELD) Score — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPeldcrIntent: AppIntent {
    static let title: LocalizedStringResource = "Pediatric End-Stage Liver Disease (PELD) Score"
    static let description = IntentDescription(
        "Computes Pediatric End-Stage Liver Disease (PELD) Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: peldcr
    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcPeldcrWeight_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcPeldcrHeight_unitOptions

    @Parameter(title: "Albumin")
    var Albumin: Double

    @Parameter(title: "Albumin unit")
    var Albumin_unit: CalcPeldcrAlbumin_unitOptions

    @Parameter(title: "Total bilirubin")
    var Bili: Double

    @Parameter(title: "Total bilirubin unit")
    var Bili_unit: CalcPeldcrBili_unitOptions

    @Parameter(title: "INR")
    var INR: Double

    @Parameter(title: "Serum creatinine")
    var Creat: Double

    @Parameter(title: "Serum creatinine unit")
    var Creat_unit: CalcPeldcrCreat_unitOptions

    @Parameter(title: "Assessment date - Month")
    var aday_month: CalcPeldcrAday_monthOptions

    @Parameter(title: "Assessment date - Day")
    var aday_date: CalcPeldcrAday_dateOptions

    @Parameter(title: "Assessment date - Year")
    var aday_year: CalcPeldcrAday_yearOptions

    @Parameter(title: "Date of birth - Month")
    var dob_month: CalcPeldcrDob_monthOptions

    @Parameter(title: "Date of birth - Day")
    var dob_date: CalcPeldcrDob_dateOptions

    @Parameter(title: "Date of birth - Year")
    var dob_year: CalcPeldcrDob_yearOptions

    @Parameter(title: "Weight measurement date - Month")
    var dow_month: CalcPeldcrDow_monthOptions

    @Parameter(title: "Weight measurement date - Day")
    var dow_date: CalcPeldcrDow_dateOptions

    @Parameter(title: "Weight measurement date - Year")
    var dow_year: CalcPeldcrDow_yearOptions

    @Parameter(title: "Height measurement date - Month")
    var doh_month: CalcPeldcrDoh_monthOptions

    @Parameter(title: "Height measurement date - Day")
    var doh_date: CalcPeldcrDoh_dateOptions

    @Parameter(title: "Height measurement date - Year")
    var doh_year: CalcPeldcrDoh_yearOptions

    @Parameter(title: "Most recent lab report date - Month")
    var dol_month: CalcPeldcrDol_monthOptions

    @Parameter(title: "Most recent lab report date - Day")
    var dol_date: CalcPeldcrDol_dateOptions

    @Parameter(title: "Most recent lab report date - Year")
    var dol_year: CalcPeldcrDol_yearOptions

    @Parameter(title: "Birth sex")
    var Sex: CalcPeldcrSexOptions

    @Parameter(title: "Hemodialysis twice or >=24 hours of CVVHD in the week prior to creatinine level")
    var HD: CalcPeldcrHDOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Albumin": String(Albumin),
            "Albumin_unit": Albumin_unit.rawValue,
            "Bili": String(Bili),
            "Bili_unit": Bili_unit.rawValue,
            "INR": String(INR),
            "Creat": String(Creat),
            "Creat_unit": Creat_unit.rawValue,
            "aday_month": aday_month.rawValue,
            "aday_date": aday_date.rawValue,
            "aday_year": aday_year.rawValue,
            "dob_month": dob_month.rawValue,
            "dob_date": dob_date.rawValue,
            "dob_year": dob_year.rawValue,
            "dow_month": dow_month.rawValue,
            "dow_date": dow_date.rawValue,
            "dow_year": dow_year.rawValue,
            "doh_month": doh_month.rawValue,
            "doh_date": doh_date.rawValue,
            "doh_year": doh_year.rawValue,
            "dol_month": dol_month.rawValue,
            "dol_date": dol_date.rawValue,
            "dol_year": dol_year.rawValue,
            "Sex": Sex.rawValue,
            "HD": HD.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "peldcr", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "peldcr"))
            await IntentDonations.donateCalculator(specID: "peldcr")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "peldcr"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Glycemic Assessment — one of the bundled native calculators (Endocrine).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGlycemicAssessmentIntent: AppIntent {
    static let title: LocalizedStringResource = "Glycemic Assessment"
    static let description = IntentDescription(
        "Computes Glycemic Assessment from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GlycemicAssessment
    @Parameter(title: "A1C (DCCT) (%)")
    var H1: Double

    @Parameter(title: "A1C (IFCC, SI units) (mmol/mol)")
    var H2: Double

    @Parameter(title: "Estimated average glucose (mg/dL)")
    var AG: Double

    @Parameter(title: "Estimated average glucose (SI units) (mmol/L)")
    var AGS: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "H1": String(H1),
            "H2": String(H2),
            "AG": String(AG),
            "AGS": String(AGS),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GlycemicAssessment", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GlycemicAssessment"))
            await IntentDonations.donateCalculator(specID: "GlycemicAssessment")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GlycemicAssessment"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGestationDateCrown_Rump_Length_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Crown Rump Length unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcGestationDateCrown_Rump_Length_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcGestationDateBiparietal_Diameter_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Biparietal Diameter unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcGestationDateBiparietal_Diameter_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcGestationDateHead_Circumference_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Head Circumference unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcGestationDateHead_Circumference_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcGestationDateCurrent_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Current Date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcGestationDateCurrent_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcGestationDateCurrent_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Current Date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcGestationDateCurrent_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcGestationDateCurrent_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Current Date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcGestationDateCurrent_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcGestationDateLmp_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Last Menstrual Period - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcGestationDateLmp_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcGestationDateLmp_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Last Menstrual Period - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcGestationDateLmp_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcGestationDateLmp_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Last Menstrual Period - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcGestationDateLmp_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

enum CalcGestationDateUs_monthOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ultrasound Date - Month"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcGestationDateUs_monthOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Jan"),
        .option1: DisplayRepresentation(title: "Feb"),
        .option2: DisplayRepresentation(title: "Mar"),
        .option3: DisplayRepresentation(title: "Apr"),
        .option4: DisplayRepresentation(title: "May"),
        .option5: DisplayRepresentation(title: "Jun"),
        .option6: DisplayRepresentation(title: "Jul"),
        .option7: DisplayRepresentation(title: "Aug"),
        .option8: DisplayRepresentation(title: "Sep"),
        .option9: DisplayRepresentation(title: "Oct"),
        .option10: DisplayRepresentation(title: "Nov"),
        .option11: DisplayRepresentation(title: "Dec"),
        .option12: DisplayRepresentation(title: "MM")
    ]
}

enum CalcGestationDateUs_dateOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ultrasound Date - Day"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31

    static let caseDisplayRepresentations: [CalcGestationDateUs_dateOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "2"),
        .option2: DisplayRepresentation(title: "3"),
        .option3: DisplayRepresentation(title: "4"),
        .option4: DisplayRepresentation(title: "5"),
        .option5: DisplayRepresentation(title: "6"),
        .option6: DisplayRepresentation(title: "7"),
        .option7: DisplayRepresentation(title: "8"),
        .option8: DisplayRepresentation(title: "9"),
        .option9: DisplayRepresentation(title: "10"),
        .option10: DisplayRepresentation(title: "11"),
        .option11: DisplayRepresentation(title: "12"),
        .option12: DisplayRepresentation(title: "13"),
        .option13: DisplayRepresentation(title: "14"),
        .option14: DisplayRepresentation(title: "15"),
        .option15: DisplayRepresentation(title: "16"),
        .option16: DisplayRepresentation(title: "17"),
        .option17: DisplayRepresentation(title: "18"),
        .option18: DisplayRepresentation(title: "19"),
        .option19: DisplayRepresentation(title: "20"),
        .option20: DisplayRepresentation(title: "21"),
        .option21: DisplayRepresentation(title: "22"),
        .option22: DisplayRepresentation(title: "23"),
        .option23: DisplayRepresentation(title: "24"),
        .option24: DisplayRepresentation(title: "25"),
        .option25: DisplayRepresentation(title: "26"),
        .option26: DisplayRepresentation(title: "27"),
        .option27: DisplayRepresentation(title: "28"),
        .option28: DisplayRepresentation(title: "29"),
        .option29: DisplayRepresentation(title: "30"),
        .option30: DisplayRepresentation(title: "31"),
        .option31: DisplayRepresentation(title: "DD")
    ]
}

enum CalcGestationDateUs_yearOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ultrasound Date - Year"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcGestationDateUs_yearOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "2009"),
        .option1: DisplayRepresentation(title: "2010"),
        .option2: DisplayRepresentation(title: "2011"),
        .option3: DisplayRepresentation(title: "2012"),
        .option4: DisplayRepresentation(title: "2013"),
        .option5: DisplayRepresentation(title: "2014"),
        .option6: DisplayRepresentation(title: "2015"),
        .option7: DisplayRepresentation(title: "2016"),
        .option8: DisplayRepresentation(title: "2017"),
        .option9: DisplayRepresentation(title: "2018"),
        .option10: DisplayRepresentation(title: "2019"),
        .option11: DisplayRepresentation(title: "2020"),
        .option12: DisplayRepresentation(title: "2021"),
        .option13: DisplayRepresentation(title: "2022"),
        .option14: DisplayRepresentation(title: "2023"),
        .option15: DisplayRepresentation(title: "2024"),
        .option16: DisplayRepresentation(title: "2025"),
        .option17: DisplayRepresentation(title: "2026"),
        .option18: DisplayRepresentation(title: "2027"),
        .option19: DisplayRepresentation(title: "2028"),
        .option20: DisplayRepresentation(title: "2029"),
        .option21: DisplayRepresentation(title: "2030"),
        .option22: DisplayRepresentation(title: "YYYY")
    ]
}

/// Gestation Date — one of the bundled native calculators (Obstetrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGestationDateIntent: AppIntent {
    static let title: LocalizedStringResource = "Gestation Date"
    static let description = IntentDescription(
        "Computes Gestation Date from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GestationDate
    @Parameter(title: "Crown Rump Length")
    var Crown_Rump_Length: Double

    @Parameter(title: "Crown Rump Length unit")
    var Crown_Rump_Length_unit: CalcGestationDateCrown_Rump_Length_unitOptions

    @Parameter(title: "Biparietal Diameter")
    var Biparietal_Diameter: Double

    @Parameter(title: "Biparietal Diameter unit")
    var Biparietal_Diameter_unit: CalcGestationDateBiparietal_Diameter_unitOptions

    @Parameter(title: "Head Circumference")
    var Head_Circumference: Double

    @Parameter(title: "Head Circumference unit")
    var Head_Circumference_unit: CalcGestationDateHead_Circumference_unitOptions

    @Parameter(title: "Current Date - Month")
    var current_month: CalcGestationDateCurrent_monthOptions

    @Parameter(title: "Current Date - Day")
    var current_date: CalcGestationDateCurrent_dateOptions

    @Parameter(title: "Current Date - Year")
    var current_year: CalcGestationDateCurrent_yearOptions

    @Parameter(title: "Last Menstrual Period - Month")
    var lmp_month: CalcGestationDateLmp_monthOptions

    @Parameter(title: "Last Menstrual Period - Day")
    var lmp_date: CalcGestationDateLmp_dateOptions

    @Parameter(title: "Last Menstrual Period - Year")
    var lmp_year: CalcGestationDateLmp_yearOptions

    @Parameter(title: "Ultrasound Date - Month")
    var us_month: CalcGestationDateUs_monthOptions

    @Parameter(title: "Ultrasound Date - Day")
    var us_date: CalcGestationDateUs_dateOptions

    @Parameter(title: "Ultrasound Date - Year")
    var us_year: CalcGestationDateUs_yearOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Crown_Rump_Length": String(Crown_Rump_Length),
            "Crown_Rump_Length_unit": Crown_Rump_Length_unit.rawValue,
            "Biparietal_Diameter": String(Biparietal_Diameter),
            "Biparietal_Diameter_unit": Biparietal_Diameter_unit.rawValue,
            "Head_Circumference": String(Head_Circumference),
            "Head_Circumference_unit": Head_Circumference_unit.rawValue,
            "current_month": current_month.rawValue,
            "current_date": current_date.rawValue,
            "current_year": current_year.rawValue,
            "lmp_month": lmp_month.rawValue,
            "lmp_date": lmp_date.rawValue,
            "lmp_year": lmp_year.rawValue,
            "us_month": us_month.rawValue,
            "us_date": us_date.rawValue,
            "us_year": us_year.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GestationDate", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GestationDate"))
            await IntentDonations.donateCalculator(specID: "GestationDate")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GestationDate"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAha_prevAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcAha_prevSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcAha_prevHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcAha_prevHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcAha_prevWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAha_prevWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

enum CalcAha_prevTotal_cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevTotal_cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcAha_prevHDL_cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HDL cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevHDL_cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcAha_prevSystolic_blood_pressure_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic blood pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcAha_prevSystolic_blood_pressure_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "cmH2O"),
        .option2: DisplayRepresentation(title: "cm[H2O]"),
        .option3: DisplayRepresentation(title: "mm Hg"),
        .option4: DisplayRepresentation(title: "mm/Hg"),
        .option5: DisplayRepresentation(title: "mmHg"),
        .option6: DisplayRepresentation(title: "mm[Hg]"),
        .option7: DisplayRepresentation(title: "torr")
    ]
}

enum CalcAha_prevSerum_creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAha_prevSerum_creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcAha_prevOn_Hypertension_MedOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevOn_Hypertension_MedOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAha_prevOn_Statin_MedOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevOn_Statin_MedOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAha_prevDiabetesOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevDiabetesOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAha_prevSmokerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAha_prevSmokerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAha_prevHbA1C_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HbA1C unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAha_prevHbA1C_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "percent"),
        .option3: DisplayRepresentation(title: "rate"),
        .option4: DisplayRepresentation(title: "ratio")
    ]
}

/// Cardiovascular risk assessment in adults (10 and 30-year, AHA PREVENT™ 2023) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAha_prevIntent: AppIntent {
    static let title: LocalizedStringResource = "Cardiovascular risk assessment in adults (10 and 30-year, AHA PREVENT™ 2023)"
    static let description = IntentDescription(
        "Computes Cardiovascular risk assessment in adults (10 and 30-year, AHA PREVENT™ 2023) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: aha_prev
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcAha_prevAge_unitOptions

    @Parameter(title: "Age")
    var Sex: CalcAha_prevSexOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcAha_prevHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcAha_prevWeight_unitOptions

    @Parameter(title: "Total cholesterol")
    var Total_cholesterol: Double

    @Parameter(title: "Total cholesterol unit")
    var Total_cholesterol_unit: CalcAha_prevTotal_cholesterol_unitOptions

    @Parameter(title: "HDL cholesterol")
    var HDL_cholesterol: Double

    @Parameter(title: "HDL cholesterol unit")
    var HDL_cholesterol_unit: CalcAha_prevHDL_cholesterol_unitOptions

    @Parameter(title: "Systolic blood pressure")
    var Systolic_blood_pressure: Double

    @Parameter(title: "Systolic blood pressure unit")
    var Systolic_blood_pressure_unit: CalcAha_prevSystolic_blood_pressure_unitOptions

    @Parameter(title: "Serum creatinine")
    var Serum_creatinine: Double

    @Parameter(title: "Serum creatinine unit")
    var Serum_creatinine_unit: CalcAha_prevSerum_creatinine_unitOptions

    @Parameter(title: "Serum Creatinine")
    var On_Hypertension_Med: CalcAha_prevOn_Hypertension_MedOptions

    @Parameter(title: "Serum Creatinine")
    var On_Statin_Med: CalcAha_prevOn_Statin_MedOptions

    @Parameter(title: "Serum Creatinine")
    var Diabetes: CalcAha_prevDiabetesOptions

    @Parameter(title: "Serum Creatinine")
    var Smoker: CalcAha_prevSmokerOptions

    @Parameter(title: "HbA1C")
    var HbA1C: Double

    @Parameter(title: "HbA1C unit")
    var HbA1C_unit: CalcAha_prevHbA1C_unitOptions

    @Parameter(title: "Urine albumin-to-creatinine ratio (mg/g)")
    var UACR: Double

    @Parameter(title: "US zip code")
    var Zip_Code: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Sex": Sex.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
            "Total_cholesterol": String(Total_cholesterol),
            "Total_cholesterol_unit": Total_cholesterol_unit.rawValue,
            "HDL_cholesterol": String(HDL_cholesterol),
            "HDL_cholesterol_unit": HDL_cholesterol_unit.rawValue,
            "Systolic_blood_pressure": String(Systolic_blood_pressure),
            "Systolic_blood_pressure_unit": Systolic_blood_pressure_unit.rawValue,
            "Serum_creatinine": String(Serum_creatinine),
            "Serum_creatinine_unit": Serum_creatinine_unit.rawValue,
            "On_Hypertension_Med": On_Hypertension_Med.rawValue,
            "On_Statin_Med": On_Statin_Med.rawValue,
            "Diabetes": Diabetes.rawValue,
            "Smoker": Smoker.rawValue,
            "HbA1C": String(HbA1C),
            "HbA1C_unit": HbA1C_unit.rawValue,
            "UACR": String(UACR),
            "Zip_Code": String(Zip_Code),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "aha_prev", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "aha_prev"))
            await IntentDonations.donateCalculator(specID: "aha_prev")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "aha_prev"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGail2018REN_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Race/ethnicity/nativity (REN)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcGail2018REN_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pull down to select"),
        .option1: DisplayRepresentation(title: "White non-Hispanic (1)"),
        .option2: DisplayRepresentation(title: "African American (2)"),
        .option3: DisplayRepresentation(title: "Hispanic US Born (3)"),
        .option4: DisplayRepresentation(title: "Hispanic foreign born (4)"),
        .option5: DisplayRepresentation(title: "American Indian or Alaskan native (5)"),
        .option6: DisplayRepresentation(title: "Chinese American (6)"),
        .option7: DisplayRepresentation(title: "Japanese American (7)"),
        .option8: DisplayRepresentation(title: "Filipino American (8)"),
        .option9: DisplayRepresentation(title: "Hawaiian (9)"),
        .option10: DisplayRepresentation(title: "Other Pacific Islander American (10)"),
        .option11: DisplayRepresentation(title: "Other Asian American (11)"),
        .option12: DisplayRepresentation(title: "Other race/ethnicity American (5)")
    ]
}

enum CalcGail2018Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGail2018Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGail2018NBiopOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Number Of Prior Breast Biopsies (Nbiop)"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGail2018NBiopOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No biopsies"),
        .option1: DisplayRepresentation(title: "1 biopsy"),
        .option2: DisplayRepresentation(title: "2 or more biopsies"),
        .option3: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcGail2018HyperPlasiaOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Biopsies With Atypical Hyperplasia (Hyperplasia)"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGail2018HyperPlasiaOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes"),
        .option2: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcGail2018AgeMenOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age At Menarche (Agemen)"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGail2018AgeMenOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "7 to 11 years old"),
        .option1: DisplayRepresentation(title: "12 to 13 years old"),
        .option2: DisplayRepresentation(title: "14 years or older"),
        .option3: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcGail2018Age1stOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age At First Live Birth (Age1St)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGail2018Age1stOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<20 years old"),
        .option1: DisplayRepresentation(title: "20 to 24 years old"),
        .option2: DisplayRepresentation(title: "25 to 29 years old"),
        .option3: DisplayRepresentation(title: "30 or more years old"),
        .option4: DisplayRepresentation(title: "Nulliparous"),
        .option5: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcGail2018NRelsOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "First-Degree Relatives With Breast Cancer (Nrels)"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGail2018NRelsOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "None"),
        .option1: DisplayRepresentation(title: "1 relative"),
        .option2: DisplayRepresentation(title: "2 or more relatives"),
        .option3: DisplayRepresentation(title: "Unknown")
    ]
}

/// Breast cancer risk assessment by Gail Model (2018) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGail2018Intent: AppIntent {
    static let title: LocalizedStringResource = "Breast cancer risk assessment by Gail Model (2018)"
    static let description = IntentDescription(
        "Computes Breast cancer risk assessment by Gail Model (2018) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: gail2018
    @Parameter(title: "Race/ethnicity/nativity (REN)")
    var REN_pulldown: CalcGail2018REN_pulldownOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGail2018Age_unitOptions

    @Parameter(title: "Number Of Prior Breast Biopsies (Nbiop)")
    var NBiop: CalcGail2018NBiopOptions

    @Parameter(title: "Biopsies With Atypical Hyperplasia (Hyperplasia)")
    var HyperPlasia: CalcGail2018HyperPlasiaOptions

    @Parameter(title: "Age At Menarche (Agemen)")
    var AgeMen: CalcGail2018AgeMenOptions

    @Parameter(title: "Age At First Live Birth (Age1St)")
    var Age1st: CalcGail2018Age1stOptions

    @Parameter(title: "First-Degree Relatives With Breast Cancer (Nrels)")
    var NRels: CalcGail2018NRelsOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "REN_pulldown": REN_pulldown.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "NBiop": NBiop.rawValue,
            "HyperPlasia": HyperPlasia.rawValue,
            "AgeMen": AgeMen.rawValue,
            "Age1st": Age1st.rawValue,
            "NRels": NRels.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "gail2018", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "gail2018"))
            await IntentDonations.donateCalculator(specID: "gail2018")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "gail2018"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBenefitIncreaseControl_Event_Rate_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Control Event Rate unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcBenefitIncreaseControl_Event_Rate_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "percent"),
        .option3: DisplayRepresentation(title: "rate"),
        .option4: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcBenefitIncreaseExp_Event_Rate_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Exp Event Rate unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcBenefitIncreaseExp_Event_Rate_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "percent"),
        .option3: DisplayRepresentation(title: "rate"),
        .option4: DisplayRepresentation(title: "ratio")
    ]
}

/// Benefit Increase / Number Needed to Treat — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBenefitIncreaseIntent: AppIntent {
    static let title: LocalizedStringResource = "Benefit Increase / Number Needed to Treat"
    static let description = IntentDescription(
        "Computes Benefit Increase / Number Needed to Treat from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BenefitIncrease
    @Parameter(title: "Control Event Rate")
    var Control_Event_Rate: Double

    @Parameter(title: "Control Event Rate unit")
    var Control_Event_Rate_unit: CalcBenefitIncreaseControl_Event_Rate_unitOptions

    @Parameter(title: "Exp Event Rate")
    var Exp_Event_Rate: Double

    @Parameter(title: "Exp Event Rate unit")
    var Exp_Event_Rate_unit: CalcBenefitIncreaseExp_Event_Rate_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Control_Event_Rate": String(Control_Event_Rate),
            "Control_Event_Rate_unit": Control_Event_Rate_unit.rawValue,
            "Exp_Event_Rate": String(Exp_Event_Rate),
            "Exp_Event_Rate_unit": Exp_Event_Rate_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BenefitIncrease", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BenefitIncrease"))
            await IntentDonations.donateCalculator(specID: "BenefitIncrease")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BenefitIncrease"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBodyMassIndexBoysAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBodyMassIndexBoysAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBodyMassIndexBoysHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcBodyMassIndexBoysHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcBodyMassIndexBoysWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBodyMassIndexBoysWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

/// Body mass index (BMI) percentiles and Z-scores, males 2 to 20 years (CDC) — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBodyMassIndexBoysIntent: AppIntent {
    static let title: LocalizedStringResource = "Body mass index (BMI) percentiles and Z-scores, males 2 to 20 years (CDC)"
    static let description = IntentDescription(
        "Computes Body mass index (BMI) percentiles and Z-scores, males 2 to 20 years (CDC) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BodyMassIndexBoys
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcBodyMassIndexBoysAge_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcBodyMassIndexBoysHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcBodyMassIndexBoysWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BodyMassIndexBoys", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndexBoys"))
            await IntentDonations.donateCalculator(specID: "BodyMassIndexBoys")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndexBoys"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBodyMassIndexGirlsAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBodyMassIndexGirlsAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBodyMassIndexGirlsHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcBodyMassIndexGirlsHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcBodyMassIndexGirlsWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBodyMassIndexGirlsWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

/// Body mass index (BMI) percentiles and Z-scores, females 2 to 20 years (CDC) — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBodyMassIndexGirlsIntent: AppIntent {
    static let title: LocalizedStringResource = "Body mass index (BMI) percentiles and Z-scores, females 2 to 20 years (CDC)"
    static let description = IntentDescription(
        "Computes Body mass index (BMI) percentiles and Z-scores, females 2 to 20 years (CDC) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BodyMassIndexGirls
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcBodyMassIndexGirlsAge_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcBodyMassIndexGirlsHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcBodyMassIndexGirlsWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BodyMassIndexGirls", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndexGirls"))
            await IntentDonations.donateCalculator(specID: "BodyMassIndexGirls")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BodyMassIndexGirls"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCommunityAcqPneumoniaCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCommunityAcqPneumoniaCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// Community-Acquired Pneumonia Severity Index (PSI) for Adults — one of the bundled native calculators (Infectious Disease).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCommunityAcqPneumoniaIntent: AppIntent {
    static let title: LocalizedStringResource = "Community-Acquired Pneumonia Severity Index (PSI) for Adults"
    static let description = IntentDescription(
        "Computes Community-Acquired Pneumonia Severity Index (PSI) for Adults from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CommunityAcqPneumonia
    @Parameter(title: "Sex")
    var cc1: CalcCommunityAcqPneumoniaCc1Options

    @Parameter(title: "cc2")
    var cc2: Double

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — cc10?")
    var checklist_opt7: Bool

    @Parameter(title: "Checklist — cc11?")
    var checklist_opt8: Bool

    @Parameter(title: "Checklist — cc12?")
    var checklist_opt9: Bool

    @Parameter(title: "Checklist — cc13?")
    var checklist_opt10: Bool

    @Parameter(title: "Checklist — cc14?")
    var checklist_opt11: Bool

    @Parameter(title: "Checklist — cc15?")
    var checklist_opt12: Bool

    @Parameter(title: "Checklist — cc16?")
    var checklist_opt13: Bool

    @Parameter(title: "Checklist — cc17?")
    var checklist_opt14: Bool

    @Parameter(title: "Checklist — cc18?")
    var checklist_opt15: Bool

    @Parameter(title: "Checklist — cc19?")
    var checklist_opt16: Bool

    @Parameter(title: "Checklist — cc20?")
    var checklist_opt17: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc3" : nil, checklist_opt1 ? "cc4" : nil, checklist_opt2 ? "cc5" : nil, checklist_opt3 ? "cc6" : nil, checklist_opt4 ? "cc7" : nil, checklist_opt5 ? "cc8" : nil, checklist_opt6 ? "cc9" : nil, checklist_opt7 ? "cc10" : nil, checklist_opt8 ? "cc11" : nil, checklist_opt9 ? "cc12" : nil, checklist_opt10 ? "cc13" : nil, checklist_opt11 ? "cc14" : nil, checklist_opt12 ? "cc15" : nil, checklist_opt13 ? "cc16" : nil, checklist_opt14 ? "cc17" : nil, checklist_opt15 ? "cc18" : nil, checklist_opt16 ? "cc19" : nil, checklist_opt17 ? "cc20" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": String(cc2),
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CommunityAcqPneumonia", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CommunityAcqPneumonia"))
            await IntentDonations.donateCalculator(specID: "CommunityAcqPneumonia")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CommunityAcqPneumonia"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCreatinineCl_SanakaSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCreatinineCl_SanakaSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcCreatinineCl_SanakaAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCreatinineCl_SanakaAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcCreatinineCl_SanakaSerum_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCreatinineCl_SanakaSerum_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcCreatinineCl_SanakaPlasma_Albumin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Plasma Albumin unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCreatinineCl_SanakaPlasma_Albumin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcCreatinineCl_SanakaWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCreatinineCl_SanakaWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// Creatinine Clearance Estimate by Sanaka Formula (for older subjects with low muscle mass) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCreatinineCl_SanakaIntent: AppIntent {
    static let title: LocalizedStringResource = "Creatinine Clearance Estimate by Sanaka Formula (for older subjects with low muscle mass)"
    static let description = IntentDescription(
        "Computes Creatinine Clearance Estimate by Sanaka Formula (for older subjects with low muscle mass) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CreatinineCl_Sanaka
    @Parameter(title: "Sex")
    var Sex: CalcCreatinineCl_SanakaSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCreatinineCl_SanakaAge_unitOptions

    @Parameter(title: "Serum Creat")
    var Serum_Creat: Double

    @Parameter(title: "Serum Creat unit")
    var Serum_Creat_unit: CalcCreatinineCl_SanakaSerum_Creat_unitOptions

    @Parameter(title: "Plasma Albumin")
    var Plasma_Albumin: Double

    @Parameter(title: "Plasma Albumin unit")
    var Plasma_Albumin_unit: CalcCreatinineCl_SanakaPlasma_Albumin_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCreatinineCl_SanakaWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Serum_Creat": String(Serum_Creat),
            "Serum_Creat_unit": Serum_Creat_unit.rawValue,
            "Plasma_Albumin": String(Plasma_Albumin),
            "Plasma_Albumin_unit": Plasma_Albumin_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CreatinineCl_Sanaka", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_Sanaka"))
            await IntentDonations.donateCalculator(specID: "CreatinineCl_Sanaka")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_Sanaka"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcDLCO_AnemiaSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcDLCO_AnemiaSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcDLCO_AnemiaHgb_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hgb unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcDLCO_AnemiaHgb_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

/// Diffusing capacity for carbon monoxide (DLCO) corrected for anemia — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcDLCO_AnemiaIntent: AppIntent {
    static let title: LocalizedStringResource = "Diffusing capacity for carbon monoxide (DLCO) corrected for anemia"
    static let description = IntentDescription(
        "Computes Diffusing capacity for carbon monoxide (DLCO) corrected for anemia from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: DLCO_Anemia
    @Parameter(title: "Sex")
    var Sex: CalcDLCO_AnemiaSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Hgb")
    var Hgb: Double

    @Parameter(title: "Hgb unit")
    var Hgb_unit: CalcDLCO_AnemiaHgb_unitOptions

    @Parameter(title: "DLCO Predicted")
    var DLCO_Predicted: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Hgb": String(Hgb),
            "Hgb_unit": Hgb_unit.rawValue,
            "DLCO_Predicted": String(DLCO_Predicted),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "DLCO_Anemia", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "DLCO_Anemia"))
            await IntentDonations.donateCalculator(specID: "DLCO_Anemia")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "DLCO_Anemia"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGFR_CKD_EPISexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPISexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcGFR_CKD_EPIRaceOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Race"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPIRaceOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "White or Other"),
        .option1: DisplayRepresentation(title: "Black")
    ]
}

enum CalcGFR_CKD_EPIAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPIAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGFR_CKD_EPISerum_creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum creatinine unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPISerum_creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL"),
        .option3: DisplayRepresentation(title: "mmol/L")
    ]
}

/// Glomerular Filtration Rate Estimate by CKD-EPI Equation — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGFR_CKD_EPIIntent: AppIntent {
    static let title: LocalizedStringResource = "Glomerular Filtration Rate Estimate by CKD-EPI Equation"
    static let description = IntentDescription(
        "Computes Glomerular Filtration Rate Estimate by CKD-EPI Equation from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GFR_CKD_EPI
    @Parameter(title: "Sex")
    var Sex: CalcGFR_CKD_EPISexOptions

    @Parameter(title: "Race")
    var Race: CalcGFR_CKD_EPIRaceOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGFR_CKD_EPIAge_unitOptions

    @Parameter(title: "Serum creatinine")
    var Serum_creatinine: Double

    @Parameter(title: "Serum creatinine unit")
    var Serum_creatinine_unit: CalcGFR_CKD_EPISerum_creatinine_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Race": Race.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Serum_creatinine": String(Serum_creatinine),
            "Serum_creatinine_unit": Serum_creatinine_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GFR_CKD_EPI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI"))
            await IntentDonations.donateCalculator(specID: "GFR_CKD_EPI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGFR_CKD_EPI_2021SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_2021SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcGFR_CKD_EPI_2021Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_2021Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGFR_CKD_EPI_2021Serum_Creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_2021Serum_Creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcGFR_CKD_EPI_2021Height_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_2021Height_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcGFR_CKD_EPI_2021Weight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_2021Weight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

/// Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine, without Race (2021) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGFR_CKD_EPI_2021Intent: AppIntent {
    static let title: LocalizedStringResource = "Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine, without Race (2021)"
    static let description = IntentDescription(
        "Computes Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine, without Race (2021) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GFR_CKD_EPI_2021
    @Parameter(title: "Sex")
    var Sex: CalcGFR_CKD_EPI_2021SexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGFR_CKD_EPI_2021Age_unitOptions

    @Parameter(title: "Serum Creatinine")
    var Serum_Creatinine: Double

    @Parameter(title: "Serum Creatinine unit")
    var Serum_Creatinine_unit: CalcGFR_CKD_EPI_2021Serum_Creatinine_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcGFR_CKD_EPI_2021Height_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcGFR_CKD_EPI_2021Weight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Serum_Creatinine": String(Serum_Creatinine),
            "Serum_Creatinine_unit": Serum_Creatinine_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GFR_CKD_EPI_2021", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI_2021"))
            await IntentDonations.donateCalculator(specID: "GFR_CKD_EPI_2021")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI_2021"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGFR_CKD_EPI_by_Cystatin_2012SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_by_Cystatin_2012SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcGFR_CKD_EPI_by_Cystatin_2012Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_by_Cystatin_2012Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGFR_CKD_EPI_by_Cystatin_2012Height_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_by_Cystatin_2012Height_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcGFR_CKD_EPI_by_Cystatin_2012Weight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGFR_CKD_EPI_by_Cystatin_2012Weight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

/// Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Cystatin C, without Race (2012) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGFR_CKD_EPI_by_Cystatin_2012Intent: AppIntent {
    static let title: LocalizedStringResource = "Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Cystatin C, without Race (2012)"
    static let description = IntentDescription(
        "Computes Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Cystatin C, without Race (2012) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GFR_CKD_EPI_by_Cystatin_2012
    @Parameter(title: "Sex")
    var Sex: CalcGFR_CKD_EPI_by_Cystatin_2012SexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGFR_CKD_EPI_by_Cystatin_2012Age_unitOptions

    @Parameter(title: "Cystatin C (mg/L)")
    var Cystatin_C: Double

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcGFR_CKD_EPI_by_Cystatin_2012Height_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcGFR_CKD_EPI_by_Cystatin_2012Weight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Cystatin_C": String(Cystatin_C),
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GFR_CKD_EPI_by_Cystatin_2012", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI_by_Cystatin_2012"))
            await IntentDonations.donateCalculator(specID: "GFR_CKD_EPI_by_Cystatin_2012")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_CKD_EPI_by_Cystatin_2012"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGRACE2ScoreAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGRACE2ScoreAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGRACE2ScoreSystolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic BP unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcGRACE2ScoreSystolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "cmH2O"),
        .option2: DisplayRepresentation(title: "cm[H2O]"),
        .option3: DisplayRepresentation(title: "mm Hg"),
        .option4: DisplayRepresentation(title: "mm/Hg"),
        .option5: DisplayRepresentation(title: "mmHg"),
        .option6: DisplayRepresentation(title: "mm[Hg]"),
        .option7: DisplayRepresentation(title: "torr")
    ]
}

enum CalcGRACE2ScoreSerum_Creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGRACE2ScoreSerum_Creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcGRACE2ScoreKillipOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Killip"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcGRACE2ScoreKillipOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Class 1: no heart failure findings"),
        .option1: DisplayRepresentation(title: "Class 2: pulmonary rales"),
        .option2: DisplayRepresentation(title: "Class 3: pulmonary edema"),
        .option3: DisplayRepresentation(title: "Class 4: cardiogenic shock")
    ]
}

enum CalcGRACE2ScoreArrestOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Cardiac Arrest At Presentation"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGRACE2ScoreArrestOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcGRACE2ScoreEnzymesOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Elevated Cardiac Enzymes"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGRACE2ScoreEnzymesOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcGRACE2ScoreST_Seg_DevOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "St-Segment Deviation"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGRACE2ScoreST_Seg_DevOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

/// GRACE 2.0 Score for Acute Coronary Syndrome Prognosis (non-linear model 2014) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGRACE2ScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "GRACE 2.0 Score for Acute Coronary Syndrome Prognosis (non-linear model 2014)"
    static let description = IntentDescription(
        "Computes GRACE 2.0 Score for Acute Coronary Syndrome Prognosis (non-linear model 2014) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GRACE2Score
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGRACE2ScoreAge_unitOptions

    @Parameter(title: "Heart rate (beats/min)")
    var Heart_Rate: Double

    @Parameter(title: "Systolic BP")
    var Systolic_BP: Double

    @Parameter(title: "Systolic BP unit")
    var Systolic_BP_unit: CalcGRACE2ScoreSystolic_BP_unitOptions

    @Parameter(title: "Serum creatinine")
    var Serum_Creatinine: Double

    @Parameter(title: "Serum creatinine unit")
    var Serum_Creatinine_unit: CalcGRACE2ScoreSerum_Creatinine_unitOptions

    @Parameter(title: "Killip")
    var Killip: CalcGRACE2ScoreKillipOptions

    @Parameter(title: "Cardiac Arrest At Presentation")
    var Arrest: CalcGRACE2ScoreArrestOptions

    @Parameter(title: "Elevated Cardiac Enzymes")
    var Enzymes: CalcGRACE2ScoreEnzymesOptions

    @Parameter(title: "St-Segment Deviation")
    var ST_Seg_Dev: CalcGRACE2ScoreST_Seg_DevOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Heart_Rate": String(Heart_Rate),
            "Systolic_BP": String(Systolic_BP),
            "Systolic_BP_unit": Systolic_BP_unit.rawValue,
            "Serum_Creatinine": String(Serum_Creatinine),
            "Serum_Creatinine_unit": Serum_Creatinine_unit.rawValue,
            "Killip": Killip.rawValue,
            "Arrest": Arrest.rawValue,
            "Enzymes": Enzymes.rawValue,
            "ST_Seg_Dev": ST_Seg_Dev.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GRACE2Score", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GRACE2Score"))
            await IntentDonations.donateCalculator(specID: "GRACE2Score")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GRACE2Score"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPediatricETTubeSizeAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPediatricETTubeSizeAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

/// Endotracheal tube size for children (Age 1 to 8 years) — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPediatricETTubeSizeIntent: AppIntent {
    static let title: LocalizedStringResource = "Endotracheal tube size for children (Age 1 to 8 years)"
    static let description = IntentDescription(
        "Computes Endotracheal tube size for children (Age 1 to 8 years) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PediatricETTubeSize
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcPediatricETTubeSizeAge_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PediatricETTubeSize", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PediatricETTubeSize"))
            await IntentDonations.donateCalculator(specID: "PediatricETTubeSize")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PediatricETTubeSize"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSolitaryPulmNod_CummingsPatient_age_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Patient age"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsPatient_age_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "20 to 29 years old (0.05)"),
        .option1: DisplayRepresentation(title: "30 to 39 years old (0.24)"),
        .option2: DisplayRepresentation(title: "40 to 49 years old (0.94)"),
        .option3: DisplayRepresentation(title: "50 to 59 years old (1.9)"),
        .option4: DisplayRepresentation(title: "60 to 69 years old (2.64)"),
        .option5: DisplayRepresentation(title: "≥70 years old (4.16)")
    ]
}

enum CalcSolitaryPulmNod_CummingsNodule_size_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nodule size"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsNodule_size_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "0 to 1 cm (0.52)"),
        .option1: DisplayRepresentation(title: "1.1 to 2 cm (0.74)"),
        .option2: DisplayRepresentation(title: "2.1 to 3 cm (3.67)"),
        .option3: DisplayRepresentation(title: ">3 cm (5.23)")
    ]
}

enum CalcSolitaryPulmNod_CummingsEdge_on_CXR_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Edge on CXR"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsEdge_on_CXR_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Well defined; smooth (0.36)"),
        .option1: DisplayRepresentation(title: "Well defined; lobular (1.27)"),
        .option2: DisplayRepresentation(title: "Ill defined (2.51)")
    ]
}

enum CalcSolitaryPulmNod_CummingsTomographic_appearance_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tomographic appearance"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsTomographic_appearance_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "Malignant (37.2)"),
        .option2: DisplayRepresentation(title: "Intermediate (0.73)"),
        .option3: DisplayRepresentation(title: "Benign (0)")
    ]
}

enum CalcSolitaryPulmNod_CummingsEdge_by_CT_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Edge by CT"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsEdge_by_CT_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "Smooth (0.3)"),
        .option2: DisplayRepresentation(title: "Lobulated (0.74)"),
        .option3: DisplayRepresentation(title: "Irregular/spicular (5.54)")
    ]
}

enum CalcSolitaryPulmNod_CummingsCalcification_on_tomography_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Calcification on tomography"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsCalcification_on_tomography_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "Calcified (0)"),
        .option2: DisplayRepresentation(title: "Noncalcified (1.5)")
    ]
}

enum CalcSolitaryPulmNod_CummingsCalcification_on_CT_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Calcification on CT"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsCalcification_on_CT_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "In phantom (benign) (0.07)"),
        .option2: DisplayRepresentation(title: "In phantom (2.2)")
    ]
}

enum CalcSolitaryPulmNod_CummingsGrowth_rate_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Growth rate"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsGrowth_rate_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "<7 days (0)"),
        .option2: DisplayRepresentation(title: "7 to 465 days (3.4)"),
        .option3: DisplayRepresentation(title: ">465 days (0.01)")
    ]
}

enum CalcSolitaryPulmNod_CummingsLocation_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Location"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsLocation_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Lower lobe (0.66)"),
        .option1: DisplayRepresentation(title: "Upper or middle lobe (1.22)")
    ]
}

enum CalcSolitaryPulmNod_CummingsMax_cavity_wall_thickness_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Max cavity wall thickness"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsMax_cavity_wall_thickness_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Not available (1)"),
        .option1: DisplayRepresentation(title: "≤4 mm (0.07)"),
        .option2: DisplayRepresentation(title: "5 to 15 mm (0.72)"),
        .option3: DisplayRepresentation(title: "≥16 mm (37.97)")
    ]
}

enum CalcSolitaryPulmNod_CummingsSmoking_history_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Smoking history"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsSmoking_history_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Never smoker (0.19)"),
        .option1: DisplayRepresentation(title: "Current cigarette smoker (2.27)"),
        .option2: DisplayRepresentation(title: "Pipe or cigar smoker (1)"),
        .option3: DisplayRepresentation(title: "Ex-cigarette smoker (0.92)"),
        .option4: DisplayRepresentation(title: "Ex pipe or cigar smoker (0.55)")
    ]
}

enum CalcSolitaryPulmNod_CummingsHemoptysis_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hemoptysis"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsHemoptysis_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No (1)"),
        .option1: DisplayRepresentation(title: "Yes (5.08)")
    ]
}

enum CalcSolitaryPulmNod_CummingsPrevious_malignancy_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Previous malignancy"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSolitaryPulmNod_CummingsPrevious_malignancy_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No (1)"),
        .option1: DisplayRepresentation(title: "Yes (4.95)")
    ]
}

/// Solitary pulmonary nodule malignancy risk (Cummings prediction model: Bayesian approach) — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSolitaryPulmNod_CummingsIntent: AppIntent {
    static let title: LocalizedStringResource = "Solitary pulmonary nodule malignancy risk (Cummings prediction model: Bayesian approach)"
    static let description = IntentDescription(
        "Computes Solitary pulmonary nodule malignancy risk (Cummings prediction model: Bayesian approach) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SolitaryPulmNod_Cummings
    @Parameter(title: "Patient age")
    var Patient_age_pulldown: CalcSolitaryPulmNod_CummingsPatient_age_pulldownOptions

    @Parameter(title: "Nodule size")
    var Nodule_size_pulldown: CalcSolitaryPulmNod_CummingsNodule_size_pulldownOptions

    @Parameter(title: "Edge on CXR")
    var Edge_on_CXR_pulldown: CalcSolitaryPulmNod_CummingsEdge_on_CXR_pulldownOptions

    @Parameter(title: "Tomographic appearance")
    var Tomographic_appearance_pulldown: CalcSolitaryPulmNod_CummingsTomographic_appearance_pulldownOptions

    @Parameter(title: "Edge by CT")
    var Edge_by_CT_pulldown: CalcSolitaryPulmNod_CummingsEdge_by_CT_pulldownOptions

    @Parameter(title: "Calcification on tomography")
    var Calcification_on_tomography_pulldown: CalcSolitaryPulmNod_CummingsCalcification_on_tomography_pulldownOptions

    @Parameter(title: "Calcification on CT")
    var Calcification_on_CT_pulldown: CalcSolitaryPulmNod_CummingsCalcification_on_CT_pulldownOptions

    @Parameter(title: "Growth rate")
    var Growth_rate_pulldown: CalcSolitaryPulmNod_CummingsGrowth_rate_pulldownOptions

    @Parameter(title: "Location")
    var Location_pulldown: CalcSolitaryPulmNod_CummingsLocation_pulldownOptions

    @Parameter(title: "Max cavity wall thickness")
    var Max_cavity_wall_thickness_pulldown: CalcSolitaryPulmNod_CummingsMax_cavity_wall_thickness_pulldownOptions

    @Parameter(title: "Smoking history")
    var Smoking_history_pulldown: CalcSolitaryPulmNod_CummingsSmoking_history_pulldownOptions

    @Parameter(title: "Hemoptysis")
    var Hemoptysis_pulldown: CalcSolitaryPulmNod_CummingsHemoptysis_pulldownOptions

    @Parameter(title: "Previous malignancy")
    var Previous_malignancy_pulldown: CalcSolitaryPulmNod_CummingsPrevious_malignancy_pulldownOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Patient_age_pulldown": Patient_age_pulldown.rawValue,
            "Nodule_size_pulldown": Nodule_size_pulldown.rawValue,
            "Edge_on_CXR_pulldown": Edge_on_CXR_pulldown.rawValue,
            "Tomographic_appearance_pulldown": Tomographic_appearance_pulldown.rawValue,
            "Edge_by_CT_pulldown": Edge_by_CT_pulldown.rawValue,
            "Calcification_on_tomography_pulldown": Calcification_on_tomography_pulldown.rawValue,
            "Calcification_on_CT_pulldown": Calcification_on_CT_pulldown.rawValue,
            "Growth_rate_pulldown": Growth_rate_pulldown.rawValue,
            "Location_pulldown": Location_pulldown.rawValue,
            "Max_cavity_wall_thickness_pulldown": Max_cavity_wall_thickness_pulldown.rawValue,
            "Smoking_history_pulldown": Smoking_history_pulldown.rawValue,
            "Hemoptysis_pulldown": Hemoptysis_pulldown.rawValue,
            "Previous_malignancy_pulldown": Previous_malignancy_pulldown.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SolitaryPulmNod_Cummings", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SolitaryPulmNod_Cummings"))
            await IntentDonations.donateCalculator(specID: "SolitaryPulmNod_Cummings")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SolitaryPulmNod_Cummings"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWHOInfantHeadCircForAgeSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantHeadCircForAgeSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcWHOInfantHeadCircForAgeAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantHeadCircForAgeAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcWHOInfantHeadCircForAgeHead_circumference_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Head circumference unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWHOInfantHeadCircForAgeHead_circumference_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

/// WHO infant head circumference for age percentiles (<24 months) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWHOInfantHeadCircForAgeIntent: AppIntent {
    static let title: LocalizedStringResource = "WHO infant head circumference for age percentiles (<24 months)"
    static let description = IntentDescription(
        "Computes WHO infant head circumference for age percentiles (<24 months) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WHOInfantHeadCircForAge
    @Parameter(title: "Sex")
    var Sex: CalcWHOInfantHeadCircForAgeSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcWHOInfantHeadCircForAgeAge_unitOptions

    @Parameter(title: "Head circumference")
    var Head_circumference: Double

    @Parameter(title: "Head circumference unit")
    var Head_circumference_unit: CalcWHOInfantHeadCircForAgeHead_circumference_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Head_circumference": String(Head_circumference),
            "Head_circumference_unit": Head_circumference_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WHOInfantHeadCircForAge", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantHeadCircForAge"))
            await IntentDonations.donateCalculator(specID: "WHOInfantHeadCircForAge")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantHeadCircForAge"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWHOInfantLengthForAgeSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantLengthForAgeSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "*Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcWHOInfantLengthForAgeAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantLengthForAgeAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcWHOInfantLengthForAgeLength_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Length unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWHOInfantLengthForAgeLength_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

/// WHO Infant Length for Age Percentiles (<24 months) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWHOInfantLengthForAgeIntent: AppIntent {
    static let title: LocalizedStringResource = "WHO Infant Length for Age Percentiles (<24 months)"
    static let description = IntentDescription(
        "Computes WHO Infant Length for Age Percentiles (<24 months) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WHOInfantLengthForAge
    @Parameter(title: "Sex")
    var Sex: CalcWHOInfantLengthForAgeSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcWHOInfantLengthForAgeAge_unitOptions

    @Parameter(title: "Length")
    var Length: Double

    @Parameter(title: "Length unit")
    var Length_unit: CalcWHOInfantLengthForAgeLength_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Length": String(Length),
            "Length_unit": Length_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WHOInfantLengthForAge", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantLengthForAge"))
            await IntentDonations.donateCalculator(specID: "WHOInfantLengthForAge")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantLengthForAge"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWHOInfantWeightForAgeSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForAgeSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "*Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcWHOInfantWeightForAgeAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForAgeAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcWHOInfantWeightForAgeWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForAgeWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// WHO Infant Weight for Age Percentiles (<24 months) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWHOInfantWeightForAgeIntent: AppIntent {
    static let title: LocalizedStringResource = "WHO Infant Weight for Age Percentiles (<24 months)"
    static let description = IntentDescription(
        "Computes WHO Infant Weight for Age Percentiles (<24 months) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WHOInfantWeightForAge
    @Parameter(title: "Sex")
    var Sex: CalcWHOInfantWeightForAgeSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcWHOInfantWeightForAgeAge_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcWHOInfantWeightForAgeWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WHOInfantWeightForAge", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantWeightForAge"))
            await IntentDonations.donateCalculator(specID: "WHOInfantWeightForAge")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantWeightForAge"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWHOInfantWeightForLengthSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForLengthSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "*Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcWHOInfantWeightForLengthLength_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Length unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForLengthLength_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

enum CalcWHOInfantWeightForLengthWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWHOInfantWeightForLengthWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// WHO infant weight for length percentiles (<24 months) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWHOInfantWeightForLengthIntent: AppIntent {
    static let title: LocalizedStringResource = "WHO infant weight for length percentiles (<24 months)"
    static let description = IntentDescription(
        "Computes WHO infant weight for length percentiles (<24 months) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: WHOInfantWeightForLength
    @Parameter(title: "Sex")
    var Sex: CalcWHOInfantWeightForLengthSexOptions

    @Parameter(title: "Length")
    var Length: Double

    @Parameter(title: "Length unit")
    var Length_unit: CalcWHOInfantWeightForLengthLength_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcWHOInfantWeightForLengthWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Length": String(Length),
            "Length_unit": Length_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "WHOInfantWeightForLength", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantWeightForLength"))
            await IntentDonations.donateCalculator(specID: "WHOInfantWeightForLength")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "WHOInfantWeightForLength"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAbcAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAbcAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcAbcUrea_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Urea unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAbcUrea_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcAbcAlbumin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Albumin unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcAbcAlbumin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/L"),
        .option1: DisplayRepresentation(title: "g/dL"),
        .option2: DisplayRepresentation(title: "gm/L"),
        .option3: DisplayRepresentation(title: "gm/dL"),
        .option4: DisplayRepresentation(title: "mg/L"),
        .option5: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcAbcCreatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAbcCreatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcAbcAltered_Mental_StatusOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Altered Mental Status"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAbcAltered_Mental_StatusOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAbcCirrhosisOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Cirrhosis"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAbcCirrhosisOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcAbcMetastatic_CancerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Metastatic Cancer"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAbcMetastatic_CancerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

/// ABC Score for Prediction of 30-Day Mortality in Acute GI Bleeding — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAbcIntent: AppIntent {
    static let title: LocalizedStringResource = "ABC Score for Prediction of 30-Day Mortality in Acute GI Bleeding"
    static let description = IntentDescription(
        "Computes ABC Score for Prediction of 30-Day Mortality in Acute GI Bleeding from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: abc
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcAbcAge_unitOptions

    @Parameter(title: "Urea")
    var Urea: Double

    @Parameter(title: "Urea unit")
    var Urea_unit: CalcAbcUrea_unitOptions

    @Parameter(title: "Albumin")
    var Albumin: Double

    @Parameter(title: "Albumin unit")
    var Albumin_unit: CalcAbcAlbumin_unitOptions

    @Parameter(title: "Creatinine")
    var Creatinine: Double

    @Parameter(title: "Creatinine unit")
    var Creatinine_unit: CalcAbcCreatinine_unitOptions

    @Parameter(title: "Altered Mental Status")
    var Altered_Mental_Status: CalcAbcAltered_Mental_StatusOptions

    @Parameter(title: "Cirrhosis")
    var Cirrhosis: CalcAbcCirrhosisOptions

    @Parameter(title: "Metastatic Cancer")
    var Metastatic_Cancer: CalcAbcMetastatic_CancerOptions

    @Parameter(title: "ASA Score (score)")
    var ASA_Score: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Urea": String(Urea),
            "Urea_unit": Urea_unit.rawValue,
            "Albumin": String(Albumin),
            "Albumin_unit": Albumin_unit.rawValue,
            "Creatinine": String(Creatinine),
            "Creatinine_unit": Creatinine_unit.rawValue,
            "Altered_Mental_Status": Altered_Mental_Status.rawValue,
            "Cirrhosis": Cirrhosis.rawValue,
            "Metastatic_Cancer": Metastatic_Cancer.rawValue,
            "ASA_Score": String(ASA_Score),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "abc", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "abc"))
            await IntentDonations.donateCalculator(specID: "abc")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "abc"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAcetaminophentox2023Time_After_Ingestion_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Time After Ingestion unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAcetaminophentox2023Time_After_Ingestion_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Days"),
        .option1: DisplayRepresentation(title: "Hours")
    ]
}

enum CalcAcetaminophentox2023Acetaminophen_Level_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Acetaminophen Level unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcAcetaminophentox2023Acetaminophen_Level_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcg/mL"),
        .option1: DisplayRepresentation(title: "mcmol/L"),
        .option2: DisplayRepresentation(title: "mg/L"),
        .option3: DisplayRepresentation(title: "mg/dL")
    ]
}

/// Acetaminophen (Paracetamol) Toxicity Assessment (Revised 2023) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAcetaminophentox2023Intent: AppIntent {
    static let title: LocalizedStringResource = "Acetaminophen (Paracetamol) Toxicity Assessment (Revised 2023)"
    static let description = IntentDescription(
        "Computes Acetaminophen (Paracetamol) Toxicity Assessment (Revised 2023) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: acetaminophentox2023
    @Parameter(title: "Time After Ingestion")
    var Time_After_Ingestion: Double

    @Parameter(title: "Time After Ingestion unit")
    var Time_After_Ingestion_unit: CalcAcetaminophentox2023Time_After_Ingestion_unitOptions

    @Parameter(title: "Acetaminophen Level")
    var Acetaminophen_Level: Double

    @Parameter(title: "Acetaminophen Level unit")
    var Acetaminophen_Level_unit: CalcAcetaminophentox2023Acetaminophen_Level_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Time_After_Ingestion": String(Time_After_Ingestion),
            "Time_After_Ingestion_unit": Time_After_Ingestion_unit.rawValue,
            "Acetaminophen_Level": String(Acetaminophen_Level),
            "Acetaminophen_Level_unit": Acetaminophen_Level_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "acetaminophentox2023", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "acetaminophentox2023"))
            await IntentDonations.donateCalculator(specID: "acetaminophentox2023")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "acetaminophentox2023"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCirrhosisprobability_mcAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCirrhosisprobability_mcAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcCirrhosisprobability_mcINR_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "INR unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCirrhosisprobability_mcINR_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Cirrhosis Probability in Hepatitis C — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCirrhosisprobability_mcIntent: AppIntent {
    static let title: LocalizedStringResource = "Cirrhosis Probability in Hepatitis C"
    static let description = IntentDescription(
        "Computes Cirrhosis Probability in Hepatitis C from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: cirrhosisprobability_mc
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCirrhosisprobability_mcAge_unitOptions

    @Parameter(title: "Platelets (10^9/L)")
    var Platelets: Double

    @Parameter(title: "ALT")
    var ALT: Double

    @Parameter(title: "AST")
    var AST: Double

    @Parameter(title: "Top Normal AST")
    var Top_Normal_AST: Double

    @Parameter(title: "INR")
    var INR: Double

    @Parameter(title: "INR unit")
    var INR_unit: CalcCirrhosisprobability_mcINR_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Platelets": String(Platelets),
            "ALT": String(ALT),
            "AST": String(AST),
            "Top_Normal_AST": String(Top_Normal_AST),
            "INR": String(INR),
            "INR_unit": INR_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "cirrhosisprobability_mc", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "cirrhosisprobability_mc"))
            await IntentDonations.donateCalculator(specID: "cirrhosisprobability_mc")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "cirrhosisprobability_mc"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcEcogScaleOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Scale"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcEcogScaleOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Fully active; no performance restrictions"),
        .option1: DisplayRepresentation(title: "Strenuous physical activity restricted; fully ambulatory and able to carry out light work"),
        .option2: DisplayRepresentation(title: "Capable of all self-care but unable to carry out any work activities"),
        .option3: DisplayRepresentation(title: "Capable of only limited self-care; confined to bed or chair >50 percent of waking hours"),
        .option4: DisplayRepresentation(title: "Completely disabled; cannot carry out any self-care; totally confined to bed or chair")
    ]
}

/// ECOG Performance Status — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcEcogIntent: AppIntent {
    static let title: LocalizedStringResource = "ECOG Performance Status"
    static let description = IntentDescription(
        "Computes ECOG Performance Status from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ecog
    @Parameter(title: "Scale")
    var Scale: CalcEcogScaleOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Scale": Scale.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ecog", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ecog"))
            await IntentDonations.donateCalculator(specID: "ecog")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ecog"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFib4_multidxType_of_liver_diseaseOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Type Of Liver Disease"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFib4_multidxType_of_liver_diseaseOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "MASLD"),
        .option1: DisplayRepresentation(title: "Non-MASLD")
    ]
}

enum CalcFib4_multidxAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFib4_multidxAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcFib4_multidxPlatelets_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Platelets unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22
    case option23
    case option24
    case option25
    case option26
    case option27
    case option28
    case option29
    case option30
    case option31
    case option32
    case option33
    case option34
    case option35
    case option36
    case option37
    case option38
    case option39
    case option40
    case option41
    case option42
    case option43
    case option44
    case option45

    static let caseDisplayRepresentations: [CalcFib4_multidxPlatelets_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "#/mcL"),
        .option1: DisplayRepresentation(title: "#/microL"),
        .option2: DisplayRepresentation(title: "/ nl"),
        .option3: DisplayRepresentation(title: "/mcL"),
        .option4: DisplayRepresentation(title: "/microL"),
        .option5: DisplayRepresentation(title: "/uL"),
        .option6: DisplayRepresentation(title: "10*3/uL"),
        .option7: DisplayRepresentation(title: "10*6/uL"),
        .option8: DisplayRepresentation(title: "10E+9/L"),
        .option9: DisplayRepresentation(title: "10^3/microL"),
        .option10: DisplayRepresentation(title: "10e3cells/mcL"),
        .option11: DisplayRepresentation(title: "10e6 cells/mcL"),
        .option12: DisplayRepresentation(title: "10e6cells/mcL"),
        .option13: DisplayRepresentation(title: "K/mm3"),
        .option14: DisplayRepresentation(title: "K/uL"),
        .option15: DisplayRepresentation(title: "Mill/mcl"),
        .option16: DisplayRepresentation(title: "Million/ul"),
        .option17: DisplayRepresentation(title: "Thous/mcL"),
        .option18: DisplayRepresentation(title: "Thousand/uL"),
        .option19: DisplayRepresentation(title: "X10E+09/L"),
        .option20: DisplayRepresentation(title: "X10E+12/L"),
        .option21: DisplayRepresentation(title: "cells/mcL"),
        .option22: DisplayRepresentation(title: "cells/microL"),
        .option23: DisplayRepresentation(title: "cells/uL"),
        .option24: DisplayRepresentation(title: "count/microL"),
        .option25: DisplayRepresentation(title: "m/cmm"),
        .option26: DisplayRepresentation(title: "m/mmm3"),
        .option27: DisplayRepresentation(title: "thou/mcL"),
        .option28: DisplayRepresentation(title: "x10(12)/L"),
        .option29: DisplayRepresentation(title: "x10(3)/mcL"),
        .option30: DisplayRepresentation(title: "x10(3)/microL"),
        .option31: DisplayRepresentation(title: "x10(6)/L"),
        .option32: DisplayRepresentation(title: "x10(6)/mcL"),
        .option33: DisplayRepresentation(title: "x10(6)/microL"),
        .option34: DisplayRepresentation(title: "x10(9)/L"),
        .option35: DisplayRepresentation(title: "x1000/mm3"),
        .option36: DisplayRepresentation(title: "x10E3/uL"),
        .option37: DisplayRepresentation(title: "x10E6/uL"),
        .option38: DisplayRepresentation(title: "x10^12/L"),
        .option39: DisplayRepresentation(title: "x10^3/mcL"),
        .option40: DisplayRepresentation(title: "x10^3/microL"),
        .option41: DisplayRepresentation(title: "x10^6/L"),
        .option42: DisplayRepresentation(title: "x10^6/mcL"),
        .option43: DisplayRepresentation(title: "x10^6/microL"),
        .option44: DisplayRepresentation(title: "x10^9/L"),
        .option45: DisplayRepresentation(title: "{cells}/uL")
    ]
}

enum CalcFib4_multidxAST_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "AST unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcFib4_multidxAST_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "IU/L"),
        .option1: DisplayRepresentation(title: "IntUnit/L"),
        .option2: DisplayRepresentation(title: "U/L"),
        .option3: DisplayRepresentation(title: "Unit/L"),
        .option4: DisplayRepresentation(title: "Units/L"),
        .option5: DisplayRepresentation(title: "mcKat/L")
    ]
}

enum CalcFib4_multidxALT_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "ALT unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcFib4_multidxALT_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "IU/L"),
        .option1: DisplayRepresentation(title: "IntUnit/L"),
        .option2: DisplayRepresentation(title: "U/L"),
        .option3: DisplayRepresentation(title: "Unit/L"),
        .option4: DisplayRepresentation(title: "Units/L"),
        .option5: DisplayRepresentation(title: "mcKat/L")
    ]
}

/// FIB-4 Index, an Indirect Marker for Liver Fibrosis in Adults (2026 update) — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFib4_multidxIntent: AppIntent {
    static let title: LocalizedStringResource = "FIB-4 Index, an Indirect Marker for Liver Fibrosis in Adults (2026 update)"
    static let description = IntentDescription(
        "Computes FIB-4 Index, an Indirect Marker for Liver Fibrosis in Adults (2026 update) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: fib4_multidx
    @Parameter(title: "Type Of Liver Disease")
    var Type_of_liver_disease: CalcFib4_multidxType_of_liver_diseaseOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcFib4_multidxAge_unitOptions

    @Parameter(title: "Platelets")
    var Platelets: Double

    @Parameter(title: "Platelets unit")
    var Platelets_unit: CalcFib4_multidxPlatelets_unitOptions

    @Parameter(title: "AST")
    var AST: Double

    @Parameter(title: "AST unit")
    var AST_unit: CalcFib4_multidxAST_unitOptions

    @Parameter(title: "ALT")
    var ALT: Double

    @Parameter(title: "ALT unit")
    var ALT_unit: CalcFib4_multidxALT_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Type_of_liver_disease": Type_of_liver_disease.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Platelets": String(Platelets),
            "Platelets_unit": Platelets_unit.rawValue,
            "AST": String(AST),
            "AST_unit": AST_unit.rawValue,
            "ALT": String(ALT),
            "ALT_unit": ALT_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "fib4_multidx", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "fib4_multidx"))
            await IntentDonations.donateCalculator(specID: "fib4_multidx")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "fib4_multidx"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGfr_ckd_epi_with_cystatin_2021SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGfr_ckd_epi_with_cystatin_2021SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcGfr_ckd_epi_with_cystatin_2021Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGfr_ckd_epi_with_cystatin_2021Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGfr_ckd_epi_with_cystatin_2021Serum_Creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGfr_ckd_epi_with_cystatin_2021Serum_Creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcGfr_ckd_epi_with_cystatin_2021Height_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcGfr_ckd_epi_with_cystatin_2021Height_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "inch(es)"),
        .option2: DisplayRepresentation(title: "inch"),
        .option3: DisplayRepresentation(title: "in"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m")
    ]
}

enum CalcGfr_ckd_epi_with_cystatin_2021Weight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGfr_ckd_epi_with_cystatin_2021Weight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb")
    ]
}

/// Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine and Cystatin C, without Race (2021) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGfr_ckd_epi_with_cystatin_2021Intent: AppIntent {
    static let title: LocalizedStringResource = "Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine and Cystatin C, without Race (2021)"
    static let description = IntentDescription(
        "Computes Glomerular Filtration Rate Estimation (eGFR) by CKD-EPI Equation with Creatinine and Cystatin C, without Race (2021) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: gfr_ckd_epi_with_cystatin_2021
    @Parameter(title: "Sex")
    var Sex: CalcGfr_ckd_epi_with_cystatin_2021SexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGfr_ckd_epi_with_cystatin_2021Age_unitOptions

    @Parameter(title: "Serum Creatinine")
    var Serum_Creatinine: Double

    @Parameter(title: "Serum Creatinine unit")
    var Serum_Creatinine_unit: CalcGfr_ckd_epi_with_cystatin_2021Serum_Creatinine_unitOptions

    @Parameter(title: "Cystatin C (mg/L)")
    var Cystatin_C: Double

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcGfr_ckd_epi_with_cystatin_2021Height_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcGfr_ckd_epi_with_cystatin_2021Weight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Serum_Creatinine": String(Serum_Creatinine),
            "Serum_Creatinine_unit": Serum_Creatinine_unit.rawValue,
            "Cystatin_C": String(Cystatin_C),
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "gfr_ckd_epi_with_cystatin_2021", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "gfr_ckd_epi_with_cystatin_2021"))
            await IntentDonations.donateCalculator(specID: "gfr_ckd_epi_with_cystatin_2021")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "gfr_ckd_epi_with_cystatin_2021"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMaggicAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcMaggicSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcMaggicEjection_Fraction_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ejection Fraction unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcMaggicEjection_Fraction_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "percent"),
        .option3: DisplayRepresentation(title: "rate"),
        .option4: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcMaggicSystolic_Blood_Pressure_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic Blood Pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcMaggicSystolic_Blood_Pressure_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "cmH2O"),
        .option2: DisplayRepresentation(title: "cm[H2O]"),
        .option3: DisplayRepresentation(title: "mm/Hg"),
        .option4: DisplayRepresentation(title: "mmHg"),
        .option5: DisplayRepresentation(title: "mm[Hg]"),
        .option6: DisplayRepresentation(title: "torr")
    ]
}

enum CalcMaggicCreatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMaggicCreatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcMaggicNYHA_ClassOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nyha Class"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcMaggicNYHA_ClassOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Class I"),
        .option1: DisplayRepresentation(title: "Class II"),
        .option2: DisplayRepresentation(title: "Class III"),
        .option3: DisplayRepresentation(title: "Class IV")
    ]
}

enum CalcMaggicOn_Beta_BlockerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "On Beta Blocker"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicOn_Beta_BlockerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcMaggicOn_ACEI_ARBOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "On Acei Arb"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicOn_ACEI_ARBOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcMaggicSmokerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Smoker"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicSmokerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcMaggicDiabetesOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Diabetes"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicDiabetesOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcMaggicCOPDOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Copd"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicCOPDOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcMaggicHF_Dx_Within_18_MonthsOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hf Dx Within 18 Months"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaggicHF_Dx_Within_18_MonthsOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

/// MAGGIC Score Predicting Heart Failure Survival — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMaggicIntent: AppIntent {
    static let title: LocalizedStringResource = "MAGGIC Score Predicting Heart Failure Survival"
    static let description = IntentDescription(
        "Computes MAGGIC Score Predicting Heart Failure Survival from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: maggic
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcMaggicAge_unitOptions

    @Parameter(title: "Sex")
    var Sex: CalcMaggicSexOptions

    @Parameter(title: "Ejection Fraction")
    var Ejection_Fraction: Double

    @Parameter(title: "Ejection Fraction unit")
    var Ejection_Fraction_unit: CalcMaggicEjection_Fraction_unitOptions

    @Parameter(title: "Systolic Blood Pressure")
    var Systolic_Blood_Pressure: Double

    @Parameter(title: "Systolic Blood Pressure unit")
    var Systolic_Blood_Pressure_unit: CalcMaggicSystolic_Blood_Pressure_unitOptions

    @Parameter(title: "Body Mass Index (kg/m^2)")
    var Body_Mass_Index: Double

    @Parameter(title: "Creatinine")
    var Creatinine: Double

    @Parameter(title: "Creatinine unit")
    var Creatinine_unit: CalcMaggicCreatinine_unitOptions

    @Parameter(title: "Nyha Class")
    var NYHA_Class: CalcMaggicNYHA_ClassOptions

    @Parameter(title: "On Beta Blocker")
    var On_Beta_Blocker: CalcMaggicOn_Beta_BlockerOptions

    @Parameter(title: "On Acei Arb")
    var On_ACEI_ARB: CalcMaggicOn_ACEI_ARBOptions

    @Parameter(title: "Smoker")
    var Smoker: CalcMaggicSmokerOptions

    @Parameter(title: "Diabetes")
    var Diabetes: CalcMaggicDiabetesOptions

    @Parameter(title: "Copd")
    var COPD: CalcMaggicCOPDOptions

    @Parameter(title: "Hf Dx Within 18 Months")
    var HF_Dx_Within_18_Months: CalcMaggicHF_Dx_Within_18_MonthsOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Sex": Sex.rawValue,
            "Ejection_Fraction": String(Ejection_Fraction),
            "Ejection_Fraction_unit": Ejection_Fraction_unit.rawValue,
            "Systolic_Blood_Pressure": String(Systolic_Blood_Pressure),
            "Systolic_Blood_Pressure_unit": Systolic_Blood_Pressure_unit.rawValue,
            "Body_Mass_Index": String(Body_Mass_Index),
            "Creatinine": String(Creatinine),
            "Creatinine_unit": Creatinine_unit.rawValue,
            "NYHA_Class": NYHA_Class.rawValue,
            "On_Beta_Blocker": On_Beta_Blocker.rawValue,
            "On_ACEI_ARB": On_ACEI_ARB.rawValue,
            "Smoker": Smoker.rawValue,
            "Diabetes": Diabetes.rawValue,
            "COPD": COPD.rawValue,
            "HF_Dx_Within_18_Months": HF_Dx_Within_18_Months.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "maggic", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "maggic"))
            await IntentDonations.donateCalculator(specID: "maggic")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "maggic"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMeld3SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMeld3SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcMeld3Bilirubin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bilirubin unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMeld3Bilirubin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcMeld3Creatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMeld3Creatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg/dL"),
        .option2: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcMeld3Albumin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Albumin unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcMeld3Albumin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/L"),
        .option1: DisplayRepresentation(title: "g/dL"),
        .option2: DisplayRepresentation(title: "gm/L"),
        .option3: DisplayRepresentation(title: "gm/dL"),
        .option4: DisplayRepresentation(title: "mg/L"),
        .option5: DisplayRepresentation(title: "mg/dL")
    ]
}

/// MELD 3.0 Score Including Serum Albumin — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMeld3Intent: AppIntent {
    static let title: LocalizedStringResource = "MELD 3.0 Score Including Serum Albumin"
    static let description = IntentDescription(
        "Computes MELD 3.0 Score Including Serum Albumin from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: meld3
    @Parameter(title: "Sex")
    var Sex: CalcMeld3SexOptions

    @Parameter(title: "Bilirubin")
    var Bilirubin: Double

    @Parameter(title: "Bilirubin unit")
    var Bilirubin_unit: CalcMeld3Bilirubin_unitOptions

    @Parameter(title: "Creatinine")
    var Creatinine: Double

    @Parameter(title: "Creatinine unit")
    var Creatinine_unit: CalcMeld3Creatinine_unitOptions

    @Parameter(title: "INR (ratio)")
    var INR: Double

    @Parameter(title: "Sodium (mEq/L)")
    var Sodium: Double

    @Parameter(title: "Albumin")
    var Albumin: Double

    @Parameter(title: "Albumin unit")
    var Albumin_unit: CalcMeld3Albumin_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Bilirubin": String(Bilirubin),
            "Bilirubin_unit": Bilirubin_unit.rawValue,
            "Creatinine": String(Creatinine),
            "Creatinine_unit": Creatinine_unit.rawValue,
            "INR": String(INR),
            "Sodium": String(Sodium),
            "Albumin": String(Albumin),
            "Albumin_unit": Albumin_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "meld3", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "meld3"))
            await IntentDonations.donateCalculator(specID: "meld3")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "meld3"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcNeonatalsepsisLocal_incidence_EOS_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Local incidence EOS"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcNeonatalsepsisLocal_incidence_EOS_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pull down"),
        .option1: DisplayRepresentation(title: "0.1/1000 births (38.952265)"),
        .option2: DisplayRepresentation(title: "0.2/1000 births (39.646367)"),
        .option3: DisplayRepresentation(title: "0.3/1000 births (incidence at KPNC) (40.0528)"),
        .option4: DisplayRepresentation(title: "0.4/1000 births (40.3415)"),
        .option5: DisplayRepresentation(title: "0.5/1000 births (national incidence per CDC) (40.5656)"),
        .option6: DisplayRepresentation(title: "0.6/1000 births (40.7489)"),
        .option7: DisplayRepresentation(title: "0.7/1000 births (40.903919)"),
        .option8: DisplayRepresentation(title: "0.8/1000 births (41.0384)"),
        .option9: DisplayRepresentation(title: "0.9/1000 births (41.1571)"),
        .option10: DisplayRepresentation(title: "1/1000 births (41.263432)"),
        .option11: DisplayRepresentation(title: "2/1000 births (41.965852)"),
        .option12: DisplayRepresentation(title: "4/1000 births (42.676976)")
    ]
}

enum CalcNeonatalsepsisGestation_weeks_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Gestation weeks"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10

    static let caseDisplayRepresentations: [CalcNeonatalsepsisGestation_weeks_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pull down"),
        .option1: DisplayRepresentation(title: "34 weeks"),
        .option2: DisplayRepresentation(title: "35 weeks"),
        .option3: DisplayRepresentation(title: "36 weeks"),
        .option4: DisplayRepresentation(title: "37 weeks"),
        .option5: DisplayRepresentation(title: "38 weeks"),
        .option6: DisplayRepresentation(title: "39 weeks"),
        .option7: DisplayRepresentation(title: "40 weeks"),
        .option8: DisplayRepresentation(title: "41 weeks"),
        .option9: DisplayRepresentation(title: "42 weeks"),
        .option10: DisplayRepresentation(title: "43 weeks")
    ]
}

enum CalcNeonatalsepsisGestation_days_pulldownOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Gestation days"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcNeonatalsepsisGestation_days_pulldownOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "0 days"),
        .option1: DisplayRepresentation(title: "1 day"),
        .option2: DisplayRepresentation(title: "2 days"),
        .option3: DisplayRepresentation(title: "3 days"),
        .option4: DisplayRepresentation(title: "4 days"),
        .option5: DisplayRepresentation(title: "5 days"),
        .option6: DisplayRepresentation(title: "6 days")
    ]
}

enum CalcNeonatalsepsisHighest_antepartum_maternal_temperature_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Highest antepartum maternal temperature unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcNeonatalsepsisHighest_antepartum_maternal_temperature_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Cel"),
        .option1: DisplayRepresentation(title: "Degrees C"),
        .option2: DisplayRepresentation(title: "Degrees F"),
        .option3: DisplayRepresentation(title: "degC"),
        .option4: DisplayRepresentation(title: "degF")
    ]
}

enum CalcNeonatalsepsisHours_since_ROM_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hours since ROM unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9

    static let caseDisplayRepresentations: [CalcNeonatalsepsisHours_since_ROM_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "days"),
        .option1: DisplayRepresentation(title: "day"),
        .option2: DisplayRepresentation(title: "hrs"),
        .option3: DisplayRepresentation(title: "hr"),
        .option4: DisplayRepresentation(title: "minutes"),
        .option5: DisplayRepresentation(title: "min"),
        .option6: DisplayRepresentation(title: "seconds"),
        .option7: DisplayRepresentation(title: "second"),
        .option8: DisplayRepresentation(title: "sec"),
        .option9: DisplayRepresentation(title: "s")
    ]
}

enum CalcNeonatalsepsisMaternal_GBS_statusOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Maternal Gbs Status"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNeonatalsepsisMaternal_GBS_statusOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Negative"),
        .option1: DisplayRepresentation(title: "Positive"),
        .option2: DisplayRepresentation(title: "Unknown")
    ]
}

enum CalcNeonatalsepsisIntrapartum_antibioticsOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Intrapartum Antibiotics"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNeonatalsepsisIntrapartum_antibioticsOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Broad spectrum ≥4 hours prior to birth"),
        .option1: DisplayRepresentation(title: "Broad spectrum 2 to 3"),
        .option2: DisplayRepresentation(title: "GBS specific ≥2 hours prior to birth"),
        .option3: DisplayRepresentation(title: "None or any antibiotic <2 hours prior to birth")
    ]
}

enum CalcNeonatalsepsisClinical_exam_LROptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Clinical Exam Lr"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNeonatalsepsisClinical_exam_LROptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Well appearing"),
        .option1: DisplayRepresentation(title: "Equivocal exam"),
        .option2: DisplayRepresentation(title: "Ill appearing")
    ]
}

/// Neonatal Early-Onset Sepsis Risk Prediction — one of the bundled native calculators (Infectious Disease).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcNeonatalsepsisIntent: AppIntent {
    static let title: LocalizedStringResource = "Neonatal Early-Onset Sepsis Risk Prediction"
    static let description = IntentDescription(
        "Computes Neonatal Early-Onset Sepsis Risk Prediction from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: neonatalsepsis
    @Parameter(title: "Local incidence EOS")
    var Local_incidence_EOS_pulldown: CalcNeonatalsepsisLocal_incidence_EOS_pulldownOptions

    @Parameter(title: "Gestation weeks")
    var Gestation_weeks_pulldown: CalcNeonatalsepsisGestation_weeks_pulldownOptions

    @Parameter(title: "Gestation days")
    var Gestation_days_pulldown: CalcNeonatalsepsisGestation_days_pulldownOptions

    @Parameter(title: "Highest antepartum maternal temperature")
    var Highest_antepartum_maternal_temperature: Double

    @Parameter(title: "Highest antepartum maternal temperature unit")
    var Highest_antepartum_maternal_temperature_unit: CalcNeonatalsepsisHighest_antepartum_maternal_temperature_unitOptions

    @Parameter(title: "Hours since ROM")
    var Hours_since_ROM: Double

    @Parameter(title: "Hours since ROM unit")
    var Hours_since_ROM_unit: CalcNeonatalsepsisHours_since_ROM_unitOptions

    @Parameter(title: "Maternal Gbs Status")
    var Maternal_GBS_status: CalcNeonatalsepsisMaternal_GBS_statusOptions

    @Parameter(title: "Intrapartum Antibiotics")
    var Intrapartum_antibiotics: CalcNeonatalsepsisIntrapartum_antibioticsOptions

    @Parameter(title: "Clinical Exam Lr")
    var Clinical_exam_LR: CalcNeonatalsepsisClinical_exam_LROptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Local_incidence_EOS_pulldown": Local_incidence_EOS_pulldown.rawValue,
            "Gestation_weeks_pulldown": Gestation_weeks_pulldown.rawValue,
            "Gestation_days_pulldown": Gestation_days_pulldown.rawValue,
            "Highest_antepartum_maternal_temperature": String(Highest_antepartum_maternal_temperature),
            "Highest_antepartum_maternal_temperature_unit": Highest_antepartum_maternal_temperature_unit.rawValue,
            "Hours_since_ROM": String(Hours_since_ROM),
            "Hours_since_ROM_unit": Hours_since_ROM_unit.rawValue,
            "Maternal_GBS_status": Maternal_GBS_status.rawValue,
            "Intrapartum_antibiotics": Intrapartum_antibiotics.rawValue,
            "Clinical_exam_LR": Clinical_exam_LR.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "neonatalsepsis", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "neonatalsepsis"))
            await IntentDonations.donateCalculator(specID: "neonatalsepsis")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "neonatalsepsis"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPft_gli_22SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPft_gli_22SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcPft_gli_22Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPft_gli_22Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "yr"),
        .option1: DisplayRepresentation(title: "mo")
    ]
}

enum CalcPft_gli_22Height_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPft_gli_22Height_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

enum CalcPft_gli_22MFEV1_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Measured FEV 1 unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPft_gli_22MFEV1_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "mL")
    ]
}

enum CalcPft_gli_22MFVC_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Measured FVC unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPft_gli_22MFVC_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "mL")
    ]
}

/// PFT predicted values by 2022 race-neutral GLI equations, ages 3 to 95 — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPft_gli_22Intent: AppIntent {
    static let title: LocalizedStringResource = "PFT predicted values by 2022 race-neutral GLI equations, ages 3 to 95"
    static let description = IntentDescription(
        "Computes PFT predicted values by 2022 race-neutral GLI equations, ages 3 to 95 from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: pft_gli_22
    @Parameter(title: "Sex")
    var Sex: CalcPft_gli_22SexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcPft_gli_22Age_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcPft_gli_22Height_unitOptions

    @Parameter(title: "Measured FEV 1")
    var MFEV1: Double

    @Parameter(title: "Measured FEV 1 unit")
    var MFEV1_unit: CalcPft_gli_22MFEV1_unitOptions

    @Parameter(title: "Measured FVC")
    var MFVC: Double

    @Parameter(title: "Measured FVC unit")
    var MFVC_unit: CalcPft_gli_22MFVC_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "MFEV1": String(MFEV1),
            "MFEV1_unit": MFEV1_unit.rawValue,
            "MFVC": String(MFVC),
            "MFVC_unit": MFVC_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "pft_gli_22", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "pft_gli_22"))
            await IntentDonations.donateCalculator(specID: "pft_gli_22")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "pft_gli_22"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcQtintervalcorrectionQT_Interval_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "QT Interval unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcQtintervalcorrectionQT_Interval_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "msec"),
        .option1: DisplayRepresentation(title: "sec")
    ]
}

/// QT Interval Correction (EKG) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcQtintervalcorrectionIntent: AppIntent {
    static let title: LocalizedStringResource = "QT Interval Correction (EKG)"
    static let description = IntentDescription(
        "Computes QT Interval Correction (EKG) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: qtintervalcorrection
    @Parameter(title: "QT Interval")
    var QT_Interval: Double

    @Parameter(title: "QT Interval unit")
    var QT_Interval_unit: CalcQtintervalcorrectionQT_Interval_unitOptions

    @Parameter(title: "Heart Rate (bpm)")
    var Heart_Rate: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "QT_Interval": String(QT_Interval),
            "QT_Interval_unit": QT_Interval_unit.rawValue,
            "Heart_Rate": String(Heart_Rate),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "qtintervalcorrection", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "qtintervalcorrection"))
            await IntentDonations.donateCalculator(specID: "qtintervalcorrection")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "qtintervalcorrection"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcKt_V_Formulae_MultiBUN_Pre_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "BUN Pre unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcKt_V_Formulae_MultiBUN_Pre_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcKt_V_Formulae_MultiBUN_Post_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "BUN Post unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcKt_V_Formulae_MultiBUN_Post_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcKt_V_Formulae_MultiHours_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hours unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcKt_V_Formulae_MultiHours_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "hr"),
        .option1: DisplayRepresentation(title: "min"),
        .option2: DisplayRepresentation(title: "sec")
    ]
}

enum CalcKt_V_Formulae_MultiUF_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "UF Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcKt_V_Formulae_MultiUF_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

enum CalcKt_V_Formulae_MultiWeight_Post_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight Post unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcKt_V_Formulae_MultiWeight_Post_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

/// Kt/V Dialysis Dose Formulae — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcKt_V_Formulae_MultiIntent: AppIntent {
    static let title: LocalizedStringResource = "Kt/V Dialysis Dose Formulae"
    static let description = IntentDescription(
        "Computes Kt/V Dialysis Dose Formulae from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Kt_V_Formulae_Multi
    @Parameter(title: "BUN Pre")
    var BUN_Pre: Double

    @Parameter(title: "BUN Pre unit")
    var BUN_Pre_unit: CalcKt_V_Formulae_MultiBUN_Pre_unitOptions

    @Parameter(title: "BUN Post")
    var BUN_Post: Double

    @Parameter(title: "BUN Post unit")
    var BUN_Post_unit: CalcKt_V_Formulae_MultiBUN_Post_unitOptions

    @Parameter(title: "Hours")
    var Hours: Double

    @Parameter(title: "Hours unit")
    var Hours_unit: CalcKt_V_Formulae_MultiHours_unitOptions

    @Parameter(title: "UF Vol")
    var UF_Vol: Double

    @Parameter(title: "UF Vol unit")
    var UF_Vol_unit: CalcKt_V_Formulae_MultiUF_Vol_unitOptions

    @Parameter(title: "Weight Post")
    var Weight_Post: Double

    @Parameter(title: "Weight Post unit")
    var Weight_Post_unit: CalcKt_V_Formulae_MultiWeight_Post_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "BUN_Pre": String(BUN_Pre),
            "BUN_Pre_unit": BUN_Pre_unit.rawValue,
            "BUN_Post": String(BUN_Post),
            "BUN_Post_unit": BUN_Post_unit.rawValue,
            "Hours": String(Hours),
            "Hours_unit": Hours_unit.rawValue,
            "UF_Vol": String(UF_Vol),
            "UF_Vol_unit": UF_Vol_unit.rawValue,
            "Weight_Post": String(Weight_Post),
            "Weight_Post_unit": Weight_Post_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Kt_V_Formulae_Multi", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Kt_V_Formulae_Multi"))
            await IntentDonations.donateCalculator(specID: "Kt_V_Formulae_Multi")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Kt_V_Formulae_Multi"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcLikelihoodSensitivity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensitivity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLikelihoodSensitivity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcLikelihoodSpecificity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Specificity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLikelihoodSpecificity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Likelihood Ratio — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLikelihoodIntent: AppIntent {
    static let title: LocalizedStringResource = "Likelihood Ratio"
    static let description = IntentDescription(
        "Computes Likelihood Ratio from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Likelihood
    @Parameter(title: "Sensitivity")
    var Sensitivity: Double

    @Parameter(title: "Sensitivity unit")
    var Sensitivity_unit: CalcLikelihoodSensitivity_unitOptions

    @Parameter(title: "Specificity")
    var Specificity: Double

    @Parameter(title: "Specificity unit")
    var Specificity_unit: CalcLikelihoodSpecificity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sensitivity": String(Sensitivity),
            "Sensitivity_unit": Sensitivity_unit.rawValue,
            "Specificity": String(Specificity),
            "Specificity_unit": Specificity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Likelihood", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Likelihood"))
            await IntentDonations.donateCalculator(specID: "Likelihood")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Likelihood"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Likelihood Ratio of Negative from Raw Data — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLikelihoodRNDataIntent: AppIntent {
    static let title: LocalizedStringResource = "Likelihood Ratio of Negative from Raw Data"
    static let description = IntentDescription(
        "Computes Likelihood Ratio of Negative from Raw Data from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: LikelihoodRNData
    @Parameter(title: "True Pos (#)")
    var True_Pos: Double

    @Parameter(title: "False Pos (#)")
    var False_Pos: Double

    @Parameter(title: "True Neg (#)")
    var True_Neg: Double

    @Parameter(title: "False Neg (#)")
    var False_Neg: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "True_Pos": String(True_Pos),
            "False_Pos": String(False_Pos),
            "True_Neg": String(True_Neg),
            "False_Neg": String(False_Neg),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "LikelihoodRNData", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "LikelihoodRNData"))
            await IntentDonations.donateCalculator(specID: "LikelihoodRNData")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "LikelihoodRNData"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Likelihood Ratio of Positive from Raw Data — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLikelihoodRPDataIntent: AppIntent {
    static let title: LocalizedStringResource = "Likelihood Ratio of Positive from Raw Data"
    static let description = IntentDescription(
        "Computes Likelihood Ratio of Positive from Raw Data from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: LikelihoodRPData
    @Parameter(title: "True Pos (#)")
    var True_Pos: Double

    @Parameter(title: "False Pos (#)")
    var False_Pos: Double

    @Parameter(title: "True Neg (#)")
    var True_Neg: Double

    @Parameter(title: "False Neg (#)")
    var False_Neg: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "True_Pos": String(True_Pos),
            "False_Pos": String(False_Pos),
            "True_Neg": String(True_Neg),
            "False_Neg": String(False_Neg),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "LikelihoodRPData", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "LikelihoodRPData"))
            await IntentDonations.donateCalculator(specID: "LikelihoodRPData")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "LikelihoodRPData"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcLungVolumesExp_Reserve_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Exp Reserve Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLungVolumesExp_Reserve_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

enum CalcLungVolumesResidual_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Residual Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLungVolumesResidual_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

enum CalcLungVolumesInsp_Reserve_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Insp Reserve Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLungVolumesInsp_Reserve_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

enum CalcLungVolumesTidal_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tidal Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLungVolumesTidal_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

enum CalcLungVolumesClosing_Vol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Closing Vol unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcLungVolumesClosing_Vol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

/// Lung Volume — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcLungVolumesIntent: AppIntent {
    static let title: LocalizedStringResource = "Lung Volume"
    static let description = IntentDescription(
        "Computes Lung Volume from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: LungVolumes
    @Parameter(title: "Exp Reserve Vol")
    var Exp_Reserve_Vol: Double

    @Parameter(title: "Exp Reserve Vol unit")
    var Exp_Reserve_Vol_unit: CalcLungVolumesExp_Reserve_Vol_unitOptions

    @Parameter(title: "Residual Vol")
    var Residual_Vol: Double

    @Parameter(title: "Residual Vol unit")
    var Residual_Vol_unit: CalcLungVolumesResidual_Vol_unitOptions

    @Parameter(title: "Insp Reserve Vol")
    var Insp_Reserve_Vol: Double

    @Parameter(title: "Insp Reserve Vol unit")
    var Insp_Reserve_Vol_unit: CalcLungVolumesInsp_Reserve_Vol_unitOptions

    @Parameter(title: "Tidal Vol")
    var Tidal_Vol: Double

    @Parameter(title: "Tidal Vol unit")
    var Tidal_Vol_unit: CalcLungVolumesTidal_Vol_unitOptions

    @Parameter(title: "Closing Vol")
    var Closing_Vol: Double

    @Parameter(title: "Closing Vol unit")
    var Closing_Vol_unit: CalcLungVolumesClosing_Vol_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Exp_Reserve_Vol": String(Exp_Reserve_Vol),
            "Exp_Reserve_Vol_unit": Exp_Reserve_Vol_unit.rawValue,
            "Residual_Vol": String(Residual_Vol),
            "Residual_Vol_unit": Residual_Vol_unit.rawValue,
            "Insp_Reserve_Vol": String(Insp_Reserve_Vol),
            "Insp_Reserve_Vol_unit": Insp_Reserve_Vol_unit.rawValue,
            "Tidal_Vol": String(Tidal_Vol),
            "Tidal_Vol_unit": Tidal_Vol_unit.rawValue,
            "Closing_Vol": String(Closing_Vol),
            "Closing_Vol_unit": Closing_Vol_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "LungVolumes", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "LungVolumes"))
            await IntentDonations.donateCalculator(specID: "LungVolumes")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "LungVolumes"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// M.I. Criteria for Likelyhood in Chest Pain with LBBB — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMICriteriaLBBBIntent: AppIntent {
    static let title: LocalizedStringResource = "M.I. Criteria for Likelyhood in Chest Pain with LBBB"
    static let description = IntentDescription(
        "Computes M.I. Criteria for Likelyhood in Chest Pain with LBBB from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MICriteriaLBBB
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MICriteriaLBBB", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MICriteriaLBBB"))
            await IntentDonations.donateCalculator(specID: "MICriteriaLBBB")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MICriteriaLBBB"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMODSPaO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "PaO2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcMODSPaO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcMODSFIO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "FIO2 unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMODSFIO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%O2"),
        .option1: DisplayRepresentation(title: "fractionO2"),
        .option2: DisplayRepresentation(title: "litresO2")
    ]
}

enum CalcMODSCentral_Venous_Pressure_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Central Venous Pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcMODSCentral_Venous_Pressure_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcMODSMean_Arterial_Pressure_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mean Arterial Pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcMODSMean_Arterial_Pressure_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcMODSPlatelets_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Platelets unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcMODSPlatelets_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "#/mcL"),
        .option1: DisplayRepresentation(title: "#/microL"),
        .option2: DisplayRepresentation(title: "/mcL"),
        .option3: DisplayRepresentation(title: "/microL"),
        .option4: DisplayRepresentation(title: "10E+9/L"),
        .option5: DisplayRepresentation(title: "Mill/mcl"),
        .option6: DisplayRepresentation(title: "Thous/mcL"),
        .option7: DisplayRepresentation(title: "X10E+09/L"),
        .option8: DisplayRepresentation(title: "cells/mcL"),
        .option9: DisplayRepresentation(title: "cells/microL"),
        .option10: DisplayRepresentation(title: "x10(3)/mcL"),
        .option11: DisplayRepresentation(title: "x10(3)/microL"),
        .option12: DisplayRepresentation(title: "x10(6)/L"),
        .option13: DisplayRepresentation(title: "x10(6)/mcL"),
        .option14: DisplayRepresentation(title: "x10(6)/microL"),
        .option15: DisplayRepresentation(title: "x10(9)/L"),
        .option16: DisplayRepresentation(title: "x1000/mm3"),
        .option17: DisplayRepresentation(title: "x10^3/mcL"),
        .option18: DisplayRepresentation(title: "x10^3/microL"),
        .option19: DisplayRepresentation(title: "x10^6/L"),
        .option20: DisplayRepresentation(title: "x10^6/mcL"),
        .option21: DisplayRepresentation(title: "x10^6/microL"),
        .option22: DisplayRepresentation(title: "x10^9/L")
    ]
}

enum CalcMODSBilirubin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bilirubin unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMODSBilirubin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcMODSCreatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcMODSCreatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

/// Multiple Organ Dysfunction Score (MODS) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMODSIntent: AppIntent {
    static let title: LocalizedStringResource = "Multiple Organ Dysfunction Score (MODS)"
    static let description = IntentDescription(
        "Computes Multiple Organ Dysfunction Score (MODS) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MODS
    @Parameter(title: "PaO2")
    var PaO2: Double

    @Parameter(title: "PaO2 unit")
    var PaO2_unit: CalcMODSPaO2_unitOptions

    @Parameter(title: "FIO2")
    var FIO2: Double

    @Parameter(title: "FIO2 unit")
    var FIO2_unit: CalcMODSFIO2_unitOptions

    @Parameter(title: "Central Venous Pressure")
    var Central_Venous_Pressure: Double

    @Parameter(title: "Central Venous Pressure unit")
    var Central_Venous_Pressure_unit: CalcMODSCentral_Venous_Pressure_unitOptions

    @Parameter(title: "Mean Arterial Pressure")
    var Mean_Arterial_Pressure: Double

    @Parameter(title: "Mean Arterial Pressure unit")
    var Mean_Arterial_Pressure_unit: CalcMODSMean_Arterial_Pressure_unitOptions

    @Parameter(title: "Heart Rate (beats/min)")
    var Heart_Rate: Double

    @Parameter(title: "Platelets")
    var Platelets: Double

    @Parameter(title: "Platelets unit")
    var Platelets_unit: CalcMODSPlatelets_unitOptions

    @Parameter(title: "Bilirubin")
    var Bilirubin: Double

    @Parameter(title: "Bilirubin unit")
    var Bilirubin_unit: CalcMODSBilirubin_unitOptions

    @Parameter(title: "Creatinine")
    var Creatinine: Double

    @Parameter(title: "Creatinine unit")
    var Creatinine_unit: CalcMODSCreatinine_unitOptions

    @Parameter(title: "Glasgow Coma Score (points)")
    var Glasgow_Coma_Score: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "PaO2": String(PaO2),
            "PaO2_unit": PaO2_unit.rawValue,
            "FIO2": String(FIO2),
            "FIO2_unit": FIO2_unit.rawValue,
            "Central_Venous_Pressure": String(Central_Venous_Pressure),
            "Central_Venous_Pressure_unit": Central_Venous_Pressure_unit.rawValue,
            "Mean_Arterial_Pressure": String(Mean_Arterial_Pressure),
            "Mean_Arterial_Pressure_unit": Mean_Arterial_Pressure_unit.rawValue,
            "Heart_Rate": String(Heart_Rate),
            "Platelets": String(Platelets),
            "Platelets_unit": Platelets_unit.rawValue,
            "Bilirubin": String(Bilirubin),
            "Bilirubin_unit": Bilirubin_unit.rawValue,
            "Creatinine": String(Creatinine),
            "Creatinine_unit": Creatinine_unit.rawValue,
            "Glasgow_Coma_Score": String(Glasgow_Coma_Score),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MODS", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MODS"))
            await IntentDonations.donateCalculator(specID: "MODS")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MODS"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMaintenanceFluidChildrenWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMaintenanceFluidChildrenWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// Maintenance Fluid Calculation for Children — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMaintenanceFluidChildrenIntent: AppIntent {
    static let title: LocalizedStringResource = "Maintenance Fluid Calculation for Children"
    static let description = IntentDescription(
        "Computes Maintenance Fluid Calculation for Children from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MaintenanceFluidChildren
    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcMaintenanceFluidChildrenWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MaintenanceFluidChildren", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MaintenanceFluidChildren"))
            await IntentDonations.donateCalculator(specID: "MaintenanceFluidChildren")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MaintenanceFluidChildren"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMartinLDLTotal_Cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMartinLDLTotal_Cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcMartinLDLHDL_Cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HDL Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMartinLDLHDL_Cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

/// Martin Equation for Low Density Lipoprotein (LDL-C) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMartinLDLIntent: AppIntent {
    static let title: LocalizedStringResource = "Martin Equation for Low Density Lipoprotein (LDL-C)"
    static let description = IntentDescription(
        "Computes Martin Equation for Low Density Lipoprotein (LDL-C) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MartinLDL
    @Parameter(title: "Total Cholesterol")
    var Total_Cholesterol: Double

    @Parameter(title: "Total Cholesterol unit")
    var Total_Cholesterol_unit: CalcMartinLDLTotal_Cholesterol_unitOptions

    @Parameter(title: "HDL Cholesterol")
    var HDL_Cholesterol: Double

    @Parameter(title: "HDL Cholesterol unit")
    var HDL_Cholesterol_unit: CalcMartinLDLHDL_Cholesterol_unitOptions

    @Parameter(title: "Triglycerides")
    var Triglycerides: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Total_Cholesterol": String(Total_Cholesterol),
            "Total_Cholesterol_unit": Total_Cholesterol_unit.rawValue,
            "HDL_Cholesterol": String(HDL_Cholesterol),
            "HDL_Cholesterol_unit": HDL_Cholesterol_unit.rawValue,
            "Triglycerides": String(Triglycerides),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MartinLDL", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MartinLDL"))
            await IntentDonations.donateCalculator(specID: "MartinLDL")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MartinLDL"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// MEDS Score: Mortality in ER Sepsis — one of the bundled native calculators (Infectious Disease).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMedsScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "MEDS Score: Mortality in ER Sepsis"
    static let description = IntentDescription(
        "Computes MEDS Score: Mortality in ER Sepsis from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MedsScore
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt7: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt8: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil, checklist_opt7 ? "cc8" : nil, checklist_opt8 ? "cc9" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MedsScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MedsScore"))
            await IntentDonations.donateCalculator(specID: "MedsScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MedsScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMifflinStJeorSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMifflinStJeorSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcMifflinStJeorAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMifflinStJeorAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcMifflinStJeorWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcMifflinStJeorWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

enum CalcMifflinStJeorHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcMifflinStJeorHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

/// Mifflin-St. Jeor Resting Energy Expenditure (REE) — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMifflinStJeorIntent: AppIntent {
    static let title: LocalizedStringResource = "Mifflin-St. Jeor Resting Energy Expenditure (REE)"
    static let description = IntentDescription(
        "Computes Mifflin-St. Jeor Resting Energy Expenditure (REE) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: MifflinStJeor
    @Parameter(title: "Sex")
    var Sex: CalcMifflinStJeorSexOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcMifflinStJeorAge_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcMifflinStJeorWeight_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcMifflinStJeorHeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "MifflinStJeor", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "MifflinStJeor"))
            await IntentDonations.donateCalculator(specID: "MifflinStJeor")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "MifflinStJeor"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcMilanCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Number And Size Of Hepatocellular Carcinoma Tumors In The Liver"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcMilanCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcMilanCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tumor Invasion Of Lymph Nodes"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMilanCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcMilanCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tumor Invasion Of Blood Vessels"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcMilanCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// Milan Criteria in Liver Transplantation for Hepatocellular Carcinoma — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcMilanIntent: AppIntent {
    static let title: LocalizedStringResource = "Milan Criteria in Liver Transplantation for Hepatocellular Carcinoma"
    static let description = IntentDescription(
        "Computes Milan Criteria in Liver Transplantation for Hepatocellular Carcinoma from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Milan
    @Parameter(title: "Number And Size Of Hepatocellular Carcinoma Tumors In The Liver")
    var cc1: CalcMilanCc1Options

    @Parameter(title: "Tumor Invasion Of Lymph Nodes")
    var cc2: CalcMilanCc2Options

    @Parameter(title: "Tumor Invasion Of Blood Vessels")
    var cc3: CalcMilanCc3Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Milan", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Milan"))
            await IntentDonations.donateCalculator(specID: "Milan")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Milan"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcNIHStrokeScoreCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Level Of Consciousness"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcNIHStrokeScoreCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Patient Knows Month And Own Age"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcNIHStrokeScoreCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Patient Opens And Close Eyes On Command"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcNIHStrokeScoreCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Best Gaze (Only Horizontal Eye Movement)"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcNIHStrokeScoreCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Visual Field Testing"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcNIHStrokeScoreCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Facial Paresis (Ask Patient To Show Teeth Or Raise Eyebrows And Close Eye"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcNIHStrokeScoreCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Motor Function Of Right Arm"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcNIHStrokeScoreCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Motor Function Of Left Arm"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcNIHStrokeScoreCc9Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Motor Function Of Right Leg"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc9Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcNIHStrokeScoreCc10Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Motor Function Of Left Leg"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc10Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcNIHStrokeScoreCc11Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Limb Ataxia"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc11Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcNIHStrokeScoreCc12Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensory By Pinprick"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc12Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcNIHStrokeScoreCc13Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Language"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc13Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcNIHStrokeScoreCc14Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Dysarthria"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc14Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcNIHStrokeScoreCc15Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Extinction And Inattention"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNIHStrokeScoreCc15Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// NIH Stroke Score — one of the bundled native calculators (Neurology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcNIHStrokeScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "NIH Stroke Score"
    static let description = IntentDescription(
        "Computes NIH Stroke Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: NIHStrokeScore
    @Parameter(title: "Level Of Consciousness")
    var cc1: CalcNIHStrokeScoreCc1Options

    @Parameter(title: "Patient Knows Month And Own Age")
    var cc2: CalcNIHStrokeScoreCc2Options

    @Parameter(title: "Patient Opens And Close Eyes On Command")
    var cc3: CalcNIHStrokeScoreCc3Options

    @Parameter(title: "Best Gaze (Only Horizontal Eye Movement)")
    var cc4: CalcNIHStrokeScoreCc4Options

    @Parameter(title: "Visual Field Testing")
    var cc5: CalcNIHStrokeScoreCc5Options

    @Parameter(title: "Facial Paresis (Ask Patient To Show Teeth Or Raise Eyebrows And Close Eye")
    var cc6: CalcNIHStrokeScoreCc6Options

    @Parameter(title: "Motor Function Of Right Arm")
    var cc7: CalcNIHStrokeScoreCc7Options

    @Parameter(title: "Motor Function Of Left Arm")
    var cc8: CalcNIHStrokeScoreCc8Options

    @Parameter(title: "Motor Function Of Right Leg")
    var cc9: CalcNIHStrokeScoreCc9Options

    @Parameter(title: "Motor Function Of Left Leg")
    var cc10: CalcNIHStrokeScoreCc10Options

    @Parameter(title: "Limb Ataxia")
    var cc11: CalcNIHStrokeScoreCc11Options

    @Parameter(title: "Sensory By Pinprick")
    var cc12: CalcNIHStrokeScoreCc12Options

    @Parameter(title: "Language")
    var cc13: CalcNIHStrokeScoreCc13Options

    @Parameter(title: "Dysarthria")
    var cc14: CalcNIHStrokeScoreCc14Options

    @Parameter(title: "Extinction And Inattention")
    var cc15: CalcNIHStrokeScoreCc15Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc9": cc9.rawValue,
            "cc10": cc10.rawValue,
            "cc11": cc11.rawValue,
            "cc12": cc12.rawValue,
            "cc13": cc13.rawValue,
            "cc14": cc14.rawValue,
            "cc15": cc15.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "NIHStrokeScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "NIHStrokeScore"))
            await IntentDonations.donateCalculator(specID: "NIHStrokeScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "NIHStrokeScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcNegPredValPrevalence_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prevalence unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNegPredValPrevalence_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcNegPredValSensitivity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensitivity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNegPredValSensitivity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcNegPredValSpecificity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Specificity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcNegPredValSpecificity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Negative Predictive Value of a Test — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcNegPredValIntent: AppIntent {
    static let title: LocalizedStringResource = "Negative Predictive Value of a Test"
    static let description = IntentDescription(
        "Computes Negative Predictive Value of a Test from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: NegPredVal
    @Parameter(title: "Prevalence")
    var Prevalence: Double

    @Parameter(title: "Prevalence unit")
    var Prevalence_unit: CalcNegPredValPrevalence_unitOptions

    @Parameter(title: "Sensitivity")
    var Sensitivity: Double

    @Parameter(title: "Sensitivity unit")
    var Sensitivity_unit: CalcNegPredValSensitivity_unitOptions

    @Parameter(title: "Specificity")
    var Specificity: Double

    @Parameter(title: "Specificity unit")
    var Specificity_unit: CalcNegPredValSpecificity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prevalence": String(Prevalence),
            "Prevalence_unit": Prevalence_unit.rawValue,
            "Sensitivity": String(Sensitivity),
            "Sensitivity_unit": Sensitivity_unit.rawValue,
            "Specificity": String(Specificity),
            "Specificity_unit": Specificity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "NegPredVal", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "NegPredVal"))
            await IntentDonations.donateCalculator(specID: "NegPredVal")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "NegPredVal"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPaO2_FIO2RatioP_aO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "p aO2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcPaO2_FIO2RatioP_aO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcPaO2_FIO2RatioFIO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "FIO2 unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPaO2_FIO2RatioFIO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%O2"),
        .option1: DisplayRepresentation(title: "fractionO2"),
        .option2: DisplayRepresentation(title: "litresO2")
    ]
}

/// paO2 / FIO2 Ratio (for MODS Calculation) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPaO2_FIO2RatioIntent: AppIntent {
    static let title: LocalizedStringResource = "paO2 / FIO2 Ratio (for MODS Calculation)"
    static let description = IntentDescription(
        "Computes paO2 / FIO2 Ratio (for MODS Calculation) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PaO2_FIO2Ratio
    @Parameter(title: "p aO2")
    var p_aO2: Double

    @Parameter(title: "p aO2 unit")
    var p_aO2_unit: CalcPaO2_FIO2RatioP_aO2_unitOptions

    @Parameter(title: "FIO2")
    var FIO2: Double

    @Parameter(title: "FIO2 unit")
    var FIO2_unit: CalcPaO2_FIO2RatioFIO2_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "p_aO2": String(p_aO2),
            "p_aO2_unit": p_aO2_unit.rawValue,
            "FIO2": String(FIO2),
            "FIO2_unit": FIO2_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PaO2_FIO2Ratio", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PaO2_FIO2Ratio"))
            await IntentDonations.donateCalculator(specID: "PaO2_FIO2Ratio")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PaO2_FIO2Ratio"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPeakExpFlowHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPeakExpFlowHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

enum CalcPeakExpFlowAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcPeakExpFlowAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

/// Peak Expiratory Flow Prediction — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPeakExpFlowIntent: AppIntent {
    static let title: LocalizedStringResource = "Peak Expiratory Flow Prediction"
    static let description = IntentDescription(
        "Computes Peak Expiratory Flow Prediction from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PeakExpFlow
    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcPeakExpFlowHeight_unitOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcPeakExpFlowAge_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PeakExpFlow", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PeakExpFlow"))
            await IntentDonations.donateCalculator(specID: "PeakExpFlow")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PeakExpFlow"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPneumoThoraxLung_Diameter_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Lung Diameter unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcPneumoThoraxLung_Diameter_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcPneumoThoraxHemithorax_Diameter_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hemithorax Diameter unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcPneumoThoraxHemithorax_Diameter_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

/// Pneumothorax Degree of Collapse — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPneumoThoraxIntent: AppIntent {
    static let title: LocalizedStringResource = "Pneumothorax Degree of Collapse"
    static let description = IntentDescription(
        "Computes Pneumothorax Degree of Collapse from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PneumoThorax
    @Parameter(title: "Lung Diameter")
    var Lung_Diameter: Double

    @Parameter(title: "Lung Diameter unit")
    var Lung_Diameter_unit: CalcPneumoThoraxLung_Diameter_unitOptions

    @Parameter(title: "Hemithorax Diameter")
    var Hemithorax_Diameter: Double

    @Parameter(title: "Hemithorax Diameter unit")
    var Hemithorax_Diameter_unit: CalcPneumoThoraxHemithorax_Diameter_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Lung_Diameter": String(Lung_Diameter),
            "Lung_Diameter_unit": Lung_Diameter_unit.rawValue,
            "Hemithorax_Diameter": String(Hemithorax_Diameter),
            "Hemithorax_Diameter_unit": Hemithorax_Diameter_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PneumoThorax", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PneumoThorax"))
            await IntentDonations.donateCalculator(specID: "PneumoThorax")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PneumoThorax"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcPosPredValuePrevalence_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prevalence unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPosPredValuePrevalence_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcPosPredValueSensitivity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensitivity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPosPredValueSensitivity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcPosPredValueSpecificity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Specificity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcPosPredValueSpecificity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Positive Predictive Value of a Test — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPosPredValueIntent: AppIntent {
    static let title: LocalizedStringResource = "Positive Predictive Value of a Test"
    static let description = IntentDescription(
        "Computes Positive Predictive Value of a Test from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: PosPredValue
    @Parameter(title: "Prevalence")
    var Prevalence: Double

    @Parameter(title: "Prevalence unit")
    var Prevalence_unit: CalcPosPredValuePrevalence_unitOptions

    @Parameter(title: "Sensitivity")
    var Sensitivity: Double

    @Parameter(title: "Sensitivity unit")
    var Sensitivity_unit: CalcPosPredValueSensitivity_unitOptions

    @Parameter(title: "Specificity")
    var Specificity: Double

    @Parameter(title: "Specificity unit")
    var Specificity_unit: CalcPosPredValueSpecificity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prevalence": String(Prevalence),
            "Prevalence_unit": Prevalence_unit.rawValue,
            "Sensitivity": String(Sensitivity),
            "Sensitivity_unit": Sensitivity_unit.rawValue,
            "Specificity": String(Specificity),
            "Specificity_unit": Specificity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "PosPredValue", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "PosPredValue"))
            await IntentDonations.donateCalculator(specID: "PosPredValue")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "PosPredValue"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcProstatismSymptomScoreCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Felt Like Your Bladder Is Not Completely Empty After Urination In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Had To Go To The Toilet Within 2 Hours Of Doing So In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Had Disrupted Urination In The Past Month?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Found It Hard To Control Urine In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Had A Case Of Weak Urination In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Had To Strain To Initiate Urination In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcProstatismSymptomScoreCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "How Many Times Do You On The Average Get Up To Urinate At Night After Going To Bed In The Past Month ?"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcProstatismSymptomScoreCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

/// Prostatism Symptom Score — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcProstatismSymptomScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Prostatism Symptom Score"
    static let description = IntentDescription(
        "Computes Prostatism Symptom Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ProstatismSymptomScore
    @Parameter(title: "Have You Felt Like Your Bladder Is Not Completely Empty After Urination In The Past Month ?")
    var cc1: CalcProstatismSymptomScoreCc1Options

    @Parameter(title: "Have You Had To Go To The Toilet Within 2 Hours Of Doing So In The Past Month ?")
    var cc2: CalcProstatismSymptomScoreCc2Options

    @Parameter(title: "Have You Had Disrupted Urination In The Past Month?")
    var cc3: CalcProstatismSymptomScoreCc3Options

    @Parameter(title: "Have You Found It Hard To Control Urine In The Past Month ?")
    var cc4: CalcProstatismSymptomScoreCc4Options

    @Parameter(title: "Have You Had A Case Of Weak Urination In The Past Month ?")
    var cc5: CalcProstatismSymptomScoreCc5Options

    @Parameter(title: "Have You Had To Strain To Initiate Urination In The Past Month ?")
    var cc6: CalcProstatismSymptomScoreCc6Options

    @Parameter(title: "How Many Times Do You On The Average Get Up To Urinate At Night After Going To Bed In The Past Month ?")
    var cc7: CalcProstatismSymptomScoreCc7Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ProstatismSymptomScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ProstatismSymptomScore"))
            await IntentDonations.donateCalculator(specID: "ProstatismSymptomScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ProstatismSymptomScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Rheumatoid Arthritis Clinical Disease Activity Index CDAI — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcRheumatoidArthritisCDAIIntent: AppIntent {
    static let title: LocalizedStringResource = "Rheumatoid Arthritis Clinical Disease Activity Index CDAI"
    static let description = IntentDescription(
        "Computes Rheumatoid Arthritis Clinical Disease Activity Index CDAI from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: RheumatoidArthritisCDAI
    @Parameter(title: "PGA (#)")
    var PGA: Double

    @Parameter(title: "EGA (#)")
    var EGA: Double

    @Parameter(title: "Tjc Box — Joint 1?")
    var TJC_box_opt0: Bool

    @Parameter(title: "Tjc Box — Joint 2?")
    var TJC_box_opt1: Bool

    @Parameter(title: "Tjc Box — Joint 3?")
    var TJC_box_opt2: Bool

    @Parameter(title: "Tjc Box — Joint 4?")
    var TJC_box_opt3: Bool

    @Parameter(title: "Tjc Box — Joint 5?")
    var TJC_box_opt4: Bool

    @Parameter(title: "Tjc Box — Joint 6?")
    var TJC_box_opt5: Bool

    @Parameter(title: "Tjc Box — Joint 7?")
    var TJC_box_opt6: Bool

    @Parameter(title: "Tjc Box — Joint 8?")
    var TJC_box_opt7: Bool

    @Parameter(title: "Tjc Box — Joint 9?")
    var TJC_box_opt8: Bool

    @Parameter(title: "Tjc Box — Joint 10?")
    var TJC_box_opt9: Bool

    @Parameter(title: "Tjc Box — Joint 11?")
    var TJC_box_opt10: Bool

    @Parameter(title: "Tjc Box — Joint 12?")
    var TJC_box_opt11: Bool

    @Parameter(title: "Tjc Box — Joint 13?")
    var TJC_box_opt12: Bool

    @Parameter(title: "Tjc Box — Joint 14?")
    var TJC_box_opt13: Bool

    @Parameter(title: "Tjc Box — Joint 15?")
    var TJC_box_opt14: Bool

    @Parameter(title: "Tjc Box — Joint 16?")
    var TJC_box_opt15: Bool

    @Parameter(title: "Tjc Box — Joint 17?")
    var TJC_box_opt16: Bool

    @Parameter(title: "Tjc Box — Joint 18?")
    var TJC_box_opt17: Bool

    @Parameter(title: "Tjc Box — Joint 19?")
    var TJC_box_opt18: Bool

    @Parameter(title: "Tjc Box — Joint 20?")
    var TJC_box_opt19: Bool

    @Parameter(title: "Tjc Box — Joint 21?")
    var TJC_box_opt20: Bool

    @Parameter(title: "Tjc Box — Joint 22?")
    var TJC_box_opt21: Bool

    @Parameter(title: "Tjc Box — Joint 23?")
    var TJC_box_opt22: Bool

    @Parameter(title: "Tjc Box — Joint 24?")
    var TJC_box_opt23: Bool

    @Parameter(title: "Tjc Box — Joint 25?")
    var TJC_box_opt24: Bool

    @Parameter(title: "Tjc Box — Joint 26?")
    var TJC_box_opt25: Bool

    @Parameter(title: "Tjc Box — Joint 27?")
    var TJC_box_opt26: Bool

    @Parameter(title: "Tjc Box — Joint 28?")
    var TJC_box_opt27: Bool

    @Parameter(title: "Sjc Box — Joint 1?")
    var SJC_box_opt0: Bool

    @Parameter(title: "Sjc Box — Joint 2?")
    var SJC_box_opt1: Bool

    @Parameter(title: "Sjc Box — Joint 3?")
    var SJC_box_opt2: Bool

    @Parameter(title: "Sjc Box — Joint 4?")
    var SJC_box_opt3: Bool

    @Parameter(title: "Sjc Box — Joint 5?")
    var SJC_box_opt4: Bool

    @Parameter(title: "Sjc Box — Joint 6?")
    var SJC_box_opt5: Bool

    @Parameter(title: "Sjc Box — Joint 7?")
    var SJC_box_opt6: Bool

    @Parameter(title: "Sjc Box — Joint 8?")
    var SJC_box_opt7: Bool

    @Parameter(title: "Sjc Box — Joint 9?")
    var SJC_box_opt8: Bool

    @Parameter(title: "Sjc Box — Joint 10?")
    var SJC_box_opt9: Bool

    @Parameter(title: "Sjc Box — Joint 11?")
    var SJC_box_opt10: Bool

    @Parameter(title: "Sjc Box — Joint 12?")
    var SJC_box_opt11: Bool

    @Parameter(title: "Sjc Box — Joint 13?")
    var SJC_box_opt12: Bool

    @Parameter(title: "Sjc Box — Joint 14?")
    var SJC_box_opt13: Bool

    @Parameter(title: "Sjc Box — Joint 15?")
    var SJC_box_opt14: Bool

    @Parameter(title: "Sjc Box — Joint 16?")
    var SJC_box_opt15: Bool

    @Parameter(title: "Sjc Box — Joint 17?")
    var SJC_box_opt16: Bool

    @Parameter(title: "Sjc Box — Joint 18?")
    var SJC_box_opt17: Bool

    @Parameter(title: "Sjc Box — Joint 19?")
    var SJC_box_opt18: Bool

    @Parameter(title: "Sjc Box — Joint 20?")
    var SJC_box_opt19: Bool

    @Parameter(title: "Sjc Box — Joint 21?")
    var SJC_box_opt20: Bool

    @Parameter(title: "Sjc Box — Joint 22?")
    var SJC_box_opt21: Bool

    @Parameter(title: "Sjc Box — Joint 23?")
    var SJC_box_opt22: Bool

    @Parameter(title: "Sjc Box — Joint 24?")
    var SJC_box_opt23: Bool

    @Parameter(title: "Sjc Box — Joint 25?")
    var SJC_box_opt24: Bool

    @Parameter(title: "Sjc Box — Joint 26?")
    var SJC_box_opt25: Bool

    @Parameter(title: "Sjc Box — Joint 27?")
    var SJC_box_opt26: Bool

    @Parameter(title: "Sjc Box — Joint 28?")
    var SJC_box_opt27: Bool

    func perform() async throws -> some IntentResult {
        let TJC_box_selected = [TJC_box_opt0 ? "Joint 1" : nil, TJC_box_opt1 ? "Joint 2" : nil, TJC_box_opt2 ? "Joint 3" : nil, TJC_box_opt3 ? "Joint 4" : nil, TJC_box_opt4 ? "Joint 5" : nil, TJC_box_opt5 ? "Joint 6" : nil, TJC_box_opt6 ? "Joint 7" : nil, TJC_box_opt7 ? "Joint 8" : nil, TJC_box_opt8 ? "Joint 9" : nil, TJC_box_opt9 ? "Joint 10" : nil, TJC_box_opt10 ? "Joint 11" : nil, TJC_box_opt11 ? "Joint 12" : nil, TJC_box_opt12 ? "Joint 13" : nil, TJC_box_opt13 ? "Joint 14" : nil, TJC_box_opt14 ? "Joint 15" : nil, TJC_box_opt15 ? "Joint 16" : nil, TJC_box_opt16 ? "Joint 17" : nil, TJC_box_opt17 ? "Joint 18" : nil, TJC_box_opt18 ? "Joint 19" : nil, TJC_box_opt19 ? "Joint 20" : nil, TJC_box_opt20 ? "Joint 21" : nil, TJC_box_opt21 ? "Joint 22" : nil, TJC_box_opt22 ? "Joint 23" : nil, TJC_box_opt23 ? "Joint 24" : nil, TJC_box_opt24 ? "Joint 25" : nil, TJC_box_opt25 ? "Joint 26" : nil, TJC_box_opt26 ? "Joint 27" : nil, TJC_box_opt27 ? "Joint 28" : nil].compactMap { $0 }
        let SJC_box_selected = [SJC_box_opt0 ? "Joint 1" : nil, SJC_box_opt1 ? "Joint 2" : nil, SJC_box_opt2 ? "Joint 3" : nil, SJC_box_opt3 ? "Joint 4" : nil, SJC_box_opt4 ? "Joint 5" : nil, SJC_box_opt5 ? "Joint 6" : nil, SJC_box_opt6 ? "Joint 7" : nil, SJC_box_opt7 ? "Joint 8" : nil, SJC_box_opt8 ? "Joint 9" : nil, SJC_box_opt9 ? "Joint 10" : nil, SJC_box_opt10 ? "Joint 11" : nil, SJC_box_opt11 ? "Joint 12" : nil, SJC_box_opt12 ? "Joint 13" : nil, SJC_box_opt13 ? "Joint 14" : nil, SJC_box_opt14 ? "Joint 15" : nil, SJC_box_opt15 ? "Joint 16" : nil, SJC_box_opt16 ? "Joint 17" : nil, SJC_box_opt17 ? "Joint 18" : nil, SJC_box_opt18 ? "Joint 19" : nil, SJC_box_opt19 ? "Joint 20" : nil, SJC_box_opt20 ? "Joint 21" : nil, SJC_box_opt21 ? "Joint 22" : nil, SJC_box_opt22 ? "Joint 23" : nil, SJC_box_opt23 ? "Joint 24" : nil, SJC_box_opt24 ? "Joint 25" : nil, SJC_box_opt25 ? "Joint 26" : nil, SJC_box_opt26 ? "Joint 27" : nil, SJC_box_opt27 ? "Joint 28" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "PGA": String(PGA),
            "EGA": String(EGA),
            "TJC_box": TJC_box_selected.joined(separator: ","),
            "SJC_box": SJC_box_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "RheumatoidArthritisCDAI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "RheumatoidArthritisCDAI"))
            await IntentDonations.donateCalculator(specID: "RheumatoidArthritisCDAI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "RheumatoidArthritisCDAI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Rheumatoid Arthritis Disease Activity Score DAS-28 — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcRheumatoidArthritisDAS28Intent: AppIntent {
    static let title: LocalizedStringResource = "Rheumatoid Arthritis Disease Activity Score DAS-28"
    static let description = IntentDescription(
        "Computes Rheumatoid Arthritis Disease Activity Score DAS-28 from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: RheumatoidArthritisDAS28
    @Parameter(title: "ESR (mm/hr)")
    var ESR: Double

    @Parameter(title: "GH (#)")
    var GH: Double

    @Parameter(title: "Tjc Box — Joint 1?")
    var TJC_box_opt0: Bool

    @Parameter(title: "Tjc Box — Joint 2?")
    var TJC_box_opt1: Bool

    @Parameter(title: "Tjc Box — Joint 3?")
    var TJC_box_opt2: Bool

    @Parameter(title: "Tjc Box — Joint 4?")
    var TJC_box_opt3: Bool

    @Parameter(title: "Tjc Box — Joint 5?")
    var TJC_box_opt4: Bool

    @Parameter(title: "Tjc Box — Joint 6?")
    var TJC_box_opt5: Bool

    @Parameter(title: "Tjc Box — Joint 7?")
    var TJC_box_opt6: Bool

    @Parameter(title: "Tjc Box — Joint 8?")
    var TJC_box_opt7: Bool

    @Parameter(title: "Tjc Box — Joint 9?")
    var TJC_box_opt8: Bool

    @Parameter(title: "Tjc Box — Joint 10?")
    var TJC_box_opt9: Bool

    @Parameter(title: "Tjc Box — Joint 11?")
    var TJC_box_opt10: Bool

    @Parameter(title: "Tjc Box — Joint 12?")
    var TJC_box_opt11: Bool

    @Parameter(title: "Tjc Box — Joint 13?")
    var TJC_box_opt12: Bool

    @Parameter(title: "Tjc Box — Joint 14?")
    var TJC_box_opt13: Bool

    @Parameter(title: "Tjc Box — Joint 15?")
    var TJC_box_opt14: Bool

    @Parameter(title: "Tjc Box — Joint 16?")
    var TJC_box_opt15: Bool

    @Parameter(title: "Tjc Box — Joint 17?")
    var TJC_box_opt16: Bool

    @Parameter(title: "Tjc Box — Joint 18?")
    var TJC_box_opt17: Bool

    @Parameter(title: "Tjc Box — Joint 19?")
    var TJC_box_opt18: Bool

    @Parameter(title: "Tjc Box — Joint 20?")
    var TJC_box_opt19: Bool

    @Parameter(title: "Tjc Box — Joint 21?")
    var TJC_box_opt20: Bool

    @Parameter(title: "Tjc Box — Joint 22?")
    var TJC_box_opt21: Bool

    @Parameter(title: "Tjc Box — Joint 23?")
    var TJC_box_opt22: Bool

    @Parameter(title: "Tjc Box — Joint 24?")
    var TJC_box_opt23: Bool

    @Parameter(title: "Tjc Box — Joint 25?")
    var TJC_box_opt24: Bool

    @Parameter(title: "Tjc Box — Joint 26?")
    var TJC_box_opt25: Bool

    @Parameter(title: "Tjc Box — Joint 27?")
    var TJC_box_opt26: Bool

    @Parameter(title: "Tjc Box — Joint 28?")
    var TJC_box_opt27: Bool

    @Parameter(title: "Sjc Box — Joint 1?")
    var SJC_box_opt0: Bool

    @Parameter(title: "Sjc Box — Joint 2?")
    var SJC_box_opt1: Bool

    @Parameter(title: "Sjc Box — Joint 3?")
    var SJC_box_opt2: Bool

    @Parameter(title: "Sjc Box — Joint 4?")
    var SJC_box_opt3: Bool

    @Parameter(title: "Sjc Box — Joint 5?")
    var SJC_box_opt4: Bool

    @Parameter(title: "Sjc Box — Joint 6?")
    var SJC_box_opt5: Bool

    @Parameter(title: "Sjc Box — Joint 7?")
    var SJC_box_opt6: Bool

    @Parameter(title: "Sjc Box — Joint 8?")
    var SJC_box_opt7: Bool

    @Parameter(title: "Sjc Box — Joint 9?")
    var SJC_box_opt8: Bool

    @Parameter(title: "Sjc Box — Joint 10?")
    var SJC_box_opt9: Bool

    @Parameter(title: "Sjc Box — Joint 11?")
    var SJC_box_opt10: Bool

    @Parameter(title: "Sjc Box — Joint 12?")
    var SJC_box_opt11: Bool

    @Parameter(title: "Sjc Box — Joint 13?")
    var SJC_box_opt12: Bool

    @Parameter(title: "Sjc Box — Joint 14?")
    var SJC_box_opt13: Bool

    @Parameter(title: "Sjc Box — Joint 15?")
    var SJC_box_opt14: Bool

    @Parameter(title: "Sjc Box — Joint 16?")
    var SJC_box_opt15: Bool

    @Parameter(title: "Sjc Box — Joint 17?")
    var SJC_box_opt16: Bool

    @Parameter(title: "Sjc Box — Joint 18?")
    var SJC_box_opt17: Bool

    @Parameter(title: "Sjc Box — Joint 19?")
    var SJC_box_opt18: Bool

    @Parameter(title: "Sjc Box — Joint 20?")
    var SJC_box_opt19: Bool

    @Parameter(title: "Sjc Box — Joint 21?")
    var SJC_box_opt20: Bool

    @Parameter(title: "Sjc Box — Joint 22?")
    var SJC_box_opt21: Bool

    @Parameter(title: "Sjc Box — Joint 23?")
    var SJC_box_opt22: Bool

    @Parameter(title: "Sjc Box — Joint 24?")
    var SJC_box_opt23: Bool

    @Parameter(title: "Sjc Box — Joint 25?")
    var SJC_box_opt24: Bool

    @Parameter(title: "Sjc Box — Joint 26?")
    var SJC_box_opt25: Bool

    @Parameter(title: "Sjc Box — Joint 27?")
    var SJC_box_opt26: Bool

    @Parameter(title: "Sjc Box — Joint 28?")
    var SJC_box_opt27: Bool

    func perform() async throws -> some IntentResult {
        let TJC_box_selected = [TJC_box_opt0 ? "Joint 1" : nil, TJC_box_opt1 ? "Joint 2" : nil, TJC_box_opt2 ? "Joint 3" : nil, TJC_box_opt3 ? "Joint 4" : nil, TJC_box_opt4 ? "Joint 5" : nil, TJC_box_opt5 ? "Joint 6" : nil, TJC_box_opt6 ? "Joint 7" : nil, TJC_box_opt7 ? "Joint 8" : nil, TJC_box_opt8 ? "Joint 9" : nil, TJC_box_opt9 ? "Joint 10" : nil, TJC_box_opt10 ? "Joint 11" : nil, TJC_box_opt11 ? "Joint 12" : nil, TJC_box_opt12 ? "Joint 13" : nil, TJC_box_opt13 ? "Joint 14" : nil, TJC_box_opt14 ? "Joint 15" : nil, TJC_box_opt15 ? "Joint 16" : nil, TJC_box_opt16 ? "Joint 17" : nil, TJC_box_opt17 ? "Joint 18" : nil, TJC_box_opt18 ? "Joint 19" : nil, TJC_box_opt19 ? "Joint 20" : nil, TJC_box_opt20 ? "Joint 21" : nil, TJC_box_opt21 ? "Joint 22" : nil, TJC_box_opt22 ? "Joint 23" : nil, TJC_box_opt23 ? "Joint 24" : nil, TJC_box_opt24 ? "Joint 25" : nil, TJC_box_opt25 ? "Joint 26" : nil, TJC_box_opt26 ? "Joint 27" : nil, TJC_box_opt27 ? "Joint 28" : nil].compactMap { $0 }
        let SJC_box_selected = [SJC_box_opt0 ? "Joint 1" : nil, SJC_box_opt1 ? "Joint 2" : nil, SJC_box_opt2 ? "Joint 3" : nil, SJC_box_opt3 ? "Joint 4" : nil, SJC_box_opt4 ? "Joint 5" : nil, SJC_box_opt5 ? "Joint 6" : nil, SJC_box_opt6 ? "Joint 7" : nil, SJC_box_opt7 ? "Joint 8" : nil, SJC_box_opt8 ? "Joint 9" : nil, SJC_box_opt9 ? "Joint 10" : nil, SJC_box_opt10 ? "Joint 11" : nil, SJC_box_opt11 ? "Joint 12" : nil, SJC_box_opt12 ? "Joint 13" : nil, SJC_box_opt13 ? "Joint 14" : nil, SJC_box_opt14 ? "Joint 15" : nil, SJC_box_opt15 ? "Joint 16" : nil, SJC_box_opt16 ? "Joint 17" : nil, SJC_box_opt17 ? "Joint 18" : nil, SJC_box_opt18 ? "Joint 19" : nil, SJC_box_opt19 ? "Joint 20" : nil, SJC_box_opt20 ? "Joint 21" : nil, SJC_box_opt21 ? "Joint 22" : nil, SJC_box_opt22 ? "Joint 23" : nil, SJC_box_opt23 ? "Joint 24" : nil, SJC_box_opt24 ? "Joint 25" : nil, SJC_box_opt25 ? "Joint 26" : nil, SJC_box_opt26 ? "Joint 27" : nil, SJC_box_opt27 ? "Joint 28" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "ESR": String(ESR),
            "GH": String(GH),
            "TJC_box": TJC_box_selected.joined(separator: ","),
            "SJC_box": SJC_box_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "RheumatoidArthritisDAS28", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "RheumatoidArthritisDAS28"))
            await IntentDonations.donateCalculator(specID: "RheumatoidArthritisDAS28")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "RheumatoidArthritisDAS28"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcRomhiltEstesCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "St-T Segment Changes ('Lv Strain' = St-T Vector Shifted Opposite To Qrs Vector)"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcRomhiltEstesCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// Romhilt-Estes Criteria for Left Ventricular Hypertrophy — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcRomhiltEstesIntent: AppIntent {
    static let title: LocalizedStringResource = "Romhilt-Estes Criteria for Left Ventricular Hypertrophy"
    static let description = IntentDescription(
        "Computes Romhilt-Estes Criteria for Left Ventricular Hypertrophy from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: RomhiltEstes
    @Parameter(title: "St-T Segment Changes ('Lv Strain' = St-T Vector Shifted Opposite To Qrs Vector)")
    var cc6: CalcRomhiltEstesCc6Options

    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc6": cc6.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "RomhiltEstes", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "RomhiltEstes"))
            await IntentDonations.donateCalculator(specID: "RomhiltEstes")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "RomhiltEstes"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSOFAPaO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "PaO 2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcSOFAPaO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcSOFAFIO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "FIO 2 unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSOFAFIO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%O2"),
        .option1: DisplayRepresentation(title: "fractionO2"),
        .option2: DisplayRepresentation(title: "litresO2")
    ]
}

enum CalcSOFAVentilatory_SupportOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ventilatory Support"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSOFAVentilatory_SupportOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcSOFAPlatelets_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Platelets unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13
    case option14
    case option15
    case option16
    case option17
    case option18
    case option19
    case option20
    case option21
    case option22

    static let caseDisplayRepresentations: [CalcSOFAPlatelets_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "#/mcL"),
        .option1: DisplayRepresentation(title: "#/microL"),
        .option2: DisplayRepresentation(title: "/mcL"),
        .option3: DisplayRepresentation(title: "/microL"),
        .option4: DisplayRepresentation(title: "10E+9/L"),
        .option5: DisplayRepresentation(title: "Mill/mcl"),
        .option6: DisplayRepresentation(title: "Thous/mcL"),
        .option7: DisplayRepresentation(title: "X10E+09/L"),
        .option8: DisplayRepresentation(title: "cells/mcL"),
        .option9: DisplayRepresentation(title: "cells/microL"),
        .option10: DisplayRepresentation(title: "x10(3)/mcL"),
        .option11: DisplayRepresentation(title: "x10(3)/microL"),
        .option12: DisplayRepresentation(title: "x10(6)/L"),
        .option13: DisplayRepresentation(title: "x10(6)/mcL"),
        .option14: DisplayRepresentation(title: "x10(6)/microL"),
        .option15: DisplayRepresentation(title: "x10(9)/L"),
        .option16: DisplayRepresentation(title: "x1000/mm3"),
        .option17: DisplayRepresentation(title: "x10^3/mcL"),
        .option18: DisplayRepresentation(title: "x10^3/microL"),
        .option19: DisplayRepresentation(title: "x10^6/L"),
        .option20: DisplayRepresentation(title: "x10^6/mcL"),
        .option21: DisplayRepresentation(title: "x10^6/microL"),
        .option22: DisplayRepresentation(title: "x10^9/L")
    ]
}

enum CalcSOFATotal_Bilirubin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total Bilirubin unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSOFATotal_Bilirubin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcSOFABlood_PressureOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Blood Pressure"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcSOFABlood_PressureOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Hypotension absent"),
        .option1: DisplayRepresentation(title: "Mean arterial pressure <70 mmHg"),
        .option2: DisplayRepresentation(title: "On Dopamine ≤5 mcg/kg/min or any Dobutamine"),
        .option3: DisplayRepresentation(title: "On Dopamine >5 mcg/kg/min; Epinephrine <=0"),
        .option4: DisplayRepresentation(title: "On Dopamine >15 mcg/kg/min or Epinephrine >0")
    ]
}

enum CalcSOFACreatinine_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creatinine unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcSOFACreatinine_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

/// Sequential Organ Failure Assessment: SOFA Score — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSOFAIntent: AppIntent {
    static let title: LocalizedStringResource = "Sequential Organ Failure Assessment: SOFA Score"
    static let description = IntentDescription(
        "Computes Sequential Organ Failure Assessment: SOFA Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SOFA
    @Parameter(title: "PaO 2")
    var PaO2: Double

    @Parameter(title: "PaO 2 unit")
    var PaO2_unit: CalcSOFAPaO2_unitOptions

    @Parameter(title: "FIO 2")
    var FIO2: Double

    @Parameter(title: "FIO 2 unit")
    var FIO2_unit: CalcSOFAFIO2_unitOptions

    @Parameter(title: "Ventilatory Support")
    var Ventilatory_Support: CalcSOFAVentilatory_SupportOptions

    @Parameter(title: "Platelets")
    var Platelets: Double

    @Parameter(title: "Platelets unit")
    var Platelets_unit: CalcSOFAPlatelets_unitOptions

    @Parameter(title: "Total Bilirubin")
    var Total_Bilirubin: Double

    @Parameter(title: "Total Bilirubin unit")
    var Total_Bilirubin_unit: CalcSOFATotal_Bilirubin_unitOptions

    @Parameter(title: "Blood Pressure")
    var Blood_Pressure: CalcSOFABlood_PressureOptions

    @Parameter(title: "Glasgow Coma Score (points)")
    var Glasgow_Coma_Score: Double

    @Parameter(title: "Creatinine")
    var Creatinine: Double

    @Parameter(title: "Creatinine unit")
    var Creatinine_unit: CalcSOFACreatinine_unitOptions

    @Parameter(title: "Urine Output")
    var Urine_Output: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "PaO2": String(PaO2),
            "PaO2_unit": PaO2_unit.rawValue,
            "FIO2": String(FIO2),
            "FIO2_unit": FIO2_unit.rawValue,
            "Ventilatory_Support": Ventilatory_Support.rawValue,
            "Platelets": String(Platelets),
            "Platelets_unit": Platelets_unit.rawValue,
            "Total_Bilirubin": String(Total_Bilirubin),
            "Total_Bilirubin_unit": Total_Bilirubin_unit.rawValue,
            "Blood_Pressure": Blood_Pressure.rawValue,
            "Glasgow_Coma_Score": String(Glasgow_Coma_Score),
            "Creatinine": String(Creatinine),
            "Creatinine_unit": Creatinine_unit.rawValue,
            "Urine_Output": String(Urine_Output),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SOFA", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SOFA"))
            await IntentDonations.donateCalculator(specID: "SOFA")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SOFA"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Sensitivity of a Test — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSensitivityIntent: AppIntent {
    static let title: LocalizedStringResource = "Sensitivity of a Test"
    static let description = IntentDescription(
        "Computes Sensitivity of a Test from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Sensitivity
    @Parameter(title: "True positives (#)")
    var True_positives: Double

    @Parameter(title: "False negatives (#)")
    var False_negatives: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "True_positives": String(True_positives),
            "False_negatives": String(False_negatives),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Sensitivity", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Sensitivity"))
            await IntentDonations.donateCalculator(specID: "Sensitivity")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Sensitivity"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSodiumLipidsTriglycerides_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Triglycerides unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcSodiumLipidsTriglycerides_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

/// Sodium Change in Hypertriglyceridemia — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSodiumLipidsIntent: AppIntent {
    static let title: LocalizedStringResource = "Sodium Change in Hypertriglyceridemia"
    static let description = IntentDescription(
        "Computes Sodium Change in Hypertriglyceridemia from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SodiumLipids
    @Parameter(title: "Triglycerides")
    var Triglycerides: Double

    @Parameter(title: "Triglycerides unit")
    var Triglycerides_unit: CalcSodiumLipidsTriglycerides_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Triglycerides": String(Triglycerides),
            "Triglycerides_unit": Triglycerides_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SodiumLipids", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumLipids"))
            await IntentDonations.donateCalculator(specID: "SodiumLipids")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumLipids"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcSodiumProteinSerum_Protein_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Protein unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcSodiumProteinSerum_Protein_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

/// Sodium Change in Hyperproteinemia — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSodiumProteinIntent: AppIntent {
    static let title: LocalizedStringResource = "Sodium Change in Hyperproteinemia"
    static let description = IntentDescription(
        "Computes Sodium Change in Hyperproteinemia from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: SodiumProtein
    @Parameter(title: "Serum Protein")
    var Serum_Protein: Double

    @Parameter(title: "Serum Protein unit")
    var Serum_Protein_unit: CalcSodiumProteinSerum_Protein_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Serum_Protein": String(Serum_Protein),
            "Serum_Protein_unit": Serum_Protein_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "SodiumProtein", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumProtein"))
            await IntentDonations.donateCalculator(specID: "SodiumProtein")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "SodiumProtein"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Specificity of a Test — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcSpecificityIntent: AppIntent {
    static let title: LocalizedStringResource = "Specificity of a Test"
    static let description = IntentDescription(
        "Computes Specificity of a Test from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Specificity
    @Parameter(title: "True Negatives (#)")
    var True_Negatives: Double

    @Parameter(title: "False Positives (#)")
    var False_Positives: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "True_Negatives": String(True_Negatives),
            "False_Positives": String(False_Positives),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Specificity", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Specificity"))
            await IntentDonations.donateCalculator(specID: "Specificity")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Specificity"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcTIMI_STEMICc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcTIMI_STEMICc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Thrombolysis in Myocardial Infarction (TIMI) Score for ST Elevation Acute Myocardial Infarction — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTIMI_STEMIIntent: AppIntent {
    static let title: LocalizedStringResource = "Thrombolysis in Myocardial Infarction (TIMI) Score for ST Elevation Acute Myocardial Infarction"
    static let description = IntentDescription(
        "Computes Thrombolysis in Myocardial Infarction (TIMI) Score for ST Elevation Acute Myocardial Infarction from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: TIMI_STEMI
    @Parameter(title: "Age")
    var cc8: CalcTIMI_STEMICc8Options

    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc8": cc8.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "TIMI_STEMI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "TIMI_STEMI"))
            await IntentDonations.donateCalculator(specID: "TIMI_STEMI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "TIMI_STEMI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Thrombolysis in Myocardial Infarction (TIMI) Score for Unstable Angina Non ST Elevation Myocardial Infarction — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTIMI_UA_NSTEMIIntent: AppIntent {
    static let title: LocalizedStringResource = "Thrombolysis in Myocardial Infarction (TIMI) Score for Unstable Angina Non ST Elevation Myocardial Infarction"
    static let description = IntentDescription(
        "Computes Thrombolysis in Myocardial Infarction (TIMI) Score for Unstable Angina Non ST Elevation Myocardial Infarction from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: TIMI_UA_NSTEMI
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "TIMI_UA_NSTEMI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "TIMI_UA_NSTEMI"))
            await IntentDonations.donateCalculator(specID: "TIMI_UA_NSTEMI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "TIMI_UA_NSTEMI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcTipsRiskCreat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcTipsRiskCreat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcTipsRiskBili_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bili unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcTipsRiskBili_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcTipsRiskINR_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "INR unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcTipsRiskINR_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcTipsRiskCauseOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Cause"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcTipsRiskCauseOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Alcoholic or Cholestatic"),
        .option1: DisplayRepresentation(title: "Viral or other liver disese")
    ]
}

enum CalcTipsRiskDaysOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Days"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcTipsRiskDaysOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "1"),
        .option1: DisplayRepresentation(title: "7"),
        .option2: DisplayRepresentation(title: "30"),
        .option3: DisplayRepresentation(title: "90"),
        .option4: DisplayRepresentation(title: "183"),
        .option5: DisplayRepresentation(title: "365"),
        .option6: DisplayRepresentation(title: "730")
    ]
}

/// TIPS Risk predictor / Survival predictor (Transjugular Intrahepatic Portosystemic Shunt) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcTipsRiskIntent: AppIntent {
    static let title: LocalizedStringResource = "TIPS Risk predictor / Survival predictor (Transjugular Intrahepatic Portosystemic Shunt)"
    static let description = IntentDescription(
        "Computes TIPS Risk predictor / Survival predictor (Transjugular Intrahepatic Portosystemic Shunt) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: TipsRisk
    @Parameter(title: "Creat")
    var Creat: Double

    @Parameter(title: "Creat unit")
    var Creat_unit: CalcTipsRiskCreat_unitOptions

    @Parameter(title: "Bili")
    var Bili: Double

    @Parameter(title: "Bili unit")
    var Bili_unit: CalcTipsRiskBili_unitOptions

    @Parameter(title: "INR")
    var INR: Double

    @Parameter(title: "INR unit")
    var INR_unit: CalcTipsRiskINR_unitOptions

    @Parameter(title: "Cause")
    var Cause: CalcTipsRiskCauseOptions

    @Parameter(title: "Days")
    var Days: CalcTipsRiskDaysOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Creat": String(Creat),
            "Creat_unit": Creat_unit.rawValue,
            "Bili": String(Bili),
            "Bili_unit": Bili_unit.rawValue,
            "INR": String(INR),
            "INR_unit": INR_unit.rawValue,
            "Cause": Cause.rawValue,
            "Days": Days.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "TipsRisk", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "TipsRisk"))
            await IntentDonations.donateCalculator(specID: "TipsRisk")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "TipsRisk"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcUrinaryProteinExcretionSpot_Urine_Protein_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Spot Urine Protein unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcUrinaryProteinExcretionSpot_Urine_Protein_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcUrinaryProteinExcretionSpot_Urine_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Spot Urine Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcUrinaryProteinExcretionSpot_Urine_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

/// Urinary Protein Excretion Estimation — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcUrinaryProteinExcretionIntent: AppIntent {
    static let title: LocalizedStringResource = "Urinary Protein Excretion Estimation"
    static let description = IntentDescription(
        "Computes Urinary Protein Excretion Estimation from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: UrinaryProteinExcretion
    @Parameter(title: "Spot Urine Protein")
    var Spot_Urine_Protein: Double

    @Parameter(title: "Spot Urine Protein unit")
    var Spot_Urine_Protein_unit: CalcUrinaryProteinExcretionSpot_Urine_Protein_unitOptions

    @Parameter(title: "Spot Urine Creat")
    var Spot_Urine_Creat: Double

    @Parameter(title: "Spot Urine Creat unit")
    var Spot_Urine_Creat_unit: CalcUrinaryProteinExcretionSpot_Urine_Creat_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Spot_Urine_Protein": String(Spot_Urine_Protein),
            "Spot_Urine_Protein_unit": Spot_Urine_Protein_unit.rawValue,
            "Spot_Urine_Creat": String(Spot_Urine_Creat),
            "Spot_Urine_Creat_unit": Spot_Urine_Creat_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "UrinaryProteinExcretion", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "UrinaryProteinExcretion"))
            await IntentDonations.donateCalculator(specID: "UrinaryProteinExcretion")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "UrinaryProteinExcretion"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Urine anion gap — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcUrineAnionGapIntent: AppIntent {
    static let title: LocalizedStringResource = "Urine anion gap"
    static let description = IntentDescription(
        "Computes Urine anion gap from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: UrineAnionGap
    @Parameter(title: "Na (mEq/L)")
    var Na: Double

    @Parameter(title: "K (mEq/L)")
    var K: Double

    @Parameter(title: "Cl (mEq/L)")
    var Cl: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Na": String(Na),
            "K": String(K),
            "Cl": String(Cl),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "UrineAnionGap", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "UrineAnionGap"))
            await IntentDonations.donateCalculator(specID: "UrineAnionGap")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "UrineAnionGap"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcVolumeDistUreaAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcVolumeDistUreaAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcVolumeDistUreaHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcVolumeDistUreaHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcVolumeDistUreaWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcVolumeDistUreaWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

/// Volume of Distribution of Urea — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcVolumeDistUreaIntent: AppIntent {
    static let title: LocalizedStringResource = "Volume of Distribution of Urea"
    static let description = IntentDescription(
        "Computes Volume of Distribution of Urea from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: VolumeDistUrea
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcVolumeDistUreaAge_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcVolumeDistUreaHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcVolumeDistUreaWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "VolumeDistUrea", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "VolumeDistUrea"))
            await IntentDonations.donateCalculator(specID: "VolumeDistUrea")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "VolumeDistUrea"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAutoImmunehepatitisCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcAutoImmunehepatitisCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Alkaline Phosphatase / Aminotransferase Ratio"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">3"),
        .option1: DisplayRepresentation(title: "<3")
    ]
}

enum CalcAutoImmunehepatitisCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ratio Of Serum Globulin; Gamma Globulin Or Igg To Corresponding Normal"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">2"),
        .option1: DisplayRepresentation(title: "1"),
        .option2: DisplayRepresentation(title: "1"),
        .option3: DisplayRepresentation(title: "<1")
    ]
}

enum CalcAutoImmunehepatitisCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Autoantibodies (Titres By Immunofluorescence On Rodent Tissues)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8"),
        .option8: DisplayRepresentation(title: "Option 9")
    ]
}

enum CalcAutoImmunehepatitisCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Viral Markers"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAutoImmunehepatitisCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "History Of Recent Hepatotoxic Drug Exposure Or Parenteral Exposure To Blood Products"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcAutoImmunehepatitisCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Alcohol Consumption"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcAutoImmunehepatitisCc11Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Histology"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc11Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6")
    ]
}

enum CalcAutoImmunehepatitisCc12Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Response To Therapy"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcAutoImmunehepatitisCc12Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

/// Autoimmune Hepatitis Diagnostic Criteria — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAutoImmunehepatitisIntent: AppIntent {
    static let title: LocalizedStringResource = "Autoimmune Hepatitis Diagnostic Criteria"
    static let description = IntentDescription(
        "Computes Autoimmune Hepatitis Diagnostic Criteria from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: autoImmunehepatitis
    @Parameter(title: "Sex")
    var cc1: CalcAutoImmunehepatitisCc1Options

    @Parameter(title: "Alkaline Phosphatase / Aminotransferase Ratio")
    var cc2: CalcAutoImmunehepatitisCc2Options

    @Parameter(title: "Ratio Of Serum Globulin; Gamma Globulin Or Igg To Corresponding Normal")
    var cc3: CalcAutoImmunehepatitisCc3Options

    @Parameter(title: "Autoantibodies (Titres By Immunofluorescence On Rodent Tissues)")
    var cc4: CalcAutoImmunehepatitisCc4Options

    @Parameter(title: "Viral Markers")
    var cc6: CalcAutoImmunehepatitisCc6Options

    @Parameter(title: "History Of Recent Hepatotoxic Drug Exposure Or Parenteral Exposure To Blood Products")
    var cc7: CalcAutoImmunehepatitisCc7Options

    @Parameter(title: "Alcohol Consumption")
    var cc8: CalcAutoImmunehepatitisCc8Options

    @Parameter(title: "Histology")
    var cc11: CalcAutoImmunehepatitisCc11Options

    @Parameter(title: "Response To Therapy")
    var cc12: CalcAutoImmunehepatitisCc12Options

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc10?")
    var checklist_opt2: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc5" : nil, checklist_opt1 ? "cc9" : nil, checklist_opt2 ? "cc10" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc11": cc11.rawValue,
            "cc12": cc12.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "autoImmunehepatitis", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "autoImmunehepatitis"))
            await IntentDonations.donateCalculator(specID: "autoImmunehepatitis")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "autoImmunehepatitis"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Clock Drawing Task (Cognitive Impairment Screening) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcClockdrawingIntent: AppIntent {
    static let title: LocalizedStringResource = "Clock Drawing Task (Cognitive Impairment Screening)"
    static let description = IntentDescription(
        "Computes Clock Drawing Task (Cognitive Impairment Screening) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: clockdrawing
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "clockdrawing", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "clockdrawing"))
            await IntentDonations.donateCalculator(specID: "clockdrawing")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "clockdrawing"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcEpworthsleepscaleCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting And Reading"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Watching Television"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting Inactive In A Public Place"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting For An Hour As A Passenger In A Car"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Lying Down In The Afternoon To Rest"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting And Talking To Another Person"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting Quietly After A Lunch (No Alcohol At Lunch)"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcEpworthsleepscaleCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sitting In A Car; Stopped For A Few Minutes Due To Traffic"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcEpworthsleepscaleCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

/// Epworth Sleepiness Scale (ESS) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcEpworthsleepscaleIntent: AppIntent {
    static let title: LocalizedStringResource = "Epworth Sleepiness Scale (ESS)"
    static let description = IntentDescription(
        "Computes Epworth Sleepiness Scale (ESS) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: epworthsleepscale
    @Parameter(title: "Sitting And Reading")
    var cc1: CalcEpworthsleepscaleCc1Options

    @Parameter(title: "Watching Television")
    var cc2: CalcEpworthsleepscaleCc2Options

    @Parameter(title: "Sitting Inactive In A Public Place")
    var cc3: CalcEpworthsleepscaleCc3Options

    @Parameter(title: "Sitting For An Hour As A Passenger In A Car")
    var cc4: CalcEpworthsleepscaleCc4Options

    @Parameter(title: "Lying Down In The Afternoon To Rest")
    var cc5: CalcEpworthsleepscaleCc5Options

    @Parameter(title: "Sitting And Talking To Another Person")
    var cc6: CalcEpworthsleepscaleCc6Options

    @Parameter(title: "Sitting Quietly After A Lunch (No Alcohol At Lunch)")
    var cc7: CalcEpworthsleepscaleCc7Options

    @Parameter(title: "Sitting In A Car; Stopped For A Few Minutes Due To Traffic")
    var cc8: CalcEpworthsleepscaleCc8Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "epworthsleepscale", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "epworthsleepscale"))
            await IntentDonations.donateCalculator(specID: "epworthsleepscale")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "epworthsleepscale"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcOddsprobProbability_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Probability unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcOddsprobProbability_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Odds from Probability — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcOddsprobIntent: AppIntent {
    static let title: LocalizedStringResource = "Odds from Probability"
    static let description = IntentDescription(
        "Computes Odds from Probability from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: oddsprob
    @Parameter(title: "Probability")
    var Probability: Double

    @Parameter(title: "Probability unit")
    var Probability_unit: CalcOddsprobProbability_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Probability": String(Probability),
            "Probability_unit": Probability_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "oddsprob", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "oddsprob"))
            await IntentDonations.donateCalculator(specID: "oddsprob")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "oddsprob"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// PLASMIC Score for Estimating the Likelihood of Severe ADAMTS13 Deficiency in Adults with Suspected TTP — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcPlasmicIntent: AppIntent {
    static let title: LocalizedStringResource = "PLASMIC Score for Estimating the Likelihood of Severe ADAMTS13 Deficiency in Adults with Suspected TTP"
    static let description = IntentDescription(
        "Computes PLASMIC Score for Estimating the Likelihood of Severe ADAMTS13 Deficiency in Adults with Suspected TTP from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: plasmic
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — Reticulocyte count (percentage) >2.5%; or Haptoglobin undetectable; or Indirec?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "Reticulocyte count (percentage) >2.5%; or Haptoglobin undetectable; or Indirec" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "plasmic", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "plasmic"))
            await IntentDonations.donateCalculator(specID: "plasmic")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "plasmic"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcRevisedgenevascoreCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Signs"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcRevisedgenevascoreCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Revised Geneva Score for Estimation of the Clinical Probability of Pulmonary Embolism in Adults — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcRevisedgenevascoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Revised Geneva Score for Estimation of the Clinical Probability of Pulmonary Embolism in Adults"
    static let description = IntentDescription(
        "Computes Revised Geneva Score for Estimation of the Clinical Probability of Pulmonary Embolism in Adults from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: revisedgenevascore
    @Parameter(title: "Signs")
    var cc7: CalcRevisedgenevascoreCc7Options

    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — *?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt6: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "*" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc8" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc7": cc7.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "revisedgenevascore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "revisedgenevascore"))
            await IntentDonations.donateCalculator(specID: "revisedgenevascore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "revisedgenevascore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcWestleycroupscoreCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Level Of Consciousness"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcWestleycroupscoreCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcWestleycroupscoreCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Cyanosis"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWestleycroupscoreCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcWestleycroupscoreCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Stridor"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWestleycroupscoreCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcWestleycroupscoreCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Air Entry"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcWestleycroupscoreCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcWestleycroupscoreCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Retractions"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcWestleycroupscoreCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

/// Westley croup severity score (appropriate for use in children ≤6 years of age) — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcWestleycroupscoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Westley croup severity score (appropriate for use in children ≤6 years of age)"
    static let description = IntentDescription(
        "Computes Westley croup severity score (appropriate for use in children ≤6 years of age) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: westleycroupscore
    @Parameter(title: "Level Of Consciousness")
    var cc1: CalcWestleycroupscoreCc1Options

    @Parameter(title: "Cyanosis")
    var cc2: CalcWestleycroupscoreCc2Options

    @Parameter(title: "Stridor")
    var cc3: CalcWestleycroupscoreCc3Options

    @Parameter(title: "Air Entry")
    var cc4: CalcWestleycroupscoreCc4Options

    @Parameter(title: "Retractions")
    var cc5: CalcWestleycroupscoreCc5Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "westleycroupscore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "westleycroupscore"))
            await IntentDonations.donateCalculator(specID: "westleycroupscore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "westleycroupscore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcAlcoholScreenCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "1) How Often Do You Drink Anything Containing Alcohol?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "2) How Many Alcohol Drinks Do You Have On A Typical Day?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "3) How Often Do You Have 5 Or More Drinks On One Occasion?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "4) How Often In The Last Year Were Not Able To Stop Drinking Once You Had Started?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "5) How Often In The Last Year Have Not Been Able To Do What Was Normally Expected Of You Because Of Drinking?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "6) How Often During The Last Year Have You Needed A Drink In The Morning To Get Going After A Night Of Heavy Drinking?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "7) How Often During The Last Year Have You Felt Guilty Or Remorsefull After Drinking?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "8) How Often During The Last Year Have You Forgotten What Happened The Night Before Because Of Drinking?"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcAlcoholScreenCc9Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "9) Have You Or Someone Else Been Injured As A Result Of Your Drinking?"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc9Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcAlcoholScreenCc10Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "10) Has A Relative; Friend; Or Health Care Worker Been Concerned About Your Drinking Or Suggested You Cut Back?"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcAlcoholScreenCc10Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Alcohol Consumption Screening AUDIT Questionnaire — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAlcoholScreenIntent: AppIntent {
    static let title: LocalizedStringResource = "Alcohol Consumption Screening AUDIT Questionnaire"
    static let description = IntentDescription(
        "Computes Alcohol Consumption Screening AUDIT Questionnaire from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AlcoholScreen
    @Parameter(title: "1) How Often Do You Drink Anything Containing Alcohol?")
    var cc1: CalcAlcoholScreenCc1Options

    @Parameter(title: "2) How Many Alcohol Drinks Do You Have On A Typical Day?")
    var cc2: CalcAlcoholScreenCc2Options

    @Parameter(title: "3) How Often Do You Have 5 Or More Drinks On One Occasion?")
    var cc3: CalcAlcoholScreenCc3Options

    @Parameter(title: "4) How Often In The Last Year Were Not Able To Stop Drinking Once You Had Started?")
    var cc4: CalcAlcoholScreenCc4Options

    @Parameter(title: "5) How Often In The Last Year Have Not Been Able To Do What Was Normally Expected Of You Because Of Drinking?")
    var cc5: CalcAlcoholScreenCc5Options

    @Parameter(title: "6) How Often During The Last Year Have You Needed A Drink In The Morning To Get Going After A Night Of Heavy Drinking?")
    var cc6: CalcAlcoholScreenCc6Options

    @Parameter(title: "7) How Often During The Last Year Have You Felt Guilty Or Remorsefull After Drinking?")
    var cc7: CalcAlcoholScreenCc7Options

    @Parameter(title: "8) How Often During The Last Year Have You Forgotten What Happened The Night Before Because Of Drinking?")
    var cc8: CalcAlcoholScreenCc8Options

    @Parameter(title: "9) Have You Or Someone Else Been Injured As A Result Of Your Drinking?")
    var cc9: CalcAlcoholScreenCc9Options

    @Parameter(title: "10) Has A Relative; Friend; Or Health Care Worker Been Concerned About Your Drinking Or Suggested You Cut Back?")
    var cc10: CalcAlcoholScreenCc10Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc9": cc9.rawValue,
            "cc10": cc10.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AlcoholScreen", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AlcoholScreen"))
            await IntentDonations.donateCalculator(specID: "AlcoholScreen")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AlcoholScreen"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Androgen Deficiency in Aging Males (ADAM) Screener — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcAndrogenDefIntent: AppIntent {
    static let title: LocalizedStringResource = "Androgen Deficiency in Aging Males (ADAM) Screener"
    static let description = IntentDescription(
        "Computes Androgen Deficiency in Aging Males (ADAM) Screener from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: AndrogenDef
    @Parameter(title: "Checklist — Major Criteria?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — Major Criteria (2)?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — Minor Criteria?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — Minor Criteria (2)?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — Minor Criteria (3)?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — Minor Criteria (4)?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — Minor Criteria (5)?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — Minor Criteria (6)?")
    var checklist_opt7: Bool

    @Parameter(title: "Checklist — Minor Criteria (7)?")
    var checklist_opt8: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "Major Criteria" : nil, checklist_opt1 ? "Major Criteria (2)" : nil, checklist_opt2 ? "Minor Criteria" : nil, checklist_opt3 ? "Minor Criteria (2)" : nil, checklist_opt4 ? "Minor Criteria (3)" : nil, checklist_opt5 ? "Minor Criteria (4)" : nil, checklist_opt6 ? "Minor Criteria (5)" : nil, checklist_opt7 ? "Minor Criteria (6)" : nil, checklist_opt8 ? "Minor Criteria (7)" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "AndrogenDef", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "AndrogenDef"))
            await IntentDonations.donateCalculator(specID: "AndrogenDef")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "AndrogenDef"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcApacheScoreCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Temperature (Degrees C)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcApacheScoreCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 41 (4 points)"),
        .option1: DisplayRepresentation(title: "39-40.9 (3 points)"),
        .option2: DisplayRepresentation(title: "38.5-38.9 (1 point)"),
        .option3: DisplayRepresentation(title: "36-38.4 (0 points)"),
        .option4: DisplayRepresentation(title: "34-35.9 (1 point)"),
        .option5: DisplayRepresentation(title: "32-33.9 (2 points)"),
        .option6: DisplayRepresentation(title: "30-31.9 (3 points)"),
        .option7: DisplayRepresentation(title: "<= 29.9 (4 points)")
    ]
}

enum CalcApacheScoreCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mean Arterial Pressure (mmHg)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcApacheScoreCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 160 (4 points)"),
        .option1: DisplayRepresentation(title: "130-159 (3 points)"),
        .option2: DisplayRepresentation(title: "110-129 (2 points)"),
        .option3: DisplayRepresentation(title: "70-109 (0 points)"),
        .option4: DisplayRepresentation(title: "50-69 (2 points)"),
        .option5: DisplayRepresentation(title: "<= 49 (4 points)")
    ]
}

enum CalcApacheScoreCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Heart Rate"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcApacheScoreCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 180 (4 points)"),
        .option1: DisplayRepresentation(title: "140-179 (3 points)"),
        .option2: DisplayRepresentation(title: "110-139 (2 points)"),
        .option3: DisplayRepresentation(title: "70-109 (0 points)"),
        .option4: DisplayRepresentation(title: "55-69 (2 points)"),
        .option5: DisplayRepresentation(title: "40-54 (3 points)"),
        .option6: DisplayRepresentation(title: "<= 39 (4 points)")
    ]
}

enum CalcApacheScoreCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Respiratory Rate"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcApacheScoreCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 50 (4 points)"),
        .option1: DisplayRepresentation(title: "35-49 (3 points)"),
        .option2: DisplayRepresentation(title: "25-34 (1 point)"),
        .option3: DisplayRepresentation(title: "12-24 (0 points)"),
        .option4: DisplayRepresentation(title: "10-11 (1 point)"),
        .option5: DisplayRepresentation(title: "6-9 (2 points)"),
        .option6: DisplayRepresentation(title: "<= 5 (4 points)")
    ]
}

enum CalcApacheScoreCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "A-aPO2(FiO2>50%) or PaO2(FiO2<50%)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcApacheScoreCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 500 (4 points)"),
        .option1: DisplayRepresentation(title: "350-499 (3 points)"),
        .option2: DisplayRepresentation(title: "200-349 (2 points)"),
        .option3: DisplayRepresentation(title: "70 (0 points)"),
        .option4: DisplayRepresentation(title: "PaO2 61-70 (1 point)"),
        .option5: DisplayRepresentation(title: "PaO2 55-60 (3 points)"),
        .option6: DisplayRepresentation(title: "PaO2 < 55 (4 points)")
    ]
}

enum CalcApacheScoreCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Arterial pH or HCO3"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcApacheScoreCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "pH >=7.7 or HCO3 >=52 (4 points)"),
        .option1: DisplayRepresentation(title: "pH 7.6-7.69 or HCO3 41-51.9 (3 points)"),
        .option2: DisplayRepresentation(title: "pH 7.5-7.59 or HCO3 32-40.9 (1 point)"),
        .option3: DisplayRepresentation(title: "pH 7.33-7.49 or HCO3 22-31.9 (0 points)"),
        .option4: DisplayRepresentation(title: "pH 7.25-7.32 or HCO3 18-21.9 (2 points)"),
        .option5: DisplayRepresentation(title: "pH 7.15-7.24 or HCO3 15-17.9 (3 points)"),
        .option6: DisplayRepresentation(title: "pH <7.15 or HCO3 <15 (4 points)")
    ]
}

enum CalcApacheScoreCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Na+ (mEq/L)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcApacheScoreCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 180 (4 points)"),
        .option1: DisplayRepresentation(title: "160-179 (3 points)"),
        .option2: DisplayRepresentation(title: "155-159 (2 points)"),
        .option3: DisplayRepresentation(title: "150-154 (1 point)"),
        .option4: DisplayRepresentation(title: "130-149 (0 points)"),
        .option5: DisplayRepresentation(title: "120-129 (2 points)"),
        .option6: DisplayRepresentation(title: "111-119 (3 points)"),
        .option7: DisplayRepresentation(title: "<= 110 (4 points)")
    ]
}

enum CalcApacheScoreCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum K+ (mEq/L)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6

    static let caseDisplayRepresentations: [CalcApacheScoreCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 7 (4 points)"),
        .option1: DisplayRepresentation(title: "6-6.9 (3 points)"),
        .option2: DisplayRepresentation(title: "5.5-5.9 (1 point)"),
        .option3: DisplayRepresentation(title: "3.5-5.4 (0 points)"),
        .option4: DisplayRepresentation(title: "3-3.4 (1 point)"),
        .option5: DisplayRepresentation(title: "2.5-2.9 (2 points)"),
        .option6: DisplayRepresentation(title: "< 2.5 (4 points)")
    ]
}

enum CalcApacheScoreCc9Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creatinine (ARF means Acute Renal Failure)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcApacheScoreCc9Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 3.5 (4 points)"),
        .option1: DisplayRepresentation(title: "> 3.5 in ARF (8 points)"),
        .option2: DisplayRepresentation(title: "2-3.4 (3 points)"),
        .option3: DisplayRepresentation(title: "2-3.4 in ARF (6 points)"),
        .option4: DisplayRepresentation(title: "1.5-1.9 (2 points)"),
        .option5: DisplayRepresentation(title: "1.5-1.9 in ARF (4 points)"),
        .option6: DisplayRepresentation(title: "0.6-1.4 (0 points)"),
        .option7: DisplayRepresentation(title: "< 0.6 (2 points)")
    ]
}

enum CalcApacheScoreCc10Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hematocrit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcApacheScoreCc10Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 60 (4 points)"),
        .option1: DisplayRepresentation(title: "50-59.9 (2 points)"),
        .option2: DisplayRepresentation(title: "46-49.9 (1 point)"),
        .option3: DisplayRepresentation(title: "30-45.9 (0 points)"),
        .option4: DisplayRepresentation(title: "20-29.9 (2 points)"),
        .option5: DisplayRepresentation(title: "< 20 (4 points)")
    ]
}

enum CalcApacheScoreCc11Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "WBC Count(10^9/L)"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5

    static let caseDisplayRepresentations: [CalcApacheScoreCc11Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 40 (4 points)"),
        .option1: DisplayRepresentation(title: "20-39.9 (2 points)"),
        .option2: DisplayRepresentation(title: "15-19.9 (1 point)"),
        .option3: DisplayRepresentation(title: "3-14.9 (0 points)"),
        .option4: DisplayRepresentation(title: "1-2.9 (2 points)"),
        .option5: DisplayRepresentation(title: "< 1 (4 points)")
    ]
}

enum CalcApacheScoreCc12Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Glasgow"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12

    static let caseDisplayRepresentations: [CalcApacheScoreCc12Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "15 (0 points)"),
        .option1: DisplayRepresentation(title: "14 (1 point)"),
        .option2: DisplayRepresentation(title: "13 (2 points)"),
        .option3: DisplayRepresentation(title: "12 (3 points)"),
        .option4: DisplayRepresentation(title: "11 (4 points)"),
        .option5: DisplayRepresentation(title: "10 (5 points)"),
        .option6: DisplayRepresentation(title: "9 (6 points)"),
        .option7: DisplayRepresentation(title: "8 (7 points)"),
        .option8: DisplayRepresentation(title: "7 (8 points)"),
        .option9: DisplayRepresentation(title: "6 (9 points)"),
        .option10: DisplayRepresentation(title: "5 (10 points)"),
        .option11: DisplayRepresentation(title: "4 (11 points)"),
        .option12: DisplayRepresentation(title: "<=3 (12 points)")
    ]
}

enum CalcApacheScoreCc13Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age (years)"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcApacheScoreCc13Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: ">= 75 (6 points)"),
        .option1: DisplayRepresentation(title: "65-74 (5 points)"),
        .option2: DisplayRepresentation(title: "55-64 (3 points)"),
        .option3: DisplayRepresentation(title: "45-54 (2 points)"),
        .option4: DisplayRepresentation(title: "<= 44 (0 points)")
    ]
}

enum CalcApacheScoreCc14Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Chronic Health Problems: 1) Cirrhosis Of The Liver Confirmed By Biopsy 2) New York Heart Association Class Iv 3) Severe Copd -- Hypercapnia; Home O2 Use; Or Pulmonary Hypertension 4) On Regular Dialysis Or 5) Immunocompromised"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcApacheScoreCc14Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

/// APACHE II Scoring System and Mortality Estimates (Acute Physiology and Chronic Health Disease Classification System II) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcApacheScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "APACHE II Scoring System and Mortality Estimates (Acute Physiology and Chronic Health Disease Classification System II)"
    static let description = IntentDescription(
        "Computes APACHE II Scoring System and Mortality Estimates (Acute Physiology and Chronic Health Disease Classification System II) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ApacheScore
    @Parameter(title: "Temperature (Degrees C)")
    var cc1: CalcApacheScoreCc1Options

    @Parameter(title: "Mean Arterial Pressure (mmHg)")
    var cc2: CalcApacheScoreCc2Options

    @Parameter(title: "Heart Rate")
    var cc3: CalcApacheScoreCc3Options

    @Parameter(title: "Respiratory Rate")
    var cc4: CalcApacheScoreCc4Options

    @Parameter(title: "A-aPO2(FiO2>50%) or PaO2(FiO2<50%)")
    var cc5: CalcApacheScoreCc5Options

    @Parameter(title: "Arterial pH or HCO3")
    var cc6: CalcApacheScoreCc6Options

    @Parameter(title: "Serum Na+ (mEq/L)")
    var cc7: CalcApacheScoreCc7Options

    @Parameter(title: "Serum K+ (mEq/L)")
    var cc8: CalcApacheScoreCc8Options

    @Parameter(title: "Serum Creatinine (ARF means Acute Renal Failure)")
    var cc9: CalcApacheScoreCc9Options

    @Parameter(title: "Hematocrit")
    var cc10: CalcApacheScoreCc10Options

    @Parameter(title: "WBC Count(10^9/L)")
    var cc11: CalcApacheScoreCc11Options

    @Parameter(title: "Glasgow")
    var cc12: CalcApacheScoreCc12Options

    @Parameter(title: "Age (years)")
    var cc13: CalcApacheScoreCc13Options

    @Parameter(title: "Chronic Health Problems: 1) Cirrhosis Of The Liver Confirmed By Biopsy 2) New York Heart Association Class Iv 3) Severe Copd -- Hypercapnia; Home O2 Use; Or Pulmonary Hypertension 4) On Regular Dialysis Or 5) Immunocompromised")
    var cc14: CalcApacheScoreCc14Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc9": cc9.rawValue,
            "cc10": cc10.rawValue,
            "cc11": cc11.rawValue,
            "cc12": cc12.rawValue,
            "cc13": cc13.rawValue,
            "cc14": cc14.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ApacheScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ApacheScore"))
            await IntentDonations.donateCalculator(specID: "ApacheScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ApacheScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBODECc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Fev1 % Predicted After Bronchodialator"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcBODECc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcBODECc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "6 Minute Walk Distance"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcBODECc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcBODECc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mmrc Dyspnea Scale (4 Is Worst)"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcBODECc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcBODECc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Body Mass Index"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBODECc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// BODE Index for COPD Survival Prediction — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBODEIntent: AppIntent {
    static let title: LocalizedStringResource = "BODE Index for COPD Survival Prediction"
    static let description = IntentDescription(
        "Computes BODE Index for COPD Survival Prediction from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BODE
    @Parameter(title: "Fev1 % Predicted After Bronchodialator")
    var cc1: CalcBODECc1Options

    @Parameter(title: "6 Minute Walk Distance")
    var cc2: CalcBODECc2Options

    @Parameter(title: "Mmrc Dyspnea Scale (4 Is Worst)")
    var cc3: CalcBODECc3Options

    @Parameter(title: "Body Mass Index")
    var cc4: CalcBODECc4Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BODE", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BODE"))
            await IntentDonations.donateCalculator(specID: "BODE")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BODE"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBayesianAnalysis_1Prevalence_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prevalence unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBayesianAnalysis_1Prevalence_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcBayesianAnalysis_1Sensitivity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensitivity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBayesianAnalysis_1Sensitivity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcBayesianAnalysis_1Specificity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Specificity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBayesianAnalysis_1Specificity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// Bayesian Statistics I — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBayesianAnalysis_1Intent: AppIntent {
    static let title: LocalizedStringResource = "Bayesian Statistics I"
    static let description = IntentDescription(
        "Computes Bayesian Statistics I from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BayesianAnalysis_1
    @Parameter(title: "Prevalence")
    var Prevalence: Double

    @Parameter(title: "Prevalence unit")
    var Prevalence_unit: CalcBayesianAnalysis_1Prevalence_unitOptions

    @Parameter(title: "Sensitivity")
    var Sensitivity: Double

    @Parameter(title: "Sensitivity unit")
    var Sensitivity_unit: CalcBayesianAnalysis_1Sensitivity_unitOptions

    @Parameter(title: "Specificity")
    var Specificity: Double

    @Parameter(title: "Specificity unit")
    var Specificity_unit: CalcBayesianAnalysis_1Specificity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prevalence": String(Prevalence),
            "Prevalence_unit": Prevalence_unit.rawValue,
            "Sensitivity": String(Sensitivity),
            "Sensitivity_unit": Sensitivity_unit.rawValue,
            "Specificity": String(Specificity),
            "Specificity_unit": Specificity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BayesianAnalysis_1", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BayesianAnalysis_1"))
            await IntentDonations.donateCalculator(specID: "BayesianAnalysis_1")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BayesianAnalysis_1"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Bayesian Statistics II — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBayesianAnalysis_2Intent: AppIntent {
    static let title: LocalizedStringResource = "Bayesian Statistics II"
    static let description = IntentDescription(
        "Computes Bayesian Statistics II from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BayesianAnalysis_2
    @Parameter(title: "True Pos (#)")
    var True_Pos: Double

    @Parameter(title: "False Pos (#)")
    var False_Pos: Double

    @Parameter(title: "True Neg (#)")
    var True_Neg: Double

    @Parameter(title: "False Neg (#)")
    var False_Neg: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "True_Pos": String(True_Pos),
            "False_Pos": String(False_Pos),
            "True_Neg": String(True_Neg),
            "False_Neg": String(False_Neg),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BayesianAnalysis_2", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BayesianAnalysis_2"))
            await IntentDonations.donateCalculator(specID: "BayesianAnalysis_2")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BayesianAnalysis_2"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBloodPressurePercentBoysAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentBoysAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBloodPressurePercentBoysHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBloodPressurePercentBoysHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

enum CalcBloodPressurePercentBoysSystolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic BP unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentBoysSystolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cmHg"),
        .option1: DisplayRepresentation(title: "mmHg")
    ]
}

enum CalcBloodPressurePercentBoysDiastolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Diastolic BP unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentBoysDiastolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cmHg"),
        .option1: DisplayRepresentation(title: "mmHg")
    ]
}

/// Blood Pressure Percentiles for Boys (2 - 17 years) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBloodPressurePercentBoysIntent: AppIntent {
    static let title: LocalizedStringResource = "Blood Pressure Percentiles for Boys (2 - 17 years)"
    static let description = IntentDescription(
        "Computes Blood Pressure Percentiles for Boys (2 - 17 years) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BloodPressurePercentBoys
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcBloodPressurePercentBoysAge_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcBloodPressurePercentBoysHeight_unitOptions

    @Parameter(title: "Systolic BP")
    var Systolic_BP: Double

    @Parameter(title: "Systolic BP unit")
    var Systolic_BP_unit: CalcBloodPressurePercentBoysSystolic_BP_unitOptions

    @Parameter(title: "Diastolic BP")
    var Diastolic_BP: Double

    @Parameter(title: "Diastolic BP unit")
    var Diastolic_BP_unit: CalcBloodPressurePercentBoysDiastolic_BP_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Systolic_BP": String(Systolic_BP),
            "Systolic_BP_unit": Systolic_BP_unit.rawValue,
            "Diastolic_BP": String(Diastolic_BP),
            "Diastolic_BP_unit": Diastolic_BP_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BloodPressurePercentBoys", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercentBoys"))
            await IntentDonations.donateCalculator(specID: "BloodPressurePercentBoys")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercentBoys"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcBloodPressurePercentGirlsAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentGirlsAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcBloodPressurePercentGirlsHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcBloodPressurePercentGirlsHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

enum CalcBloodPressurePercentGirlsSystolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic BP unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentGirlsSystolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cmHg"),
        .option1: DisplayRepresentation(title: "mmHg")
    ]
}

enum CalcBloodPressurePercentGirlsDiastolic_BP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Diastolic BP unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcBloodPressurePercentGirlsDiastolic_BP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cmHg"),
        .option1: DisplayRepresentation(title: "mmHg")
    ]
}

/// Blood Pressure Percentiles for Girls (2 - 17 years) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcBloodPressurePercentGirlsIntent: AppIntent {
    static let title: LocalizedStringResource = "Blood Pressure Percentiles for Girls (2 - 17 years)"
    static let description = IntentDescription(
        "Computes Blood Pressure Percentiles for Girls (2 - 17 years) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: BloodPressurePercentGirls
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcBloodPressurePercentGirlsAge_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcBloodPressurePercentGirlsHeight_unitOptions

    @Parameter(title: "Systolic BP")
    var Systolic_BP: Double

    @Parameter(title: "Systolic BP unit")
    var Systolic_BP_unit: CalcBloodPressurePercentGirlsSystolic_BP_unitOptions

    @Parameter(title: "Diastolic BP")
    var Diastolic_BP: Double

    @Parameter(title: "Diastolic BP unit")
    var Diastolic_BP_unit: CalcBloodPressurePercentGirlsDiastolic_BP_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Systolic_BP": String(Systolic_BP),
            "Systolic_BP_unit": Systolic_BP_unit.rawValue,
            "Diastolic_BP": String(Diastolic_BP),
            "Diastolic_BP_unit": Diastolic_BP_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "BloodPressurePercentGirls", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercentGirls"))
            await IntentDonations.donateCalculator(specID: "BloodPressurePercentGirls")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "BloodPressurePercentGirls"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCDAICc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Average Abdominal Pain Rating Over Seven Days"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcCDAICc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4")
    ]
}

enum CalcCDAICc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "General Well Being Each Day Over Seven Days"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCDAICc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcCDAICc11Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Finding Of An Abdominal Mass"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCDAICc11Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Crohn's disease activity index (CDAI) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCDAIIntent: AppIntent {
    static let title: LocalizedStringResource = "Crohn's disease activity index (CDAI)"
    static let description = IntentDescription(
        "Computes Crohn's disease activity index (CDAI) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CDAI
    @Parameter(title: "cc1")
    var cc1: Double

    @Parameter(title: "Average Abdominal Pain Rating Over Seven Days")
    var cc3: CalcCDAICc3Options

    @Parameter(title: "General Well Being Each Day Over Seven Days")
    var cc4: CalcCDAICc4Options

    @Parameter(title: "Finding Of An Abdominal Mass")
    var cc11: CalcCDAICc11Options

    @Parameter(title: "cc12")
    var cc12: Double

    @Parameter(title: "cc13")
    var cc13: Double

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc10?")
    var checklist_opt6: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc2" : nil, checklist_opt1 ? "cc5" : nil, checklist_opt2 ? "cc6" : nil, checklist_opt3 ? "cc7" : nil, checklist_opt4 ? "cc8" : nil, checklist_opt5 ? "cc9" : nil, checklist_opt6 ? "cc10" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc1": String(cc1),
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc11": cc11.rawValue,
            "cc12": String(cc12),
            "cc13": String(cc13),
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CDAI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CDAI"))
            await IntentDonations.donateCalculator(specID: "CDAI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CDAI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCDCWeightForAgeBoysAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCDCWeightForAgeBoysAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcCDCWeightForAgeBoysWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCDCWeightForAgeBoysWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// CDC Weight for Age Percentiles for Boys (2-20 years) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCDCWeightForAgeBoysIntent: AppIntent {
    static let title: LocalizedStringResource = "CDC Weight for Age Percentiles for Boys (2-20 years)"
    static let description = IntentDescription(
        "Computes CDC Weight for Age Percentiles for Boys (2-20 years) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CDCWeightForAgeBoys
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCDCWeightForAgeBoysAge_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCDCWeightForAgeBoysWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CDCWeightForAgeBoys", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForAgeBoys"))
            await IntentDonations.donateCalculator(specID: "CDCWeightForAgeBoys")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForAgeBoys"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCDCWeightForAgeGirlsAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCDCWeightForAgeGirlsAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcCDCWeightForAgeGirlsWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCDCWeightForAgeGirlsWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

/// CDC Weight for Age Percentiles for Girls (2-20 years) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCDCWeightForAgeGirlsIntent: AppIntent {
    static let title: LocalizedStringResource = "CDC Weight for Age Percentiles for Girls (2-20 years)"
    static let description = IntentDescription(
        "Computes CDC Weight for Age Percentiles for Girls (2-20 years) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CDCWeightForAgeGirls
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCDCWeightForAgeGirlsAge_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCDCWeightForAgeGirlsWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CDCWeightForAgeGirls", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForAgeGirls"))
            await IntentDonations.donateCalculator(specID: "CDCWeightForAgeGirls")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForAgeGirls"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCDCWeightForHeightBoysHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCDCWeightForHeightBoysHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcCDCWeightForHeightBoysWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcCDCWeightForHeightBoysWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

/// CDC Weight for Height Percentiles for Boys (77-121 cm tall) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCDCWeightForHeightBoysIntent: AppIntent {
    static let title: LocalizedStringResource = "CDC Weight for Height Percentiles for Boys (77-121 cm tall)"
    static let description = IntentDescription(
        "Computes CDC Weight for Height Percentiles for Boys (77-121 cm tall) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CDCWeightForHeightBoys
    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcCDCWeightForHeightBoysHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCDCWeightForHeightBoysWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CDCWeightForHeightBoys", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForHeightBoys"))
            await IntentDonations.donateCalculator(specID: "CDCWeightForHeightBoys")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForHeightBoys"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCDCWeightForHeightGirlsHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCDCWeightForHeightGirlsHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcCDCWeightForHeightGirlsWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcCDCWeightForHeightGirlsWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

/// CDC Weight for Height Percentiles for Girls (77-121 cm tall) — one of the bundled native calculators (Pediatrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCDCWeightForHeightGirlsIntent: AppIntent {
    static let title: LocalizedStringResource = "CDC Weight for Height Percentiles for Girls (77-121 cm tall)"
    static let description = IntentDescription(
        "Computes CDC Weight for Height Percentiles for Girls (77-121 cm tall) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CDCWeightForHeightGirls
    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcCDCWeightForHeightGirlsHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCDCWeightForHeightGirlsWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CDCWeightForHeightGirls", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForHeightGirls"))
            await IntentDonations.donateCalculator(specID: "CDCWeightForHeightGirls")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CDCWeightForHeightGirls"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCIWACc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Nausea And Vomiting: Ask 'Do You Feel Sick To Your Stomach? Have You Vomited?' Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tremor: Arms Extended And Fingers Spread Apart. Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Paroxysmal Sweats: Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Anxiety: Ask 'Do You Feel Nervous?' Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Agitation: Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Tactile Disturbances: Ask 'Have You Any Itching; Pins And Needles Sensations; Burning Sensations; Numbness Or Do You Feel Bugs Crawling On Or Under Your Skin?' Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Auditory Disturbances: Ask 'Are You More Aware Of Sounds Around You? Are They Harsh? Do They Frighten You? Are You Hearing Anything That Is Disturbing To You? Are You Hearing Things You Know Are Not There?' Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Visual Disturbances: Ask 'Does The Light Appear To Be Too Bright? Is Its Color Different? Does It Hurt Your Eyes? Are You Seeing Anything That Is Disturbing To You? Are You Seeing Things You Know Are Not There?' Observation."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc9Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Headache; Fullness In Head: Ask 'Does Your Head Feel Different? Does It Feel As If There Is A Band Around Your Head?' Do Not Rate For Dizziness Or Lightheadedness. Otherwise; Rate Severity."

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCIWACc9Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5"),
        .option5: DisplayRepresentation(title: "Option 6"),
        .option6: DisplayRepresentation(title: "Option 7"),
        .option7: DisplayRepresentation(title: "Option 8")
    ]
}

enum CalcCIWACc10Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Orientation And Clouding Of Sensorium: Ask 'What Day Is This? Where Are You? Who Am I?' Count Forward By Three."

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCIWACc10Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

/// CIWA-Ar Clinical Institute Withdrawal Assessment for Alcohol scale — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCIWAIntent: AppIntent {
    static let title: LocalizedStringResource = "CIWA-Ar Clinical Institute Withdrawal Assessment for Alcohol scale"
    static let description = IntentDescription(
        "Computes CIWA-Ar Clinical Institute Withdrawal Assessment for Alcohol scale from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CIWA
    @Parameter(title: "Nausea And Vomiting: Ask 'Do You Feel Sick To Your Stomach? Have You Vomited?' Observation.")
    var cc1: CalcCIWACc1Options

    @Parameter(title: "Tremor: Arms Extended And Fingers Spread Apart. Observation.")
    var cc2: CalcCIWACc2Options

    @Parameter(title: "Paroxysmal Sweats: Observation.")
    var cc3: CalcCIWACc3Options

    @Parameter(title: "Anxiety: Ask 'Do You Feel Nervous?' Observation.")
    var cc4: CalcCIWACc4Options

    @Parameter(title: "Agitation: Observation.")
    var cc5: CalcCIWACc5Options

    @Parameter(title: "Tactile Disturbances: Ask 'Have You Any Itching; Pins And Needles Sensations; Burning Sensations; Numbness Or Do You Feel Bugs Crawling On Or Under Your Skin?' Observation.")
    var cc6: CalcCIWACc6Options

    @Parameter(title: "Auditory Disturbances: Ask 'Are You More Aware Of Sounds Around You? Are They Harsh? Do They Frighten You? Are You Hearing Anything That Is Disturbing To You? Are You Hearing Things You Know Are Not There?' Observation.")
    var cc7: CalcCIWACc7Options

    @Parameter(title: "Visual Disturbances: Ask 'Does The Light Appear To Be Too Bright? Is Its Color Different? Does It Hurt Your Eyes? Are You Seeing Anything That Is Disturbing To You? Are You Seeing Things You Know Are Not There?' Observation.")
    var cc8: CalcCIWACc8Options

    @Parameter(title: "Headache; Fullness In Head: Ask 'Does Your Head Feel Different? Does It Feel As If There Is A Band Around Your Head?' Do Not Rate For Dizziness Or Lightheadedness. Otherwise; Rate Severity.")
    var cc9: CalcCIWACc9Options

    @Parameter(title: "Orientation And Clouding Of Sensorium: Ask 'What Day Is This? Where Are You? Who Am I?' Count Forward By Three.")
    var cc10: CalcCIWACc10Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc9": cc9.rawValue,
            "cc10": cc10.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CIWA", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CIWA"))
            await IntentDonations.donateCalculator(specID: "CIWA")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CIWA"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCSFProteinProtein_CSF_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Protein CSF unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCSFProteinProtein_CSF_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcCSFProteinProtein_Serum_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Protein Serum unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCSFProteinProtein_Serum_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcCSFProteinHCT_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HCT unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCSFProteinHCT_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcCSFProteinRBC_CSF_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "RBC CSF unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSFProteinRBC_CSF_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

enum CalcCSFProteinRBC_Blood_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "RBC Blood unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSFProteinRBC_Blood_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

/// CSF Protein Concentration Correction in Blood Contaminated CSF — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCSFProteinIntent: AppIntent {
    static let title: LocalizedStringResource = "CSF Protein Concentration Correction in Blood Contaminated CSF"
    static let description = IntentDescription(
        "Computes CSF Protein Concentration Correction in Blood Contaminated CSF from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CSFProtein
    @Parameter(title: "Protein CSF")
    var Protein_CSF: Double

    @Parameter(title: "Protein CSF unit")
    var Protein_CSF_unit: CalcCSFProteinProtein_CSF_unitOptions

    @Parameter(title: "Protein Serum")
    var Protein_Serum: Double

    @Parameter(title: "Protein Serum unit")
    var Protein_Serum_unit: CalcCSFProteinProtein_Serum_unitOptions

    @Parameter(title: "HCT")
    var HCT: Double

    @Parameter(title: "HCT unit")
    var HCT_unit: CalcCSFProteinHCT_unitOptions

    @Parameter(title: "RBC CSF")
    var RBC_CSF: Double

    @Parameter(title: "RBC CSF unit")
    var RBC_CSF_unit: CalcCSFProteinRBC_CSF_unitOptions

    @Parameter(title: "RBC Blood")
    var RBC_Blood: Double

    @Parameter(title: "RBC Blood unit")
    var RBC_Blood_unit: CalcCSFProteinRBC_Blood_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Protein_CSF": String(Protein_CSF),
            "Protein_CSF_unit": Protein_CSF_unit.rawValue,
            "Protein_Serum": String(Protein_Serum),
            "Protein_Serum_unit": Protein_Serum_unit.rawValue,
            "HCT": String(HCT),
            "HCT_unit": HCT_unit.rawValue,
            "RBC_CSF": String(RBC_CSF),
            "RBC_CSF_unit": RBC_CSF_unit.rawValue,
            "RBC_Blood": String(RBC_Blood),
            "RBC_Blood_unit": RBC_Blood_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CSFProtein", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CSFProtein"))
            await IntentDonations.donateCalculator(specID: "CSFProtein")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CSFProtein"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCSF_WBCWBC_CSF_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "WBC CSF unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSF_WBCWBC_CSF_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

enum CalcCSF_WBCWBC_Blood_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "WBC Blood unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSF_WBCWBC_Blood_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

enum CalcCSF_WBCRBC_CSF_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "RBC CSF unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSF_WBCRBC_CSF_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

enum CalcCSF_WBCRBC_Blood_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "RBC Blood unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCSF_WBCRBC_Blood_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "/mm^3"),
        .option1: DisplayRepresentation(title: "million/mm^3")
    ]
}

/// CSF WBC Correction in Blood Contaminated CSF — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCSF_WBCIntent: AppIntent {
    static let title: LocalizedStringResource = "CSF WBC Correction in Blood Contaminated CSF"
    static let description = IntentDescription(
        "Computes CSF WBC Correction in Blood Contaminated CSF from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CSF_WBC
    @Parameter(title: "WBC CSF")
    var WBC_CSF: Double

    @Parameter(title: "WBC CSF unit")
    var WBC_CSF_unit: CalcCSF_WBCWBC_CSF_unitOptions

    @Parameter(title: "WBC Blood")
    var WBC_Blood: Double

    @Parameter(title: "WBC Blood unit")
    var WBC_Blood_unit: CalcCSF_WBCWBC_Blood_unitOptions

    @Parameter(title: "RBC CSF")
    var RBC_CSF: Double

    @Parameter(title: "RBC CSF unit")
    var RBC_CSF_unit: CalcCSF_WBCRBC_CSF_unitOptions

    @Parameter(title: "RBC Blood")
    var RBC_Blood: Double

    @Parameter(title: "RBC Blood unit")
    var RBC_Blood_unit: CalcCSF_WBCRBC_Blood_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "WBC_CSF": String(WBC_CSF),
            "WBC_CSF_unit": WBC_CSF_unit.rawValue,
            "WBC_Blood": String(WBC_Blood),
            "WBC_Blood_unit": WBC_Blood_unit.rawValue,
            "RBC_CSF": String(RBC_CSF),
            "RBC_CSF_unit": RBC_CSF_unit.rawValue,
            "RBC_Blood": String(RBC_Blood),
            "RBC_Blood_unit": RBC_Blood_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CSF_WBC", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CSF_WBC"))
            await IntentDonations.donateCalculator(specID: "CSF_WBC")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CSF_WBC"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCVDinDM1Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "months"),
        .option1: DisplayRepresentation(title: "years")
    ]
}

enum CalcCVDinDM1DM_Duration_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "DM Duration unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1DM_Duration_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "months"),
        .option1: DisplayRepresentation(title: "years")
    ]
}

enum CalcCVDinDM1Total_Cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1Total_Cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcCVDinDM1HDL_Cholesterol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HDL Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1HDL_Cholesterol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcCVDinDM1HbA1C_DCCT_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HbA1C DCCT unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCVDinDM1HbA1C_DCCT_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcCVDinDM1Systolic_Blood_Pressure_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic Blood Pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcCVDinDM1Systolic_Blood_Pressure_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcCVDinDM1SmokerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Smoker"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1SmokerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcCVDinDM1MacroalbuminuriaOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Macroalbuminuria"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1MacroalbuminuriaOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

enum CalcCVDinDM1Prior_CVDOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prior Cvd"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVDinDM1Prior_CVDOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Yes"),
        .option1: DisplayRepresentation(title: "No")
    ]
}

/// Cardiovascular Risk Assessment in Type I Diabetes (5-year) — one of the bundled native calculators (Endocrine).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCVDinDM1Intent: AppIntent {
    static let title: LocalizedStringResource = "Cardiovascular Risk Assessment in Type I Diabetes (5-year)"
    static let description = IntentDescription(
        "Computes Cardiovascular Risk Assessment in Type I Diabetes (5-year) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CVDinDM1
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCVDinDM1Age_unitOptions

    @Parameter(title: "DM Duration")
    var DM_Duration: Double

    @Parameter(title: "DM Duration unit")
    var DM_Duration_unit: CalcCVDinDM1DM_Duration_unitOptions

    @Parameter(title: "Total Cholesterol")
    var Total_Cholesterol: Double

    @Parameter(title: "Total Cholesterol unit")
    var Total_Cholesterol_unit: CalcCVDinDM1Total_Cholesterol_unitOptions

    @Parameter(title: "HDL Cholesterol")
    var HDL_Cholesterol: Double

    @Parameter(title: "HDL Cholesterol unit")
    var HDL_Cholesterol_unit: CalcCVDinDM1HDL_Cholesterol_unitOptions

    @Parameter(title: "HbA1C DCCT")
    var HbA1C_DCCT: Double

    @Parameter(title: "HbA1C DCCT unit")
    var HbA1C_DCCT_unit: CalcCVDinDM1HbA1C_DCCT_unitOptions

    @Parameter(title: "Systolic Blood Pressure")
    var Systolic_Blood_Pressure: Double

    @Parameter(title: "Systolic Blood Pressure unit")
    var Systolic_Blood_Pressure_unit: CalcCVDinDM1Systolic_Blood_Pressure_unitOptions

    @Parameter(title: "Smoker")
    var Smoker: CalcCVDinDM1SmokerOptions

    @Parameter(title: "Macroalbuminuria")
    var Macroalbuminuria: CalcCVDinDM1MacroalbuminuriaOptions

    @Parameter(title: "Prior Cvd")
    var Prior_CVD: CalcCVDinDM1Prior_CVDOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "DM_Duration": String(DM_Duration),
            "DM_Duration_unit": DM_Duration_unit.rawValue,
            "Total_Cholesterol": String(Total_Cholesterol),
            "Total_Cholesterol_unit": Total_Cholesterol_unit.rawValue,
            "HDL_Cholesterol": String(HDL_Cholesterol),
            "HDL_Cholesterol_unit": HDL_Cholesterol_unit.rawValue,
            "HbA1C_DCCT": String(HbA1C_DCCT),
            "HbA1C_DCCT_unit": HbA1C_DCCT_unit.rawValue,
            "Systolic_Blood_Pressure": String(Systolic_Blood_Pressure),
            "Systolic_Blood_Pressure_unit": Systolic_Blood_Pressure_unit.rawValue,
            "Smoker": Smoker.rawValue,
            "Macroalbuminuria": Macroalbuminuria.rawValue,
            "Prior_CVD": Prior_CVD.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CVDinDM1", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CVDinDM1"))
            await IntentDonations.donateCalculator(specID: "CVDinDM1")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CVDinDM1"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCVRiskRevised2018Age_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018Age_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcCVRiskRevised2018RaceOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Race"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018RaceOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "American Indian or Alaska Native"),
        .option1: DisplayRepresentation(title: "Asian"),
        .option2: DisplayRepresentation(title: "Black or African American"),
        .option3: DisplayRepresentation(title: "Native Hawaiian or Other Pacific Islander"),
        .option4: DisplayRepresentation(title: "White")
    ]
}

enum CalcCVRiskRevised2018SexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018SexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcCVRiskRevised2018Chol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018Chol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcCVRiskRevised2018HDL_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HDL Cholesterol unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018HDL_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mg/dL"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcCVRiskRevised2018SBP_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Systolic Blood Pressure unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018SBP_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcCVRiskRevised2018On_Hypertension_MedOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "On Hypertension Med"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018On_Hypertension_MedOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcCVRiskRevised2018DiabetesOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Diabetes"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018DiabetesOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

enum CalcCVRiskRevised2018SmokerOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Smoker"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCVRiskRevised2018SmokerOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "No"),
        .option1: DisplayRepresentation(title: "Yes")
    ]
}

/// Cardiovascular Risk Assessment (10-year, Revised Pooled Cohort Equations 2018) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCVRiskRevised2018Intent: AppIntent {
    static let title: LocalizedStringResource = "Cardiovascular Risk Assessment (10-year, Revised Pooled Cohort Equations 2018)"
    static let description = IntentDescription(
        "Computes Cardiovascular Risk Assessment (10-year, Revised Pooled Cohort Equations 2018) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CVRiskRevised2018
    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcCVRiskRevised2018Age_unitOptions

    @Parameter(title: "Race")
    var Race: CalcCVRiskRevised2018RaceOptions

    @Parameter(title: "Sex")
    var Sex: CalcCVRiskRevised2018SexOptions

    @Parameter(title: "Total Cholesterol")
    var Chol: Double

    @Parameter(title: "Total Cholesterol unit")
    var Chol_unit: CalcCVRiskRevised2018Chol_unitOptions

    @Parameter(title: "HDL Cholesterol")
    var HDL: Double

    @Parameter(title: "HDL Cholesterol unit")
    var HDL_unit: CalcCVRiskRevised2018HDL_unitOptions

    @Parameter(title: "Systolic Blood Pressure")
    var SBP: Double

    @Parameter(title: "Systolic Blood Pressure unit")
    var SBP_unit: CalcCVRiskRevised2018SBP_unitOptions

    @Parameter(title: "On Hypertension Med")
    var On_Hypertension_Med: CalcCVRiskRevised2018On_Hypertension_MedOptions

    @Parameter(title: "Diabetes")
    var Diabetes: CalcCVRiskRevised2018DiabetesOptions

    @Parameter(title: "Smoker")
    var Smoker: CalcCVRiskRevised2018SmokerOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Race": Race.rawValue,
            "Sex": Sex.rawValue,
            "Chol": String(Chol),
            "Chol_unit": Chol_unit.rawValue,
            "HDL": String(HDL),
            "HDL_unit": HDL_unit.rawValue,
            "SBP": String(SBP),
            "SBP_unit": SBP_unit.rawValue,
            "On_Hypertension_Med": On_Hypertension_Med.rawValue,
            "Diabetes": Diabetes.rawValue,
            "Smoker": Smoker.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CVRiskRevised2018", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CVRiskRevised2018"))
            await IntentDonations.donateCalculator(specID: "CVRiskRevised2018")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CVRiskRevised2018"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCalciumAlbumin_SISerum_Ca_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Ca unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCalciumAlbumin_SISerum_Ca_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcCalciumAlbumin_SINormal_AlbuminOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Normal Albumin"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcCalciumAlbumin_SINormal_AlbuminOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "40 g/L"),
        .option1: DisplayRepresentation(title: "44 g/L")
    ]
}

/// Calcium Correction in Hypoalbuminemia (SI units) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCalciumAlbumin_SIIntent: AppIntent {
    static let title: LocalizedStringResource = "Calcium Correction in Hypoalbuminemia (SI units)"
    static let description = IntentDescription(
        "Computes Calcium Correction in Hypoalbuminemia (SI units) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CalciumAlbumin_SI
    @Parameter(title: "Serum Ca")
    var Serum_Ca: Double

    @Parameter(title: "Serum Ca unit")
    var Serum_Ca_unit: CalcCalciumAlbumin_SISerum_Ca_unitOptions

    @Parameter(title: "Normal Albumin")
    var Normal_Albumin: CalcCalciumAlbumin_SINormal_AlbuminOptions

    @Parameter(title: "Patient Albumin (g/L)")
    var Patient_Albumin: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Serum_Ca": String(Serum_Ca),
            "Serum_Ca_unit": Serum_Ca_unit.rawValue,
            "Normal_Albumin": Normal_Albumin.rawValue,
            "Patient_Albumin": String(Patient_Albumin),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CalciumAlbumin_SI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CalciumAlbumin_SI"))
            await IntentDonations.donateCalculator(specID: "CalciumAlbumin_SI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CalciumAlbumin_SI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCardiacOutputO2_Consumption_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "O2 Consumption unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCardiacOutputO2_Consumption_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L/min"),
        .option1: DisplayRepresentation(title: "L/sec"),
        .option2: DisplayRepresentation(title: "mL/hr"),
        .option3: DisplayRepresentation(title: "mL/min"),
        .option4: DisplayRepresentation(title: "mL/sec")
    ]
}

enum CalcCardiacOutputHgb_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Hgb unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCardiacOutputHgb_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcCardiacOutputO2Sat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "O2Sat unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCardiacOutputO2Sat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcCardiacOutputPaO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "PaO2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcCardiacOutputPaO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

enum CalcCardiacOutputO2vSat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "O2vSat unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCardiacOutputO2vSat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcCardiacOutputPvO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "PvO2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcCardiacOutputPvO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

/// Cardiac Output — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCardiacOutputIntent: AppIntent {
    static let title: LocalizedStringResource = "Cardiac Output"
    static let description = IntentDescription(
        "Computes Cardiac Output from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CardiacOutput
    @Parameter(title: "O2 Consumption")
    var O2_Consumption: Double

    @Parameter(title: "O2 Consumption unit")
    var O2_Consumption_unit: CalcCardiacOutputO2_Consumption_unitOptions

    @Parameter(title: "Hgb")
    var Hgb: Double

    @Parameter(title: "Hgb unit")
    var Hgb_unit: CalcCardiacOutputHgb_unitOptions

    @Parameter(title: "O2Sat")
    var O2Sat: Double

    @Parameter(title: "O2Sat unit")
    var O2Sat_unit: CalcCardiacOutputO2Sat_unitOptions

    @Parameter(title: "PaO2")
    var PaO2: Double

    @Parameter(title: "PaO2 unit")
    var PaO2_unit: CalcCardiacOutputPaO2_unitOptions

    @Parameter(title: "O2vSat")
    var O2vSat: Double

    @Parameter(title: "O2vSat unit")
    var O2vSat_unit: CalcCardiacOutputO2vSat_unitOptions

    @Parameter(title: "PvO2")
    var PvO2: Double

    @Parameter(title: "PvO2 unit")
    var PvO2_unit: CalcCardiacOutputPvO2_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "O2_Consumption": String(O2_Consumption),
            "O2_Consumption_unit": O2_Consumption_unit.rawValue,
            "Hgb": String(Hgb),
            "Hgb_unit": Hgb_unit.rawValue,
            "O2Sat": String(O2Sat),
            "O2Sat_unit": O2Sat_unit.rawValue,
            "PaO2": String(PaO2),
            "PaO2_unit": PaO2_unit.rawValue,
            "O2vSat": String(O2vSat),
            "O2vSat_unit": O2vSat_unit.rawValue,
            "PvO2": String(PvO2),
            "PvO2_unit": PvO2_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CardiacOutput", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CardiacOutput"))
            await IntentDonations.donateCalculator(specID: "CardiacOutput")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CardiacOutput"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCardiacOutput_MCO2_Consump_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "O2 Consump unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcCardiacOutput_MCO2_Consump_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L/min"),
        .option1: DisplayRepresentation(title: "L/sec"),
        .option2: DisplayRepresentation(title: "mL/hr"),
        .option3: DisplayRepresentation(title: "mL/min"),
        .option4: DisplayRepresentation(title: "mL/sec")
    ]
}

enum CalcCardiacOutput_MCArterial_O2_Content_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Arterial O2 Content unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCardiacOutput_MCArterial_O2_Content_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Vol%"),
        .option1: DisplayRepresentation(title: "mL/L"),
        .option2: DisplayRepresentation(title: "mL/dL")
    ]
}

enum CalcCardiacOutput_MCVenous_O2_Content_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Venous O2 Content unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCardiacOutput_MCVenous_O2_Content_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Vol%"),
        .option1: DisplayRepresentation(title: "mL/L"),
        .option2: DisplayRepresentation(title: "mL/dL")
    ]
}

enum CalcCardiacOutput_MCHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcCardiacOutput_MCHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcCardiacOutput_MCWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcCardiacOutput_MCWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm"),
        .option1: DisplayRepresentation(title: "kg"),
        .option2: DisplayRepresentation(title: "lb"),
        .option3: DisplayRepresentation(title: "mg")
    ]
}

/// Cardiac Output — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCardiacOutput_MCIntent: AppIntent {
    static let title: LocalizedStringResource = "Cardiac Output"
    static let description = IntentDescription(
        "Computes Cardiac Output from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CardiacOutput_MC
    @Parameter(title: "O2 Consump")
    var O2_Consump: Double

    @Parameter(title: "O2 Consump unit")
    var O2_Consump_unit: CalcCardiacOutput_MCO2_Consump_unitOptions

    @Parameter(title: "Arterial O2 Content")
    var Arterial_O2_Content: Double

    @Parameter(title: "Arterial O2 Content unit")
    var Arterial_O2_Content_unit: CalcCardiacOutput_MCArterial_O2_Content_unitOptions

    @Parameter(title: "Venous O2 Content")
    var Venous_O2_Content: Double

    @Parameter(title: "Venous O2 Content unit")
    var Venous_O2_Content_unit: CalcCardiacOutput_MCVenous_O2_Content_unitOptions

    @Parameter(title: "HR (beats/min)")
    var HR: Double

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcCardiacOutput_MCHeight_unitOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcCardiacOutput_MCWeight_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "O2_Consump": String(O2_Consump),
            "O2_Consump_unit": O2_Consump_unit.rawValue,
            "Arterial_O2_Content": String(Arterial_O2_Content),
            "Arterial_O2_Content_unit": Arterial_O2_Content_unit.rawValue,
            "Venous_O2_Content": String(Venous_O2_Content),
            "Venous_O2_Content_unit": Venous_O2_Content_unit.rawValue,
            "HR": String(HR),
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CardiacOutput_MC", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CardiacOutput_MC"))
            await IntentDonations.donateCalculator(specID: "CardiacOutput_MC")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CardiacOutput_MC"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcChildTurPuScoreCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Encephalopathy"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcChildTurPuScoreCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3"),
        .option3: DisplayRepresentation(title: "Option 4"),
        .option4: DisplayRepresentation(title: "Option 5")
    ]
}

enum CalcChildTurPuScoreCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ascites"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcChildTurPuScoreCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcChildTurPuScoreCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bilirubin"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcChildTurPuScoreCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcChildTurPuScoreCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Albumin"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcChildTurPuScoreCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcChildTurPuScoreCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prothrombin Time Prolongation"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcChildTurPuScoreCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Child Pugh Classification for Severity of Liver Disease — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcChildTurPuScoreIntent: AppIntent {
    static let title: LocalizedStringResource = "Child Pugh Classification for Severity of Liver Disease"
    static let description = IntentDescription(
        "Computes Child Pugh Classification for Severity of Liver Disease from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: ChildTurPuScore
    @Parameter(title: "Encephalopathy")
    var cc1: CalcChildTurPuScoreCc1Options

    @Parameter(title: "Ascites")
    var cc2: CalcChildTurPuScoreCc2Options

    @Parameter(title: "Bilirubin")
    var cc3: CalcChildTurPuScoreCc3Options

    @Parameter(title: "Albumin")
    var cc4: CalcChildTurPuScoreCc4Options

    @Parameter(title: "Prothrombin Time Prolongation")
    var cc5: CalcChildTurPuScoreCc5Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "ChildTurPuScore", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "ChildTurPuScore"))
            await IntentDonations.donateCalculator(specID: "ChildTurPuScore")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "ChildTurPuScore"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcCreatinineCl_SIUrine_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Urine Creat unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCreatinineCl_SIUrine_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcCreatinineCl_SISerum_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creat unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCreatinineCl_SISerum_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

enum CalcCreatinineCl_SIDays_Urine_Volume_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Days Urine Volume unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcCreatinineCl_SIDays_Urine_Volume_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "L"),
        .option1: DisplayRepresentation(title: "fL"),
        .option2: DisplayRepresentation(title: "mL")
    ]
}

/// Creatinine Clearance (measured, SI units) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcCreatinineCl_SIIntent: AppIntent {
    static let title: LocalizedStringResource = "Creatinine Clearance (measured, SI units)"
    static let description = IntentDescription(
        "Computes Creatinine Clearance (measured, SI units) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: CreatinineCl_SI
    @Parameter(title: "Urine Creat")
    var Urine_Creat: Double

    @Parameter(title: "Urine Creat unit")
    var Urine_Creat_unit: CalcCreatinineCl_SIUrine_Creat_unitOptions

    @Parameter(title: "Serum Creat")
    var Serum_Creat: Double

    @Parameter(title: "Serum Creat unit")
    var Serum_Creat_unit: CalcCreatinineCl_SISerum_Creat_unitOptions

    @Parameter(title: "Days Urine Volume")
    var Days_Urine_Volume: Double

    @Parameter(title: "Days Urine Volume unit")
    var Days_Urine_Volume_unit: CalcCreatinineCl_SIDays_Urine_Volume_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Urine_Creat": String(Urine_Creat),
            "Urine_Creat_unit": Urine_Creat_unit.rawValue,
            "Serum_Creat": String(Serum_Creat),
            "Serum_Creat_unit": Serum_Creat_unit.rawValue,
            "Days_Urine_Volume": String(Days_Urine_Volume),
            "Days_Urine_Volume_unit": Days_Urine_Volume_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "CreatinineCl_SI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_SI"))
            await IntentDonations.donateCalculator(specID: "CreatinineCl_SI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "CreatinineCl_SI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcDMSelfAssessAgeOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age"

    case option0
    case option1
    case option2
    case option3

    static let caseDisplayRepresentations: [CalcDMSelfAssessAgeOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<40 years"),
        .option1: DisplayRepresentation(title: "40-49 years"),
        .option2: DisplayRepresentation(title: "50-59 years"),
        .option3: DisplayRepresentation(title: "≥60 years")
    ]
}

enum CalcDMSelfAssessSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcDMSelfAssessSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcDMSelfAssessWeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Weight unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcDMSelfAssessWeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "kg"),
        .option1: DisplayRepresentation(title: "lb")
    ]
}

enum CalcDMSelfAssessHeight_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcDMSelfAssessHeight_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "in"),
        .option2: DisplayRepresentation(title: "m")
    ]
}

/// Diabetes Risk Self Assessment — one of the bundled native calculators (Endocrine).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcDMSelfAssessIntent: AppIntent {
    static let title: LocalizedStringResource = "Diabetes Risk Self Assessment"
    static let description = IntentDescription(
        "Computes Diabetes Risk Self Assessment from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: DMSelfAssess
    @Parameter(title: "Age")
    var Age: CalcDMSelfAssessAgeOptions

    @Parameter(title: "Sex")
    var Sex: CalcDMSelfAssessSexOptions

    @Parameter(title: "Weight")
    var Weight: Double

    @Parameter(title: "Weight unit")
    var Weight_unit: CalcDMSelfAssessWeight_unitOptions

    @Parameter(title: "Height")
    var Height: Double

    @Parameter(title: "Height unit")
    var Height_unit: CalcDMSelfAssessHeight_unitOptions

    @Parameter(title: "Checklist — (-1)?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — (1)?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — (1) (2)?")
    var checklist_opt2: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "(-1)" : nil, checklist_opt1 ? "(1)" : nil, checklist_opt2 ? "(1) (2)" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "Age": Age.rawValue,
            "Sex": Sex.rawValue,
            "Weight": String(Weight),
            "Weight_unit": Weight_unit.rawValue,
            "Height": String(Height),
            "Height_unit": Height_unit.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "DMSelfAssess", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "DMSelfAssess"))
            await IntentDonations.donateCalculator(specID: "DMSelfAssess")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "DMSelfAssess"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcEuroSCOREAddCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8

    static let caseDisplayRepresentations: [CalcEuroSCOREAddCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "<60 (0 points)"),
        .option1: DisplayRepresentation(title: "60-64 (1 point)"),
        .option2: DisplayRepresentation(title: "65-69 (2 points)"),
        .option3: DisplayRepresentation(title: "70-74 (3 points)"),
        .option4: DisplayRepresentation(title: "75-79 (4 points)"),
        .option5: DisplayRepresentation(title: "80-84 (5 points)"),
        .option6: DisplayRepresentation(title: "85-89 (6 points)"),
        .option7: DisplayRepresentation(title: "90-94 (7 points)"),
        .option8: DisplayRepresentation(title: "95-100 (8 points)")
    ]
}

enum CalcEuroSCOREAddCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcEuroSCOREAddCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcEuroSCOREAddCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ejection Fraction"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcEuroSCOREAddCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// EuroSCORE for Cardiac Surgery Risk Assessment (additive version) — one of the bundled native calculators (Cardiac & Respiratory).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcEuroSCOREAddIntent: AppIntent {
    static let title: LocalizedStringResource = "EuroSCORE for Cardiac Surgery Risk Assessment (additive version)"
    static let description = IntentDescription(
        "Computes EuroSCORE for Cardiac Surgery Risk Assessment (additive version) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: EuroSCOREAdd
    @Parameter(title: "Age")
    var cc1: CalcEuroSCOREAddCc1Options

    @Parameter(title: "Sex")
    var cc2: CalcEuroSCOREAddCc2Options

    @Parameter(title: "Ejection Fraction")
    var cc3: CalcEuroSCOREAddCc3Options

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc10?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — cc11?")
    var checklist_opt7: Bool

    @Parameter(title: "Checklist — cc12?")
    var checklist_opt8: Bool

    @Parameter(title: "Checklist — cc13?")
    var checklist_opt9: Bool

    @Parameter(title: "Checklist — cc14?")
    var checklist_opt10: Bool

    @Parameter(title: "Checklist — cc15?")
    var checklist_opt11: Bool

    @Parameter(title: "Checklist — cc16?")
    var checklist_opt12: Bool

    @Parameter(title: "Checklist — cc17?")
    var checklist_opt13: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc4" : nil, checklist_opt1 ? "cc5" : nil, checklist_opt2 ? "cc6" : nil, checklist_opt3 ? "cc7" : nil, checklist_opt4 ? "cc8" : nil, checklist_opt5 ? "cc9" : nil, checklist_opt6 ? "cc10" : nil, checklist_opt7 ? "cc11" : nil, checklist_opt8 ? "cc12" : nil, checklist_opt9 ? "cc13" : nil, checklist_opt10 ? "cc14" : nil, checklist_opt11 ? "cc15" : nil, checklist_opt12 ? "cc16" : nil, checklist_opt13 ? "cc17" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "EuroSCOREAdd", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "EuroSCOREAdd"))
            await IntentDonations.donateCalculator(specID: "EuroSCOREAdd")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "EuroSCOREAdd"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFalseNegativeRateSSPPrevalence_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prevalence unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcFalseNegativeRateSSPPrevalence_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcFalseNegativeRateSSPSensitivity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sensitivity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcFalseNegativeRateSSPSensitivity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// False Negative Rate from Sensitivity and Prevalence — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFalseNegativeRateSSPIntent: AppIntent {
    static let title: LocalizedStringResource = "False Negative Rate from Sensitivity and Prevalence"
    static let description = IntentDescription(
        "Computes False Negative Rate from Sensitivity and Prevalence from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: FalseNegativeRateSSP
    @Parameter(title: "Prevalence")
    var Prevalence: Double

    @Parameter(title: "Prevalence unit")
    var Prevalence_unit: CalcFalseNegativeRateSSPPrevalence_unitOptions

    @Parameter(title: "Sensitivity")
    var Sensitivity: Double

    @Parameter(title: "Sensitivity unit")
    var Sensitivity_unit: CalcFalseNegativeRateSSPSensitivity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prevalence": String(Prevalence),
            "Prevalence_unit": Prevalence_unit.rawValue,
            "Sensitivity": String(Sensitivity),
            "Sensitivity_unit": Sensitivity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "FalseNegativeRateSSP", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "FalseNegativeRateSSP"))
            await IntentDonations.donateCalculator(specID: "FalseNegativeRateSSP")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "FalseNegativeRateSSP"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFalsePositiveRateSSPPrevalence_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prevalence unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcFalsePositiveRateSSPPrevalence_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

enum CalcFalsePositiveRateSSPSpecificity_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Specificity unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcFalsePositiveRateSSPSpecificity_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "%"),
        .option1: DisplayRepresentation(title: "fraction"),
        .option2: DisplayRepresentation(title: "ratio")
    ]
}

/// False Positive Rate from Specificity and Prevalence — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFalsePositiveRateSSPIntent: AppIntent {
    static let title: LocalizedStringResource = "False Positive Rate from Specificity and Prevalence"
    static let description = IntentDescription(
        "Computes False Positive Rate from Specificity and Prevalence from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: FalsePositiveRateSSP
    @Parameter(title: "Prevalence")
    var Prevalence: Double

    @Parameter(title: "Prevalence unit")
    var Prevalence_unit: CalcFalsePositiveRateSSPPrevalence_unitOptions

    @Parameter(title: "Specificity")
    var Specificity: Double

    @Parameter(title: "Specificity unit")
    var Specificity_unit: CalcFalsePositiveRateSSPSpecificity_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prevalence": String(Prevalence),
            "Prevalence_unit": Prevalence_unit.rawValue,
            "Specificity": String(Specificity),
            "Specificity_unit": Specificity_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "FalsePositiveRateSSP", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "FalsePositiveRateSSP"))
            await IntentDonations.donateCalculator(specID: "FalsePositiveRateSSP")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "FalsePositiveRateSSP"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFractExcAmylasePlasma_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Plasma Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcFractExcAmylasePlasma_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

enum CalcFractExcAmylaseUrine_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Urine Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcFractExcAmylaseUrine_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "g/dL"),
        .option1: DisplayRepresentation(title: "gm/L"),
        .option2: DisplayRepresentation(title: "gm/dL"),
        .option3: DisplayRepresentation(title: "mcg/dL"),
        .option4: DisplayRepresentation(title: "mg%"),
        .option5: DisplayRepresentation(title: "mg/dL"),
        .option6: DisplayRepresentation(title: "mg/mL"),
        .option7: DisplayRepresentation(title: "ng/mL")
    ]
}

/// Fractional Excretion of Amylase (Amylase to creatinine clearance ratio) — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFractExcAmylaseIntent: AppIntent {
    static let title: LocalizedStringResource = "Fractional Excretion of Amylase (Amylase to creatinine clearance ratio)"
    static let description = IntentDescription(
        "Computes Fractional Excretion of Amylase (Amylase to creatinine clearance ratio) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: FractExcAmylase
    @Parameter(title: "Urine Amylase (u/L)")
    var Urine_Amylase: Double

    @Parameter(title: "Plasma Creat")
    var Plasma_Creat: Double

    @Parameter(title: "Plasma Creat unit")
    var Plasma_Creat_unit: CalcFractExcAmylasePlasma_Creat_unitOptions

    @Parameter(title: "Plasma Amylase (u/L)")
    var Plasma_Amylase: Double

    @Parameter(title: "Urine Creat")
    var Urine_Creat: Double

    @Parameter(title: "Urine Creat unit")
    var Urine_Creat_unit: CalcFractExcAmylaseUrine_Creat_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Urine_Amylase": String(Urine_Amylase),
            "Plasma_Creat": String(Plasma_Creat),
            "Plasma_Creat_unit": Plasma_Creat_unit.rawValue,
            "Plasma_Amylase": String(Plasma_Amylase),
            "Urine_Creat": String(Urine_Creat),
            "Urine_Creat_unit": Urine_Creat_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "FractExcAmylase", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcAmylase"))
            await IntentDonations.donateCalculator(specID: "FractExcAmylase")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcAmylase"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFractExcSodium_SIUrine_Na_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Urine Na unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFractExcSodium_SIUrine_Na_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcFractExcSodium_SISerum_Na_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Na unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFractExcSodium_SISerum_Na_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcFractExcSodium_SIUrine_Cr_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Urine Cr unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFractExcSodium_SIUrine_Cr_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

enum CalcFractExcSodium_SISerum_Cr_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Cr unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcFractExcSodium_SISerum_Cr_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mmol/L")
    ]
}

/// Fractional Excretion of Sodium (SI units) — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFractExcSodium_SIIntent: AppIntent {
    static let title: LocalizedStringResource = "Fractional Excretion of Sodium (SI units)"
    static let description = IntentDescription(
        "Computes Fractional Excretion of Sodium (SI units) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: FractExcSodium_SI
    @Parameter(title: "Urine Na")
    var Urine_Na: Double

    @Parameter(title: "Urine Na unit")
    var Urine_Na_unit: CalcFractExcSodium_SIUrine_Na_unitOptions

    @Parameter(title: "Serum Na")
    var Serum_Na: Double

    @Parameter(title: "Serum Na unit")
    var Serum_Na_unit: CalcFractExcSodium_SISerum_Na_unitOptions

    @Parameter(title: "Urine Cr")
    var Urine_Cr: Double

    @Parameter(title: "Urine Cr unit")
    var Urine_Cr_unit: CalcFractExcSodium_SIUrine_Cr_unitOptions

    @Parameter(title: "Serum Cr")
    var Serum_Cr: Double

    @Parameter(title: "Serum Cr unit")
    var Serum_Cr_unit: CalcFractExcSodium_SISerum_Cr_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Urine_Na": String(Urine_Na),
            "Urine_Na_unit": Urine_Na_unit.rawValue,
            "Serum_Na": String(Serum_Na),
            "Serum_Na_unit": Serum_Na_unit.rawValue,
            "Urine_Cr": String(Urine_Cr),
            "Urine_Cr_unit": Urine_Cr_unit.rawValue,
            "Serum_Cr": String(Serum_Cr),
            "Serum_Cr_unit": Serum_Cr_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "FractExcSodium_SI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcSodium_SI"))
            await IntentDonations.donateCalculator(specID: "FractExcSodium_SI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "FractExcSodium_SI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcFriedewaldTotal_Chol_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Total Chol unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcFriedewaldTotal_Chol_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcFriedewaldHDL_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "HDL unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcFriedewaldHDL_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcFriedewaldTriglyceride_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Triglyceride unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcFriedewaldTriglyceride_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

/// Friedewald Equation for Low Density Lipoprotein (LDL-C) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFriedewaldIntent: AppIntent {
    static let title: LocalizedStringResource = "Friedewald Equation for Low Density Lipoprotein (LDL-C)"
    static let description = IntentDescription(
        "Computes Friedewald Equation for Low Density Lipoprotein (LDL-C) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Friedewald
    @Parameter(title: "Total Chol")
    var Total_Chol: Double

    @Parameter(title: "Total Chol unit")
    var Total_Chol_unit: CalcFriedewaldTotal_Chol_unitOptions

    @Parameter(title: "HDL")
    var HDL: Double

    @Parameter(title: "HDL unit")
    var HDL_unit: CalcFriedewaldHDL_unitOptions

    @Parameter(title: "Triglyceride")
    var Triglyceride: Double

    @Parameter(title: "Triglyceride unit")
    var Triglyceride_unit: CalcFriedewaldTriglyceride_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Total_Chol": String(Total_Chol),
            "Total_Chol_unit": Total_Chol_unit.rawValue,
            "HDL": String(HDL),
            "HDL_unit": HDL_unit.rawValue,
            "Triglyceride": String(Triglyceride),
            "Triglyceride_unit": Triglyceride_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Friedewald", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Friedewald"))
            await IntentDonations.donateCalculator(specID: "Friedewald")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Friedewald"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Friedewald Equation for Low Density Lipoprotein (LDL-C, SI units) — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcFriedewald_SIIntent: AppIntent {
    static let title: LocalizedStringResource = "Friedewald Equation for Low Density Lipoprotein (LDL-C, SI units)"
    static let description = IntentDescription(
        "Computes Friedewald Equation for Low Density Lipoprotein (LDL-C, SI units) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: Friedewald_SI
    @Parameter(title: "Total Chol (mmol/L)")
    var Total_Chol: Double

    @Parameter(title: "HDL (mmol/L)")
    var HDL: Double

    @Parameter(title: "Triglyceride (mmol/L)")
    var Triglyceride: Double

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Total_Chol": String(Total_Chol),
            "HDL": String(HDL),
            "Triglyceride": String(Triglyceride),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "Friedewald_SI", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "Friedewald_SI"))
            await IntentDonations.donateCalculator(specID: "Friedewald_SI")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "Friedewald_SI"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGFR_MDRD_FullSerum_Creat_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Serum Creat unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullSerum_Creat_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcGFR_MDRD_FullAge_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Age unit"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullAge_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mo"),
        .option1: DisplayRepresentation(title: "yr")
    ]
}

enum CalcGFR_MDRD_FullSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcGFR_MDRD_FullRaceOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Race"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullRaceOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Black"),
        .option1: DisplayRepresentation(title: "Non-Black")
    ]
}

enum CalcGFR_MDRD_FullBUN_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "BUN unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullBUN_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

enum CalcGFR_MDRD_FullAlbumin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Albumin unit"

    case option0
    case option1
    case option2
    case option3
    case option4

    static let caseDisplayRepresentations: [CalcGFR_MDRD_FullAlbumin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "gm/L"),
        .option1: DisplayRepresentation(title: "gm/dL"),
        .option2: DisplayRepresentation(title: "mg%"),
        .option3: DisplayRepresentation(title: "mg/dL"),
        .option4: DisplayRepresentation(title: "mg/mL")
    ]
}

/// Glomerular Filtration Rate Estimate by the MDRD Equation — one of the bundled native calculators (Renal).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGFR_MDRD_FullIntent: AppIntent {
    static let title: LocalizedStringResource = "Glomerular Filtration Rate Estimate by the MDRD Equation"
    static let description = IntentDescription(
        "Computes Glomerular Filtration Rate Estimate by the MDRD Equation from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GFR_MDRD_Full
    @Parameter(title: "Serum Creat")
    var Serum_Creat: Double

    @Parameter(title: "Serum Creat unit")
    var Serum_Creat_unit: CalcGFR_MDRD_FullSerum_Creat_unitOptions

    @Parameter(title: "Age")
    var Age: Double

    @Parameter(title: "Age unit")
    var Age_unit: CalcGFR_MDRD_FullAge_unitOptions

    @Parameter(title: "Sex")
    var Sex: CalcGFR_MDRD_FullSexOptions

    @Parameter(title: "Race")
    var Race: CalcGFR_MDRD_FullRaceOptions

    @Parameter(title: "BUN")
    var BUN: Double

    @Parameter(title: "BUN unit")
    var BUN_unit: CalcGFR_MDRD_FullBUN_unitOptions

    @Parameter(title: "Albumin")
    var Albumin: Double

    @Parameter(title: "Albumin unit")
    var Albumin_unit: CalcGFR_MDRD_FullAlbumin_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Serum_Creat": String(Serum_Creat),
            "Serum_Creat_unit": Serum_Creat_unit.rawValue,
            "Age": String(Age),
            "Age_unit": Age_unit.rawValue,
            "Sex": Sex.rawValue,
            "Race": Race.rawValue,
            "BUN": String(BUN),
            "BUN_unit": BUN_unit.rawValue,
            "Albumin": String(Albumin),
            "Albumin_unit": Albumin_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GFR_MDRD_Full", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_MDRD_Full"))
            await IntentDonations.donateCalculator(specID: "GFR_MDRD_Full")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GFR_MDRD_Full"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGIPSSCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Karyotype Classification: *"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcGIPSSCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Genetically Inspired International Prognostic Scoring System (GIPSS) for Primary Myelofibrosis in Adults — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGIPSSIntent: AppIntent {
    static let title: LocalizedStringResource = "Genetically Inspired International Prognostic Scoring System (GIPSS) for Primary Myelofibrosis in Adults"
    static let description = IntentDescription(
        "Computes Genetically Inspired International Prognostic Scoring System (GIPSS) for Primary Myelofibrosis in Adults from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GIPSS
    @Parameter(title: "Karyotype Classification: *")
    var cc1: CalcGIPSSCc1Options

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt3: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc2" : nil, checklist_opt1 ? "cc3" : nil, checklist_opt2 ? "cc4" : nil, checklist_opt3 ? "cc5" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GIPSS", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GIPSS"))
            await IntentDonations.donateCalculator(specID: "GIPSS")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GIPSS"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcGeriatricDepressionCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Are You Basically Satisfied With Your Life?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Have You Dropped Many Of Your Activities And Interests?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel Your Life Is Empty?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Often Get Bored?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc5Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Are You In Good Spirits Most Of The Time?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc5Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc6Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Are You Afraid Something Bad Is Going To Happen To You?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc6Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc7Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel Happy Most Of The Time?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc7Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc8Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Often Feel Helpless?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc8Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc9Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Prefer To Stay Home; Rather Than Going Out And Doing New Things?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc9Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc10Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel You Have More Problems With Memory Than Most?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc10Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc11Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Think It Is Wonderful To Be Alive Now?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc11Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc12Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel Pretty Worthless The Way You Are Now?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc12Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc13Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel Full Of Energy?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc13Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc14Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Feel That Your Situation Is Hopeless?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc14Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

enum CalcGeriatricDepressionCc15Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Do You Think That Most People Are Better Off Than You?"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcGeriatricDepressionCc15Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2")
    ]
}

/// Geriatric Depression Scale — one of the bundled native calculators (Clinical Calculators).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcGeriatricDepressionIntent: AppIntent {
    static let title: LocalizedStringResource = "Geriatric Depression Scale"
    static let description = IntentDescription(
        "Computes Geriatric Depression Scale from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: GeriatricDepression
    @Parameter(title: "Are You Basically Satisfied With Your Life?")
    var cc1: CalcGeriatricDepressionCc1Options

    @Parameter(title: "Have You Dropped Many Of Your Activities And Interests?")
    var cc2: CalcGeriatricDepressionCc2Options

    @Parameter(title: "Do You Feel Your Life Is Empty?")
    var cc3: CalcGeriatricDepressionCc3Options

    @Parameter(title: "Do You Often Get Bored?")
    var cc4: CalcGeriatricDepressionCc4Options

    @Parameter(title: "Are You In Good Spirits Most Of The Time?")
    var cc5: CalcGeriatricDepressionCc5Options

    @Parameter(title: "Are You Afraid Something Bad Is Going To Happen To You?")
    var cc6: CalcGeriatricDepressionCc6Options

    @Parameter(title: "Do You Feel Happy Most Of The Time?")
    var cc7: CalcGeriatricDepressionCc7Options

    @Parameter(title: "Do You Often Feel Helpless?")
    var cc8: CalcGeriatricDepressionCc8Options

    @Parameter(title: "Do You Prefer To Stay Home; Rather Than Going Out And Doing New Things?")
    var cc9: CalcGeriatricDepressionCc9Options

    @Parameter(title: "Do You Feel You Have More Problems With Memory Than Most?")
    var cc10: CalcGeriatricDepressionCc10Options

    @Parameter(title: "Do You Think It Is Wonderful To Be Alive Now?")
    var cc11: CalcGeriatricDepressionCc11Options

    @Parameter(title: "Do You Feel Pretty Worthless The Way You Are Now?")
    var cc12: CalcGeriatricDepressionCc12Options

    @Parameter(title: "Do You Feel Full Of Energy?")
    var cc13: CalcGeriatricDepressionCc13Options

    @Parameter(title: "Do You Feel That Your Situation Is Hopeless?")
    var cc14: CalcGeriatricDepressionCc14Options

    @Parameter(title: "Do You Think That Most People Are Better Off Than You?")
    var cc15: CalcGeriatricDepressionCc15Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
            "cc5": cc5.rawValue,
            "cc6": cc6.rawValue,
            "cc7": cc7.rawValue,
            "cc8": cc8.rawValue,
            "cc9": cc9.rawValue,
            "cc10": cc10.rawValue,
            "cc11": cc11.rawValue,
            "cc12": cc12.rawValue,
            "cc13": cc13.rawValue,
            "cc14": cc14.rawValue,
            "cc15": cc15.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "GeriatricDepression", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "GeriatricDepression"))
            await IntentDonations.donateCalculator(specID: "GeriatricDepression")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "GeriatricDepression"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// HAS-BLED Bleeding Risk Score — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHASBLEDIntent: AppIntent {
    static let title: LocalizedStringResource = "HAS-BLED Bleeding Risk Score"
    static let description = IntentDescription(
        "Computes HAS-BLED Bleeding Risk Score from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HASBLED
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt7: Bool

    @Parameter(title: "Checklist — cc9?")
    var checklist_opt8: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil, checklist_opt7 ? "cc8" : nil, checklist_opt8 ? "cc9" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HASBLED", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HASBLED"))
            await IntentDonations.donateCalculator(specID: "HASBLED")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HASBLED"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcHITCc1Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Thrombocytopenia"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHITCc1Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcHITCc2Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Timing Of Platelet Count Fall"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHITCc2Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcHITCc3Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Thrombosis Or Other Sequelae"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHITCc3Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

enum CalcHITCc4Options: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Other Causes For Thrombocytopenia Present"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHITCc4Options: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Option 1"),
        .option1: DisplayRepresentation(title: "Option 2"),
        .option2: DisplayRepresentation(title: "Option 3")
    ]
}

/// Pretest probability of heparin-induced thrombocytopenia (4-T's score) — one of the bundled native calculators (Statistics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHITIntent: AppIntent {
    static let title: LocalizedStringResource = "Pretest probability of heparin-induced thrombocytopenia (4-T's score)"
    static let description = IntentDescription(
        "Computes Pretest probability of heparin-induced thrombocytopenia (4-T's score) from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HIT
    @Parameter(title: "Thrombocytopenia")
    var cc1: CalcHITCc1Options

    @Parameter(title: "Timing Of Platelet Count Fall")
    var cc2: CalcHITCc2Options

    @Parameter(title: "Thrombosis Or Other Sequelae")
    var cc3: CalcHITCc3Options

    @Parameter(title: "Other Causes For Thrombocytopenia Present")
    var cc4: CalcHITCc4Options

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "cc1": cc1.rawValue,
            "cc2": cc2.rawValue,
            "cc3": cc3.rawValue,
            "cc4": cc4.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HIT", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HIT"))
            await IntentDonations.donateCalculator(specID: "HIT")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HIT"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcHeightPotentialSexOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Sex"

    case option0
    case option1

    static let caseDisplayRepresentations: [CalcHeightPotentialSexOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Female"),
        .option1: DisplayRepresentation(title: "Male")
    ]
}

enum CalcHeightPotentialHeight_Mother_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height of Mother unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcHeightPotentialHeight_Mother_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

enum CalcHeightPotentialHeight_Father_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Height of Father unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7

    static let caseDisplayRepresentations: [CalcHeightPotentialHeight_Father_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "cm"),
        .option1: DisplayRepresentation(title: "ft"),
        .option2: DisplayRepresentation(title: "in"),
        .option3: DisplayRepresentation(title: "micm"),
        .option4: DisplayRepresentation(title: "mm"),
        .option5: DisplayRepresentation(title: "m"),
        .option6: DisplayRepresentation(title: "nm"),
        .option7: DisplayRepresentation(title: "yd")
    ]
}

/// Height Potential: A Child's Target Height Based on Midparental Height — one of the bundled native calculators (Body Metrics).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHeightPotentialIntent: AppIntent {
    static let title: LocalizedStringResource = "Height Potential: A Child's Target Height Based on Midparental Height"
    static let description = IntentDescription(
        "Computes Height Potential: A Child's Target Height Based on Midparental Height from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HeightPotential
    @Parameter(title: "Sex")
    var Sex: CalcHeightPotentialSexOptions

    @Parameter(title: "Height of Mother")
    var Height_Mother: Double

    @Parameter(title: "Height of Mother unit")
    var Height_Mother_unit: CalcHeightPotentialHeight_Mother_unitOptions

    @Parameter(title: "Height of Father")
    var Height_Father: Double

    @Parameter(title: "Height of Father unit")
    var Height_Father_unit: CalcHeightPotentialHeight_Father_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Sex": Sex.rawValue,
            "Height_Mother": String(Height_Mother),
            "Height_Mother_unit": Height_Mother_unit.rawValue,
            "Height_Father": String(Height_Father),
            "Height_Father_unit": Height_Father_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HeightPotential", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HeightPotential"))
            await IntentDonations.donateCalculator(specID: "HeightPotential")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HeightPotential"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcHendersonHasselbachPaCO2_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "PaCO2 unit"

    case option0
    case option1
    case option2
    case option3
    case option4
    case option5
    case option6
    case option7
    case option8
    case option9
    case option10
    case option11
    case option12
    case option13

    static let caseDisplayRepresentations: [CalcHendersonHasselbachPaCO2_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "Pascal"),
        .option1: DisplayRepresentation(title: "atm"),
        .option2: DisplayRepresentation(title: "bar"),
        .option3: DisplayRepresentation(title: "cmH2O"),
        .option4: DisplayRepresentation(title: "cmHg"),
        .option5: DisplayRepresentation(title: "ftH2O"),
        .option6: DisplayRepresentation(title: "gm/sqcm"),
        .option7: DisplayRepresentation(title: "inH2O"),
        .option8: DisplayRepresentation(title: "inHg"),
        .option9: DisplayRepresentation(title: "kPa"),
        .option10: DisplayRepresentation(title: "mbar"),
        .option11: DisplayRepresentation(title: "mmHg"),
        .option12: DisplayRepresentation(title: "psi"),
        .option13: DisplayRepresentation(title: "torr")
    ]
}

/// Henderson-Hasselbach Equation — one of the bundled native calculators (Electrolytes & Acid-Base).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHendersonHasselbachIntent: AppIntent {
    static let title: LocalizedStringResource = "Henderson-Hasselbach Equation"
    static let description = IntentDescription(
        "Computes Henderson-Hasselbach Equation from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HendersonHasselbach
    @Parameter(title: "HCO3 (mEq/L)")
    var HCO3: Double

    @Parameter(title: "PaCO2")
    var PaCO2: Double

    @Parameter(title: "PaCO2 unit")
    var PaCO2_unit: CalcHendersonHasselbachPaCO2_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "HCO3": String(HCO3),
            "PaCO2": String(PaCO2),
            "PaCO2_unit": PaCO2_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HendersonHasselbach", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HendersonHasselbach"))
            await IntentDonations.donateCalculator(specID: "HendersonHasselbach")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HendersonHasselbach"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}


enum CalcHepatitisCriteriaProthrombin_Time_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Prothrombin Time unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHepatitisCriteriaProthrombin_Time_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "hr"),
        .option1: DisplayRepresentation(title: "min"),
        .option2: DisplayRepresentation(title: "sec")
    ]
}

enum CalcHepatitisCriteriaControl_Prothrombin_Time_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Control Prothrombin Time unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHepatitisCriteriaControl_Prothrombin_Time_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "hr"),
        .option1: DisplayRepresentation(title: "min"),
        .option2: DisplayRepresentation(title: "sec")
    ]
}

enum CalcHepatitisCriteriaBilirubin_unitOptions: String, AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Bilirubin unit"

    case option0
    case option1
    case option2

    static let caseDisplayRepresentations: [CalcHepatitisCriteriaBilirubin_unitOptions: DisplayRepresentation] = [
        .option0: DisplayRepresentation(title: "mcmol/L"),
        .option1: DisplayRepresentation(title: "mg%"),
        .option2: DisplayRepresentation(title: "mg/dL")
    ]
}

/// Hepatitis Discriminant Function for Corticosteroid Therapy in Alcoholic Hepatitis — one of the bundled native calculators (Hepatology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcHepatitisCriteriaIntent: AppIntent {
    static let title: LocalizedStringResource = "Hepatitis Discriminant Function for Corticosteroid Therapy in Alcoholic Hepatitis"
    static let description = IntentDescription(
        "Computes Hepatitis Discriminant Function for Corticosteroid Therapy in Alcoholic Hepatitis from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: HepatitisCriteria
    @Parameter(title: "Prothrombin Time")
    var Prothrombin_Time: Double

    @Parameter(title: "Prothrombin Time unit")
    var Prothrombin_Time_unit: CalcHepatitisCriteriaProthrombin_Time_unitOptions

    @Parameter(title: "Control Prothrombin Time")
    var Control_Prothrombin_Time: Double

    @Parameter(title: "Control Prothrombin Time unit")
    var Control_Prothrombin_Time_unit: CalcHepatitisCriteriaControl_Prothrombin_Time_unitOptions

    @Parameter(title: "Bilirubin")
    var Bilirubin: Double

    @Parameter(title: "Bilirubin unit")
    var Bilirubin_unit: CalcHepatitisCriteriaBilirubin_unitOptions

    func perform() async throws -> some IntentResult {
        let inputs: [String: String] = [
            "Prothrombin_Time": String(Prothrombin_Time),
            "Prothrombin_Time_unit": Prothrombin_Time_unit.rawValue,
            "Control_Prothrombin_Time": String(Control_Prothrombin_Time),
            "Control_Prothrombin_Time_unit": Control_Prothrombin_Time_unit.rawValue,
            "Bilirubin": String(Bilirubin),
            "Bilirubin_unit": Bilirubin_unit.rawValue,
        ]
        let outcome = CalculatorIntentEngine.run(specID: "HepatitisCriteria", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "HepatitisCriteria"))
            await IntentDonations.donateCalculator(specID: "HepatitisCriteria")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "HepatitisCriteria"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}



/// Intracranial Bleeding Risk from Thrombolytic Therapy of MI — one of the bundled native calculators (Hematology).
/// Generated from the catalog; edit the spec (and regenerate), not this file.
struct CalcIntracranialBleedingRiskThrombolyticsIntent: AppIntent {
    static let title: LocalizedStringResource = "Intracranial Bleeding Risk from Thrombolytic Therapy of MI"
    static let description = IntentDescription(
        "Computes Intracranial Bleeding Risk from Thrombolytic Therapy of MI from your inputs and opens the result in Nurse Vault."
    )
    static let openAppWhenRun = true

    // catalog-id: IntracranialBleedingRiskThrombolytics
    @Parameter(title: "Checklist — cc1?")
    var checklist_opt0: Bool

    @Parameter(title: "Checklist — cc2?")
    var checklist_opt1: Bool

    @Parameter(title: "Checklist — cc3?")
    var checklist_opt2: Bool

    @Parameter(title: "Checklist — cc4?")
    var checklist_opt3: Bool

    @Parameter(title: "Checklist — cc5?")
    var checklist_opt4: Bool

    @Parameter(title: "Checklist — cc6?")
    var checklist_opt5: Bool

    @Parameter(title: "Checklist — cc7?")
    var checklist_opt6: Bool

    @Parameter(title: "Checklist — cc8?")
    var checklist_opt7: Bool

    func perform() async throws -> some IntentResult {
        let checklist_selected = [checklist_opt0 ? "cc1" : nil, checklist_opt1 ? "cc2" : nil, checklist_opt2 ? "cc3" : nil, checklist_opt3 ? "cc4" : nil, checklist_opt4 ? "cc5" : nil, checklist_opt5 ? "cc6" : nil, checklist_opt6 ? "cc7" : nil, checklist_opt7 ? "cc8" : nil].compactMap { $0 }
        let inputs: [String: String] = [
            "checklist": checklist_selected.joined(separator: ","),
        ]
        let outcome = CalculatorIntentEngine.run(specID: "IntracranialBleedingRiskThrombolytics", inputs: inputs)
        switch outcome {
        case .success:
            // Open the detail view behind the dialog so the values render
            // under the in-app verify-per-protocol disclaimer, and donate
            // the open-calculator shortcut (once per launch).
            await AppRouter.shared.enqueue(.calculator(specID: "IntracranialBleedingRiskThrombolytics"))
            await IntentDonations.donateCalculator(specID: "IntracranialBleedingRiskThrombolytics")
        case .invalidInputs:
            // Land on the calculator form so the user can fix the values
            // the dialog just named (no donation: nothing computed yet).
            await AppRouter.shared.enqueue(.calculator(specID: "IntracranialBleedingRiskThrombolytics"))
        case .unknownSpec:
            break
        }
        return .result(dialog: IntentDialog(
            "\(CalculatorIntentEngine.dialogText(for: outcome))"
        ))
    }
}
