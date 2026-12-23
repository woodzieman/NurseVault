import Testing
@testable import NurseVaultLLM

// Vault (user document) grounding: the mapper's chunking/boost rules and the
// ranker's priority-boost semantics. Facility-policy fixtures mirror the
// real use case — scanned/imported handbooks the assistant must cite first.

@Suite("Vault grounding mapper")
struct VaultGroundingMapperTests {
    @Test("Short document maps to one section titled with the vault section name")
    func shortDocument() {
        let docs = VaultGrounding.documents(from: [
            VaultGrounding.DocumentInput(
                id: "doc-1",
                title: "Fall Policy Handbook",
                sectionName: "Facility Policies",
                text: "Fall precautions: raise bed rails, non-slip socks, hourly rounding."
            ),
        ])
        #expect(docs.count == 1)
        #expect(docs.first?.sections.count == 1)
        #expect(docs.first?.sections.first?.title == "Facility Policies")
        #expect(docs.first?.priorityBoost == VaultGrounding.priorityBoost)
        #expect(docs.first?.title == "Fall Policy Handbook")
    }

    @Test("Long document chunks on paragraph boundaries with Part i/n labels")
    func longDocumentChunks() {
        // ~10 paragraphs of ~300 chars each → several chunks under the target.
        let paragraph = String(
            repeating: "Policy statement line about fall prevention and bed rails. ",
            count: 8
        )
        let text = Array(repeating: paragraph, count: 10).joined(separator: "\n\n")
        let docs = VaultGrounding.documents(from: [
            VaultGrounding.DocumentInput(id: "doc-2", title: "Handbook", text: text),
        ])
        let sections = docs.first?.sections ?? []
        #expect(sections.count > 1)
        for (index, section) in sections.enumerated() {
            #expect(section.title == "Handbook · Part \(index + 1)/\(sections.count)")
        }
        // Chunks stay at or near the target size (a single oversized paragraph
        // is the only legitimate exception).
        for section in sections {
            #expect(section.text.count <= VaultGrounding.chunkTargetChars * 2)
        }
    }

    @Test("Documents without usable text are skipped")
    func emptyTextSkipped() {
        let docs = VaultGrounding.documents(from: [
            VaultGrounding.DocumentInput(id: "a", title: "Photo", text: "   \n  "),
            VaultGrounding.DocumentInput(id: "b", title: "Policy", text: "Real policy text."),
        ])
        #expect(docs.map(\.id) == ["b"])
    }
}

@Suite("Priority boost in ranking")
struct PriorityBoostTests {
    /// Query tokens: fall, precautions, bed, rails (4 content tokens).
    private static let question = "fall precautions bed rails"

    private static func referenceDoc() -> ReferenceDocument {
        // Contains "bed" and "rails" → 2/4 body coverage → raw score 0.5.
        ReferenceDocument(
            id: "generic-card",
            title: "Generic Reference Card",
            sections: [ReferenceSection(
                title: nil,
                text: "Assess the sleep environment: bed height low, rails available on request."
            )]
        )
    }

    private static func vaultDoc(boost: Double) -> ReferenceDocument {
        // Contains "fall" only → 1/4 body coverage → raw 0.25; boosted 0.75.
        ReferenceDocument(
            id: "unit-policy",
            title: "Unit Policy Handbook",
            sections: [ReferenceSection(
                title: "Facility Policies",
                text: "Report every fall event to the charge nurse within one hour."
            )],
            priorityBoost: boost
        )
    }

    @Test("Boost reorders a weaker vault match ahead of a stronger reference match")
    func boostReorders() {
        let unboosted = SectionRanker.retrieve(question: Self.question, documents: [Self.referenceDoc(), Self.vaultDoc(boost: 0)])
        #expect(unboosted.first?.documentID == "generic-card", "sanity: without boost the reference wins")

        let boosted = SectionRanker.retrieve(question: Self.question, documents: [Self.referenceDoc(), Self.vaultDoc(boost: VaultGrounding.priorityBoost)])
        #expect(boosted.first?.documentID == "unit-policy", "boost must promote the relevant vault section")
    }

    @Test("Boost is recorded in the excerpt score (raw + boost)")
    func boostRecordedInScore() {
        let unboosted = SectionRanker.retrieve(question: Self.question, documents: [Self.vaultDoc(boost: 0)])
        let boosted = SectionRanker.retrieve(question: Self.question, documents: [Self.vaultDoc(boost: VaultGrounding.priorityBoost)])
        guard let a = unboosted.first?.score, let b = boosted.first?.score else {
            Issue.record("expected both retrievals to produce an excerpt")
            return
        }
        #expect(abs((b - a) - VaultGrounding.priorityBoost) < 0.0001)
    }

    @Test("Boost never rescues an irrelevant section past the relevance gate")
    func boostCannotBypassGate() {
        // Zero query overlap: raw score 0. With the boost applied *after* the
        // minimumScore gate (as shipped), the section must stay excluded.
        let irrelevant = ReferenceDocument(
            id: "cafeteria",
            title: "Cafeteria Schedule",
            sections: [ReferenceSection(title: nil, text: "Lunch is served from noon to one.")]
        )
        let excerpts = SectionRanker.retrieve(
            question: Self.question,
            documents: [irrelevant]
        )
        #expect(excerpts.isEmpty)
    }
}
