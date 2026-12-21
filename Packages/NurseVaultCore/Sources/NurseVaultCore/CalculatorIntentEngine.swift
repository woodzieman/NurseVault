import Foundation

// MARK: - Voice/Shortcuts calculator execution (plan §A-R2)
//
// The generated `Calc*Intent` shells (Sources/iOS/Intents/Generated/) are
// thin by design: map @Parameters to a [String: String] input dictionary,
// call this engine, format the outcome. All decision logic — spec
// resolution, missing/invalid input detection, result text — lives here so
// it is unit-tested without App Intents or a device (workstream invariant 1
// in SIRI_INTEGRATION_TODO.md).
//
// SAFETY: result values (the `rows` in `.success`) are for the in-app
// detail view ONLY. `dialogText` — the text Siri may speak aloud — is
// navigational: it names the calculator and says the results are shown in
// the app, and never contains a computed value. Every successful dialog
// ends with the verify-per-protocol line. (Spoken-result policy, decided
// 2026-12-20: values in dialogs were plan-accepted for on-screen rendering,
// but an IntentDialog can be spoken, so the safer posture wins.)

/// One rendered result line (label + pre-formatted value).
public struct CalculationOutputRow: Hashable, Sendable {
    public let label: String
    public let value: String

    public init(label: String, value: String) {
        self.label = label
        self.value = value
    }
}

/// What `CalculatorIntentEngine.run` decided.
public enum CalculatorIntentOutcome: Hashable, Sendable {
    /// The spec computed successfully.
    case success(specID: String, title: String, rows: [CalculationOutputRow])
    /// compute() returned nil — an input is missing/unparseable or outside
    /// the spec's acceptable range. `missingFields` are display labels so
    /// Siri can re-prompt for exactly what it needs.
    case invalidInputs(specID: String, title: String, missingFields: [String])
    /// No catalog spec carries this id (renamed/removed calculator).
    case unknownSpec(specID: String)
}

public enum CalculatorIntentEngine {

    /// The line every successful result dialog ends with — the safety
    /// posture of the whole intent layer (values render; clinicians verify).
    public static let verifyLine = "Verify against your institution's protocol."

    private static let specByID: [String: WatchCalculatorSpec] = {
        Dictionary(uniqueKeysWithValues: WatchCalculatorCatalog.all.map { ($0.id, $0) })
    }()

    /// Resolve `specID` in the native catalog and compute `inputs` — field
    /// id → raw value, exactly what the calculator UI passes: choice =
    /// option string, multiChoice = comma-joined selected options, number =
    /// decimal string.
    public static func run(specID: String, inputs: [String: String]) -> CalculatorIntentOutcome {
        guard let spec = specByID[specID] else {
            return .unknownSpec(specID: specID)
        }
        guard let rows = spec.compute(inputs) else {
            return .invalidInputs(specID: spec.id, title: spec.title,
                                  missingFields: missingFieldLabels(spec: spec, inputs: inputs))
        }
        return .success(specID: spec.id, title: spec.title,
                        rows: rows.map { CalculationOutputRow(label: $0.label, value: $0.value) })
    }

    /// Dialog text for an outcome — the only text Siri may speak, so it is
    /// navigational and value-free. Success says the calculator is opening
    /// and the results render in-app under the verify line; failure names
    /// what is missing/invalid or explains the unknown calculator.
    public static func dialogText(for outcome: CalculatorIntentOutcome) -> String {
        switch outcome {
        case .success(_, let title, _):
            return "Opening \(title) in Nurse Vault — the results are shown in the app.\n\n\(verifyLine)"
        case .invalidInputs(_, let title, let missingFields):
            let list = missingFields.joined(separator: ", ")
            return "I couldn't calculate \(title) — missing or invalid: \(list). "
                + "Opening \(title) in Nurse Vault to enter the values."
        case .unknownSpec(let specID):
            return "I don't know the calculator '\(specID)' — it may have been renamed. "
                + "Open the calculator list in Nurse Vault."
        }
    }

    /// Field display labels whose values are missing or fail the spec's own
    /// parsing contract. Only consulted when compute() returned nil — a
    /// legitimately empty multiChoice (no risk factors) still computes fine.
    private static func missingFieldLabels(spec: WatchCalculatorSpec,
                                           inputs: [String: String]) -> [String] {
        var missing: [String] = []
        for field in spec.fields {
            let raw = inputs[field.id]?.trimmingCharacters(in: .whitespaces) ?? ""
            switch field.kind {
            case .number:
                // Mirror calcNumber's contract: finite decimal or missing.
                let cleaned = raw.replacingOccurrences(of: " ", with: "")
                if let value = Double(cleaned), value.isFinite {
                    continue
                }
                missing.append(field.label)
            case .choice, .multiChoice:
                if raw.isEmpty { missing.append(field.label) }
            }
        }
        // compute() can also fail on present-but-out-of-range inputs
        // (negative weights, …) — then name every field rather than claim a
        // specific one is missing.
        return missing.isEmpty ? spec.fields.map(\.label) : missing
    }
}
