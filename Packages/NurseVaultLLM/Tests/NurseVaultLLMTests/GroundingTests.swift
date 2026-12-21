import Testing
@testable import NurseVaultLLM

// Synthetic monograph-style fixtures mirroring the shape DrugLibrary produces
// (parsed sections with canonical titles), kept small and deterministic.

enum Fixtures {
    static let digoxin = ReferenceDocument(
        id: "Digoxin and Digitek",
        title: "Digoxin and Digitek",
        alternateNames: ["Lanoxicaps", "Digitek", "Lanoxin"],
        sections: [
            ReferenceSection(title: nil, text: """
            Drug Class: Cardiotonic. Routes: Oral, IV. Common Side Effects: Nausea, \
            vomiting, anorexia. In an Overdose: nausea, vomiting, arrhythmias, hyperkalemia. \
            Key Nursing Considerations: check apical pulse before each dose.
            """),
            ReferenceSection(title: "Dosage and Administration", text: """
            Digoxin 0.125 to 0.25 mg orally once daily for atrial fibrillation rate control. \
            Renal impairment requires dose reduction or extended dosing intervals; monitor \
            serum creatinine and potassium. Hold the dose and notify the prescriber if the \
            apical pulse is below 60 beats/min in adults. Do not crush extended-release capsules.
            """),
            ReferenceSection(title: "Interactions", text: """
            Amiodarone, verapamil, and quinidine raise serum digoxin concentrations and \
            increase toxicity risk. Antacids and cholestyramine reduce digoxin absorption. \
            Loop diuretics cause hypokalemia which potentiates digoxin toxicity.
            """),
            ReferenceSection(title: "Adverse Reactions", text: """
            Nausea, vomiting, anorexia, diarrhea. Visual disturbances including yellow-green \
            halos. Arrhythmias and heart block may indicate digoxin toxicity. Serious \
            toxicity requires discontinuation and cardiac monitoring.
            """)
        ]
    )

    static let warfarin = ReferenceDocument(
        id: "Warfarin and Coumadin",
        title: "Warfarin and Coumadin",
        alternateNames: ["Coumadin", "Jantoven"],
        sections: [
            ReferenceSection(title: nil, text: """
            Drug Class: Anticoagulant. Routes: Oral. Common Side Effects: Bleeding. \
            In an Overdose: hemorrhage; administer vitamin K. Key Nursing Considerations: \
            monitor INR regularly.
            """),
            ReferenceSection(title: "Dosage and Administration", text: """
            Warfarin dosing is guided by INR targets, typically 2 to 3 for atrial fibrillation. \
            Start at 5 mg orally once daily and adjust based on weekly INR monitoring.
            """),
            ReferenceSection(title: "Interactions", text: """
            Many drugs alter warfarin effect; NSAIDs increase bleeding risk. Amiodarone \
            potentiates anticoagulation and requires dose reduction of warfarin.
            """),
            ReferenceSection(title: "Adverse Reactions", text: """
            Bleeding including hematuria, ecchymoses, and rare hemorrhagic stroke. \
            Skin necrosis early in therapy. Monitor for signs of hemorrhage.
            """)
        ]
    )

    static let insulin = ReferenceDocument(
        id: "Insulin Glargine and Lantus",
        title: "Insulin Glargine and Lantus",
        alternateNames: ["Lantus"],
        sections: [
            ReferenceSection(title: nil, text: """
            Drug Class: Long-acting insulin. Routes: Subcutaneous. Key Nursing Considerations: \
            pump training and site rotation are required for patients on continuous therapy.
            """),
            ReferenceSection(title: "Administration", text: """
            Inject subcutaneously at the same time each day; do not mix with other insulins \
            in a syringe. Rotate injection sites to prevent lipodystrophy.
            """)
        ]
    )

    static let all = [digoxin, warfarin, insulin]
}

// MARK: - Tokenization

