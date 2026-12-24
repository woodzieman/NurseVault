import XCTest
@testable import NurseVaultCore

/// Fixtures mirror the real bundled formats: Elsevier/Merck full text with a
/// NURSING QUICK-REFERENCE SUMMARY, Davis's Drug Guide (19th and 16th ed.)
/// scans with no summary block, and malformed input.
final class DrugInfoParserTests: XCTestCase {

    private let merckFixture = """
        === Abacavir — Drug Information (Merck Manual Professional) ===
        Source: https://www.merckmanuals.com/professional/drug-names-generic-and-brand
        Retrieved: 2026-09-25
        NURSING QUICK-REFERENCE SUMMARY
        Auto-generated on 2026-09-25 from the prescribing information in this file; full details follow below.

        Drug Class: A nucleoside reverse transcriptase inhibitor (NRTI).

        Routes: oral; Common adult doses: 600 mg/day PO.

        Common Side Effects (excluding routine GI upset): pancreatitis, lactic acidosis, rash.

        In an Overdose: No overdose/antidote information is listed in this file.

        Key Nursing Considerations: Screen for HLA-B*5701 before initiating treatment.

        ABACAVIR

        Brand Names
        Indication Specific Dosing
        Contraindications And Precautions
        Description
        Mechanism Of Action
        Drug Information Provided by Elsevier
        This information reflects approved US FDA prescribing information.

        Brand Names

        Ziagen, Ziagen Solution

        Mechanism Of Action

        Inhibits HIV-1 reverse transcriptase, terminating viral DNA growth.
        """

    private let davis16Fixture = """
        === Updated with Davis's Drug Guide for Nurses (16th ed.) ===

        Norvasc
        Classification
        Therapeutic: antihypertensives
        Pharmacologic: calcium channel blockers
        Indications
        Alone or with other agents in the management of hypertension.
        Action
        Blocks calcium entry into vascular smooth muscle. Therapeutic Effects: Decreased blood pressure.
        Pharmacokinetics
        Absorption: Well absorbed following oral administration.
        Half-life: 30-50 hr.
        Contraindications/Precautions
        Contraindicated in: Hypersensitivity.
        Adverse Reactions/Side Effects
        CV: hypotension, peripheral edema. CNS: headache, dizziness.
        Interactions
        Drug-Drug: Grapefruit juice may increase blood levels.
        Route/Dosage
        PO (Adults): 2.5-10 mg once daily.
        Availability (generic available)
        Tablets: 2.5 mg, 5 mg, 10 mg.
        NURSING IMPLICATIONS
        Assessment
        \u{2022} Assess BP and pedal edema before and during therapy.
        Patient/Family Teaching
        \u{2022} Take at the same time daily.
        Evaluation/Desired Outcomes
        \u{2022} Blood pressure within acceptable range.
        """

    private let davis19Fixture = """
        === Updated with Davis's Drug Guide for Nurses (19th ed.) ===

        Classification

        Therapeutic: opioid analgesics
        Pharmacologic: opioid agonists

        Indications
        Mild to moderate pain.

        Action
        Binds to opiate receptors in the CNS. Therapeutic Effects: Decreased severity of pain.

        Route/Dosage
        PO (Adults): 15-30 mg every 4 hr as needed.

        NURSING IMPLICATIONS
        Assessment
        \u{2022} Assess pain and respiratory rate before administration.
        """

    func testMerckSummaryAndSections() {
        let parsed = DrugInfoParser.parse(merckFixture)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        XCTAssertTrue(byKey["Class"]?.contains("reverse transcriptase") ?? false)
        XCTAssertTrue(byKey["Routes"]?.contains("oral") ?? false)
        XCTAssertTrue(byKey["Side Effects"]?.contains("pancreatitis") ?? false)
        XCTAssertTrue(byKey["Overdose"]?.contains("No overdose") ?? false)
        XCTAssertTrue(byKey["Nursing"]?.contains("HLA-B") ?? false)
        let titles = parsed.sections.map(\.title)
        XCTAssertEqual(titles.filter { $0 == "Brand Names" }.count, 1, "TOC entry and body header must merge")
        XCTAssertTrue(titles.contains("Mechanism of Action"))
        XCTAssertFalse(parsed.sections.flatMap(\.content).joined().contains("Provided by Elsevier"))
    }

