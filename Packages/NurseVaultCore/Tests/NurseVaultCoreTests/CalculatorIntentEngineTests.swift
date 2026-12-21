import XCTest
@testable import NurseVaultCore

/// CalculatorIntentEngine is the decision layer behind every generated
/// Calc*Intent (plan §A-R2 / §A-R4): the App Intents shells are thin, so
/// these tests cover the exact/fuzzy/invalid matrix the intents rely on.
/// Values are hand-computed from the specs' own formulaNote — a wrong
/// expectation here would be a clinical error, not a cosmetic one.
final class CalculatorIntentEngineTests: XCTestCase {

    func testSuccessRowsCarryValuesButDialogIsNavigationalOnly() {
        // Anion Gap: 140 - (102 + 24) = 14.0 (matches WatchCalculatorTests).
        // The rows carry the computed values for the in-app detail view;
        // the dialog Siri may speak must NOT — it only opens the app.
        let outcome = CalculatorIntentEngine.run(
            specID: "AnionGap",
            inputs: ["na": "140", "cl": "102", "hco3": "24"])
        guard case .success(let specID, let title, let rows) = outcome else {
            return XCTFail("expected success, got \(outcome)")
        }
        XCTAssertEqual(specID, "AnionGap")
        XCTAssertEqual(title, "Anion Gap")
        XCTAssertEqual(rows.first?.value, "14.0 mmol/L")

        let text = CalculatorIntentEngine.dialogText(for: outcome)
        XCTAssertFalse(text.contains("14.0"), "a success dialog never speaks a computed value")
        XCTAssertTrue(text.contains("Anion Gap"))
        XCTAssertTrue(text.contains("Opening"))
        XCTAssertTrue(text.hasSuffix(CalculatorIntentEngine.verifyLine),
                      "every successful dialog ends with the verify-per-protocol line")
    }

    func testMissingInputsReportFieldLabelsNotIds() {
        let outcome = CalculatorIntentEngine.run(specID: "AnionGap", inputs: ["na": "140"])
        guard case .invalidInputs(_, _, let missing) = outcome else {
            return XCTFail("expected invalidInputs, got \(outcome)")
        }
        // Display labels, in field order — Siri re-prompts with these.
        XCTAssertEqual(missing, ["Chloride", "Bicarbonate"])

        let text = CalculatorIntentEngine.dialogText(for: outcome)
        XCTAssertTrue(text.contains("Chloride"))
        XCTAssertFalse(text.contains("14.0"), "a failure dialog never shows values")
    }

    func testUnparseableNumbersCountAsMissing() {
        let outcome = CalculatorIntentEngine.run(
            specID: "AnionGap",
            inputs: ["na": "140", "cl": "abc", "hco3": "24"])
        guard case .invalidInputs(_, _, let missing) = outcome else {
            return XCTFail("expected invalidInputs, got \(outcome)")
        }
        XCTAssertEqual(missing, ["Chloride"])
    }

    func testInfiniteNumbersCountAsMissing() {
        // calcNumber rejects "inf"/"nan" spellings; the engine's preview of
        // that contract must agree or the dialog would blame the wrong field.
        let outcome = CalculatorIntentEngine.run(
            specID: "AnionGap",
            inputs: ["na": "140", "cl": "inf", "hco3": "24"])
        guard case .invalidInputs(_, _, let missing) = outcome else {
            return XCTFail("expected invalidInputs, got \(outcome)")
        }
        XCTAssertEqual(missing, ["Chloride"])
    }

    func testUnknownSpec() {
        let outcome = CalculatorIntentEngine.run(specID: "NotACalculator", inputs: [:])
        XCTAssertEqual(outcome, .unknownSpec(specID: "NotACalculator"))
        XCTAssertFalse(CalculatorIntentEngine.dialogText(for: outcome).isEmpty)
    }

    func testMultiChoiceJoinsSelectedOptions() {
        // CHA2DS2-VASc: CHF(+1) + stroke/TIA(+2) + age ≥75(+2) + female(+1) = 6.
        let outcome = CalculatorIntentEngine.run(
            specID: "AtrialFibCHADSVASc",
            inputs: [
                "chf": "Present", "hypertension": "", "diabetes": "",
                "stroke": "Present", "vascular": "",
                "age": "≥75", "sex": "Female",
            ])
        guard case .success(_, _, let rows) = outcome else {
            return XCTFail("expected success, got \(outcome)")
        }
        XCTAssertEqual(rows.first?.label, "CHA2DS2-VASc score")
        XCTAssertEqual(rows.first?.value, "6")
    }

    func testEmptyMultiChoiceIsNotBlamedWhenComputeSucceeds() {
        // A zero-risk-factor CHA2DS2-VASc (all toggles off) is a legitimate
        // answer, not missing input: compute succeeds and the engine reports
        // the score instead of demanding values.
        let outcome = CalculatorIntentEngine.run(
            specID: "AtrialFibCHADSVASc",
            inputs: [
                "chf": "", "hypertension": "", "diabetes": "",
                "stroke": "", "vascular": "",
                "age": "<65", "sex": "Male",
            ])
        guard case .success(_, _, let rows) = outcome else {
            return XCTFail("expected success, got \(outcome)")
        }
        XCTAssertEqual(rows.first?.value, "0")
    }

    func testChoiceRawValuePassesThrough() {
        // MELD computes with either dialysis answer; the raw option string is
        // exactly what the spec's compute expects (no display-name drift).
        for answer in ["No", "Yes"] {
            let outcome = CalculatorIntentEngine.run(
                specID: "MELD",
                inputs: ["bili": "2.0", "inr": "1.5", "cr": "1.0", "dialysis": answer])
            guard case .success(let specID, _, let rows) = outcome else {
                return XCTFail("expected success for dialysis=\(answer), got \(outcome)")
            }
            XCTAssertEqual(specID, "MELD")
            XCTAssertFalse(rows.isEmpty)
        }
    }

    func testEveryCatalogSpecIsResolvableByID() {
        // Guards the engine's lookup table against catalog drift: whatever
        // ids the catalog carries, run() resolves them (inputs may still be
        // invalid, but never unknownSpec).
        for spec in WatchCalculatorCatalog.all {
            let outcome = CalculatorIntentEngine.run(specID: spec.id, inputs: [:])
            if case .unknownSpec = outcome {
                XCTFail("catalog spec '\(spec.id)' is not resolvable by the engine")
            }
        }
    }
}