@Suite("Query tokenization")
struct TokenizerTests {
    @Test("Stopwords are dropped and content tokens kept")
    func stopwordFiltering() {
        let tokens = QueryTokens.tokenize("What is the maximum dose of digoxin for a patient?")
        #expect(tokens.contains("digoxin"))
        #expect(tokens.contains("maximum"))
        #expect(tokens.contains("dose"))
        #expect(!tokens.contains("what"))
        #expect(!tokens.contains("the"))
        #expect(!tokens.contains("is"))
        #expect(!tokens.contains("of"))
        #expect(!tokens.contains("for"))
    }

    @Test("Folding ignores case and diacritics")
    func folding() {
        let tokens = QueryTokens.tokenize("DIGOXIN café au lait")
        #expect(tokens.contains("digoxin"))
        #expect(tokens.contains("cafe"))
    }
}

// MARK: - Ranking

@Suite("Section ranking")
struct RankerTests {
    @Test("Dosage query ranks the dosage section first for the named drug")
    func dosageQuery() {
        let excerpts = SectionRanker.retrieve(question: "digoxin dosage", documents: Fixtures.all)
        #expect(!excerpts.isEmpty)
        #expect(excerpts.first?.documentID == "Digoxin and Digitek")
        #expect(excerpts.first?.sectionTitle == "Dosage and Administration")
    }

    @Test("Brand-name query boosts the matching document's sections")
    func brandNameBoost() {
        let excerpts = SectionRanker.retrieve(
            question: "lanoxicaps visual halos", documents: Fixtures.all
        )
        #expect(!excerpts.isEmpty)
        #expect(excerpts.first?.documentID == "Digoxin and Digitek")
        // "visual ... halos" appears only in the Adverse Reactions body, so it
        // should win outright rather than tie with other toxicity mentions.
        #expect(excerpts.first?.sectionTitle == "Adverse Reactions")
    }

    @Test("Question phrasing variants rank identically (stopwords ignored)")
    func phrasingInvariance() {
        let a = SectionRanker.retrieve(question: "digoxin dosage", documents: Fixtures.all)
        let b = SectionRanker.retrieve(
            question: "what is the correct digoxin dosage for a patient?", documents: Fixtures.all
        )
        #expect(a.first?.documentID == b.first?.documentID)
        #expect(a.first?.sectionTitle == b.first?.sectionTitle)
    }

    @Test("Unrelated question returns nothing rather than weak matches")
    func noRelevantMatch() {
        let excerpts = SectionRanker.retrieve(
            question: "quarterly budget planning meeting", documents: Fixtures.all
        )
        #expect(excerpts.isEmpty)
    }

    @Test("maxExcerpts caps the selection")
    func excerptCap() {
        var config = RetrievalConfig.default
        config.maxExcerpts = 2
        let excerpts = SectionRanker.retrieve(question: "digoxin", documents: Fixtures.all, config: config)
        #expect(excerpts.count <= 2)
    }

    @Test("Oversized sections are truncated with a marker and stay within budget")
    func truncationAndBudget() {
        // Three equally relevant oversized sections (each unique — the ranker
        // dedupes identical section text): the budget must keep two (truncated)
        // and drop the third.
        func uniqueLongText(marker: String) -> String {
            "\(marker) " + String(repeating: "digoxin dosage monitoring requires ", count: 200)
        }
        let big = ReferenceDocument(
            id: "Big", title: "Big Drug",
            sections: [
                ReferenceSection(title: "Dosage", text: uniqueLongText(marker: "alpha")),
                ReferenceSection(title: "Administration Dosage", text: uniqueLongText(marker: "beta")),
                ReferenceSection(title: "Dosage Adjustment", text: uniqueLongText(marker: "gamma"))
            ]
        )
        var config = RetrievalConfig.default
        config.maxSectionChars = 500
        config.totalCharBudget = 1_200

        let excerpts = SectionRanker.retrieve(question: "digoxin dosage", documents: [big], config: config)
        #expect(excerpts.count == 2) // only two truncated sections fit in the budget
        #expect(excerpts.allSatisfy { $0.wasTruncated })
        #expect(excerpts[0].text.hasSuffix("[…section truncated]"))
        let total = excerpts.reduce(0) { $0 + $1.text.count }
        #expect(total <= config.totalCharBudget)
    }