    func testDavis16SynthesizesSummaryAndRecognizesAllSections() {
        let parsed = DrugInfoParser.parse(davis16Fixture)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        XCTAssertTrue(byKey["Class"]?.contains("antihypertensives") ?? false)
        XCTAssertTrue(byKey["Class"]?.contains("calcium channel blockers") ?? false)
        XCTAssertTrue(byKey["Routes"]?.contains("PO (Adults)") ?? false)
        XCTAssertTrue(byKey["Side Effects"]?.contains("hypotension") ?? false)
        XCTAssertTrue(byKey["Nursing"]?.contains("Assess BP") ?? false, "sub-header Assessment must be skipped")
        let titles = parsed.sections.map(\.title)
        for expected in ["Classification", "Indications", "Action", "Pharmacokinetics",
                         "Contraindications and Precautions", "Adverse Reactions",
                         "Interactions", "Route/Dosage", "Availability",
                         "Nursing Implications", "Evaluation / Desired Outcomes"] {
            XCTAssertTrue(titles.contains(expected), "missing section: \(expected)")
        }
    }

    func testDavis19HeaderAlsoSynthesizesSummary() {
        let parsed = DrugInfoParser.parse(davis19Fixture)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        XCTAssertTrue(byKey["Class"]?.contains("opioid analgesics") ?? false)
        XCTAssertTrue(byKey["Routes"]?.contains("PO (Adults)") ?? false)
        XCTAssertTrue(parsed.sections.map(\.title).contains("Nursing Implications"))
    }

    func testMalformedInputProducesEmptyParseWithoutCrashing() {
        XCTAssertTrue(DrugInfoParser.parse("").sections.isEmpty)
        XCTAssertTrue(DrugInfoParser.parse("").summary.isEmpty)
        let junk = DrugInfoParser.parse("hello\nworld\nnot a monograph")
        XCTAssertTrue(junk.sections.isEmpty)
        XCTAssertTrue(junk.summary.isEmpty)
    }

    func testLowercaseDavisHeadersInMerckFileDoNotCreateDavisSections() {
        // The Davis branch is gated on the Davis markers; a Merck file
        // that merely mentions a lowercase header word must not sprout
        // Davis sections.
        let text = merckFixture + "\nindications\nNot a real section header.\n"
        let parsed = DrugInfoParser.parse(text)
        XCTAssertFalse(parsed.sections.map(\.title).contains("Indications"))
    }

    func testDavisDrugGuideTitleMarkerAloneDetectsDavis() {
        // Regression: ~77 Davis scans carry the "Davis's Drug Guide" title
        // but NOT the "Updated with Davis" stamp. Detection must key on the
        // title too, or their NURSING IMPLICATIONS / Classification sections
        // fall through to the Merck parser and are lost.
        let text = """
            === Test Drug — Davis's Drug Guide for Nurses (19th ed.) ===
            Source: Davis's Drug Guide Extracted Text

            Classification
            Therapeutic: test agents
            Pharmacologic: test class

            NURSING IMPLICATIONS
            Assessment
            \u{2022} Monitor vital signs before and during therapy.
            """
        let parsed = DrugInfoParser.parse(text)
        let titles = parsed.sections.map(\.title)
        // The Davis branch ran: Classification and Nursing Implications parsed.
        XCTAssertTrue(titles.contains("Classification"), "title marker must trigger Davis parsing: \(titles)")
        XCTAssertTrue(titles.contains("Nursing Implications"), "NURSING IMPLICATIONS must parse: \(titles)")
        // And the nursing content is surfaced for the top-of-card feature.
        let nursing = parsed.sections.first { $0.title == "Nursing Implications" }
        XCTAssertTrue(nursing?.content.contains("Monitor vital signs") ?? false)
    }
}

