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