    @Test("Results are deterministic across runs")
    func determinism() {
        let q = "digoxin toxicity interactions"
        let first = SectionRanker.retrieve(question: q, documents: Fixtures.all).map(\.documentID)
        for _ in 0..<5 {
            #expect(SectionRanker.retrieve(question: q, documents: Fixtures.all).map(\.documentID) == first)
        }
    }
}

// MARK: - Prompt building & service orchestration

@Suite("Grounded prompt")
struct PromptTests {
    private struct StubProvider: ReferenceProviding {
        let documents: [ReferenceDocument]
        func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] {
            Array(documents.prefix(limit))
        }
    }

    @Test("Prompt contains labeled excerpts, sources, and the question")
    func promptStructure() {
        let excerpts = SectionRanker.retrieve(question: "digoxin dosage", documents: Fixtures.all)
        let prompt = GroundingPromptBuilder.build(question: "digoxin dosage", excerpts: excerpts)
        #expect(!prompt.isUngrounded)

        #expect(prompt.userPrompt.contains("[S1]"))
        #expect(prompt.userPrompt.contains("Source: Digoxin and Digitek — Dosage and Administration"))
        #expect(prompt.userPrompt.contains("Question: digoxin dosage"))
        // No default/system prompt: the user prompt is excerpts + question
        // only — no instruction boilerplate to spend context on.
        #expect(!prompt.userPrompt.contains("Answer using only"))
        #expect(!prompt.userPrompt.contains("You are a clinical reference assistant"))
        #expect(prompt.excerpts.count == excerpts.count)
    }

    @Test("No excerpts yields an ungrounded fallback prompt (model answers from general knowledge, labeled)")
    func emptyExcerpts() {
        let ungrounded = GroundingPromptBuilder.build(question: "anything", excerpts: [])
        #expect(ungrounded.isUngrounded)
        #expect(ungrounded.excerpts.isEmpty)
        #expect(ungrounded.userPrompt == "Question: anything")
    }

    @Test("disableThinking appends /no_think to the question; default does not")
    func thinkingControlSuffix() {
        let excerpts = SectionRanker.retrieve(question: "digoxin dosage", documents: Fixtures.all)
        #expect(!excerpts.isEmpty)

        let plain = GroundingPromptBuilder.build(question: "digoxin dosage", excerpts: excerpts)
        #expect(plain.userPrompt.contains("/no_think") == false)

        let controlled = GroundingPromptBuilder.build(
            question: "digoxin dosage", excerpts: excerpts, disableThinking: true
        )
        #expect(controlled.userPrompt.contains("Question: digoxin dosage /no_think") == true)
    }

    @Test("Model-family detection keys on Qwen3 filenames")
    func modelRequiresNoThinking() {
        #expect(GroundingPromptBuilder.modelRequiresNoThinking(modelFileName: "Qwen3.5-2B-Q4_K_M.gguf"))
        #expect(GroundingPromptBuilder.modelRequiresNoThinking(modelFileName: "qwen3-1.7b-instruct-q4_k_m.gguf"))
        #expect(!GroundingPromptBuilder.modelRequiresNoThinking(modelFileName: "Llama-3.2-1B-Instruct-Q4_K_M.gguf"))
    }

    @Test("GroundingService wires provider, ranker, and builder together")
    func serviceEndToEnd() async {
        let service = GroundingService(provider: StubProvider(documents: Fixtures.all))
        let prompt = await service.groundedPrompt(for: "digoxin dosage renal impairment")
        #expect(prompt != nil)
        #expect(prompt.excerpts.first?.documentID == "Digoxin and Digitek")

        let emptyService = GroundingService(provider: StubProvider(documents: []))
        let fallback = await emptyService.groundedPrompt(for: "digoxin dosage")
        #expect(fallback.isUngrounded)
    }
}