import Testing
import NurseVaultCore
@testable import NurseVaultLLM

// Labs grounding (audit §5 C-14 / F12): the bundled LabReference tables must
// become citable grounding documents, and the lexical pre-filter must keep
// non-lab questions from paying for lab content in the candidate pool.

@Suite("Labs grounding documents")
struct LabGroundingDocumentTests {
    @Test("Every table shape produces documents with unique ids")
    func documentShape() {
        let documents = LabGrounding.documents(from: LabReferences.all)
        // 15 value groups + TDM + panels + About for the single bundled reference.
        #expect(documents.count == 18)
        let ids = Set(documents.map(\.id))
        #expect(ids.count == documents.count, "document ids must be unique for citations")
        #expect(documents.contains { $0.id == "labs/merck-lab-ranges/tdm" })
        #expect(documents.contains { $0.id == "labs/merck-lab-ranges/panels" })
        #expect(documents.contains { $0.id == "labs/merck-lab-ranges/about" })

        let electrolytes = documents.first { $0.id == "labs/merck-lab-ranges/values/electrolytes-acid-base" }
        #expect(electrolytes != nil)
        let potassium = electrolytes?.sections.first { $0.title == "Potassium (K)" }
        #expect(potassium != nil)
        #expect(potassium?.text.contains("3.5–5.0 mEq/L") == true)
        #expect(potassium?.text.contains("Collection tube: Gold") == true)
    }

    @Test("TDM cells keep trough/peak sub-values and drop undefined markers")
    func tdmCellInlining() {
        let documents = LabGrounding.documents(from: LabReferences.all)
        let tdm = documents.first { $0.id == "labs/merck-lab-ranges/tdm" }
        let vancomycin = tdm?.sections.first { $0.title == "Vancomycin" }
        #expect(vancomycin != nil)
        let text = vancomycin?.text ?? ""
        #expect(text.contains("Trough: 5 mcg/mL; Peak: 20 mcg/mL"))
        #expect(text.contains("Critical high: ≥ 30 mcg/mL; Trough: ≥ 30 mcg/mL; Peak: ≥ 80 mcg/mL"))
        // The "—" (undefined) placeholder lines must not leak into the prompt.
        #expect(!text.contains("—\n"))
    }

    @Test("Panel sections list the tests each panel includes")
    func panelContents() {
        let documents = LabGrounding.documents(from: LabReferences.all)
        let panels = documents.first { $0.id == "labs/merck-lab-ranges/panels" }
        let cmp = panels?.sections.first { $0.title?.hasPrefix("CMP") == true }
        #expect(cmp != nil)
        #expect(cmp?.text.contains("comprehensive metabolic panel") == true)
        #expect(cmp?.text.contains("includes:") == true)
    }
}

@Suite("Labs grounding retrieval")
struct LabGroundingRetrievalTests {
    /// The production path: pre-filter → ranker, exactly as
    /// `LibraryWideProvider.searchLabs` + `SectionRanker` compose it.
    private func topExcerpt(
        for question: String,
        limit: Int = 3
    ) -> RetrievedExcerpt? {
        let documents = LabGrounding.documents(
            from: LabReferences.all, matching: question, limit: limit)
        return SectionRanker.retrieve(question: question, documents: documents).first
    }

    @Test("A bare analyte question returns that analyte's range section")
    func potassiumRange() {
        let excerpt = topExcerpt(for: "normal range for potassium")
        #expect(excerpt?.sectionTitle == "Potassium (K)")
        #expect(excerpt?.text.contains("3.5–5.0 mEq/L") == true)
        #expect(excerpt?.documentTitle == "Normal Lab Values — Electrolytes & Acid–Base")
    }

    @Test("Therapeutic-range questions about an analyte are not hijacked by TDM rows")
    func inrTherapeuticRange() {
        // "therapeutic" lives in the TDM document title, so the F9 name boost
        // lifts TDM rows — but the INR *section title* must still win top-1.
        let excerpt = topExcerpt(for: "INR therapeutic range")
        #expect(excerpt?.sectionTitle == "INR")
        #expect(excerpt?.text.contains("0.9–1.2") == true)
    }

    @Test("Drug-level questions reach the TDM table with trough/peak detail")
    func digoxinTroughLevel() {
        let excerpt = topExcerpt(for: "vancomycin trough level")
        #expect(excerpt?.sectionTitle == "Vancomycin")
        #expect(excerpt?.documentTitle == "Therapeutic Drug Monitoring (TDM) Ranges")
        #expect(excerpt?.text.contains("Trough: 5 mcg/mL") == true)
    }

    @Test("Panel-composition questions reach the panels table")
    func cmpComposition() {
        let excerpt = topExcerpt(for: "CMP panel contents")
        #expect(excerpt?.documentTitle == "Commonly Used Laboratory Panels")
        #expect(excerpt?.sectionTitle?.hasPrefix("CMP") == true)
    }

    @Test("Non-lab questions contribute no lab candidates")
    func nonLabQueryExcluded() {
        let documents = LabGrounding.documents(
            from: LabReferences.all, matching: "sepsis bundle care pathways", limit: 3)
        #expect(documents.isEmpty)
    }

    @Test("Questions with no content tokens contribute nothing")
    func tokenlessQueryExcluded() {
        #expect(LabGrounding.documents(from: LabReferences.all, matching: "K+?", limit: 3).isEmpty)
        #expect(LabGrounding.documents(from: LabReferences.all, matching: "", limit: 3).isEmpty)
    }
}