extension DrugInfoParserTests {
    func testDavisSectionOrderIsPreservedAsWritten() {
        // Sections display in document order, not canonical-table order.
        let text = """
            === Updated with Davis's Drug Guide for Nurses (16th ed.) ===

            Pharmacokinetics
            Half-life: 5 hr.
            Classification
            Therapeutic: test agents
            Action
            Does things. Therapeutic Effects: Things done.
            """
        let titles = DrugInfoParser.parse(text).sections.map(\.title)
        XCTAssertEqual(Array(titles.prefix(3)), ["Pharmacokinetics", "Classification", "Action"])
    }
}

extension DrugInfoParserTests {
    /// Regression: Davis synthesis used to cap summary values at 250/300
    /// characters and cut mid-sentence with an ellipsis, which truncated
    /// nursing bullets and dosing lines. Values must now survive intact;
    /// only a pathological run with no sentence ends may be cut, and then
    /// at a sentence boundary.
    func testLongDavisNursingBulletSurvivesIntact() {
        let bullet = "\u{2022} Monitor renal function, electrolytes, and blood pressure closely throughout therapy because acute kidney injury and hypertension have been reported; adjust the dose accordingly, and instruct the patient to report decreased urine output, swelling, or shortness of breath immediately. Reassess blood pressure at each visit and educate the patient about the signs of fluid overload."
        XCTAssertGreaterThan(bullet.count, 300, "fixture must exceed the old 300-char cap")
        let text = """
            === Updated with Davis's Drug Guide for Nurses (16th ed.) ===

            Test Drug
            Classification
            Therapeutic: test agents

            NURSING IMPLICATIONS
            Assessment
            \(bullet)
            """
        let parsed = DrugInfoParser.parse(text)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        let nursing = byKey["Nursing"] ?? ""
        XCTAssertFalse(nursing.contains("\u{2026}"), "complete bullet must not be ellipsized: \(nursing.suffix(40))")
        XCTAssertTrue(nursing.hasSuffix("overload."), "bullet tail must survive: \(nursing.suffix(40))")
    }

    func testOversizedDavisValueCutsAtSentenceBoundary() {
        // 100 sentences ≈ 3000 chars: beyond the 2000-char safety valve,
        // so the cut must land on a sentence end without an ellipsis.
        let bullet = String(repeating: "Assess the patient carefully. ", count: 100)
        let text = """
            === Updated with Davis's Drug Guide for Nurses (16th ed.) ===

            Test Drug
            NURSING IMPLICATIONS
            Assessment
            \(bullet)
            """
        let parsed = DrugInfoParser.parse(text)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        let nursing = byKey["Nursing"] ?? ""
        XCTAssertLessThanOrEqual(nursing.count, 2000)
        XCTAssertFalse(nursing.contains("\u{2026}"), "sentence-boundary cut needs no ellipsis")
        XCTAssertTrue(nursing.hasSuffix("."), "cut must land on a sentence end: \(nursing.suffix(20))")
    }

    func testRunWithoutSentenceEndsFallsBackToEllipsis() {
        // Last resort only: a 2500-char run with no sentence end at all.
        let bullet = String(repeating: "word ", count: 500)
        let text = """
            === Updated with Davis's Drug Guide for Nurses (16th ed.) ===

            Test Drug
            NURSING IMPLICATIONS
            Assessment
            \(bullet)
            """
        let parsed = DrugInfoParser.parse(text)
        let byKey = Dictionary(uniqueKeysWithValues: parsed.summary.map { ($0.key, $0.value) })
        let nursing = byKey["Nursing"] ?? ""
        XCTAssertTrue(nursing.hasSuffix("\u{2026}"), "no sentence end in window: hard cut must be marked")
        XCTAssertEqual(nursing.count, 2001)
    }
}
