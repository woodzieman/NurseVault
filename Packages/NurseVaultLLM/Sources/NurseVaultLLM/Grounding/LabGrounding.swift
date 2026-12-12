import Foundation
import NurseVaultCore

// MARK: - Labs grounding

/// Bridges the bundled `LabReference` tables into grounding documents
/// (audit §5 C-14 / F12): "normal range for potassium", "INR therapeutic
/// range", "digoxin trough level", "which tube for hemoglobin" are
/// high-frequency nursing questions the app can already answer verbatim —
/// the data is in-memory code (no I/O), so this source costs nothing to
/// include and the lexical tables make it precise.
///
/// Shape: one document per value group (each test a section titled by the
/// test name — the ranker's 2.5× title weight does the targeting), plus a
/// TDM document (one section per drug), a panels document (one section per
/// panel), and the interpretive "About" sections. Section *titles* are the
/// identifier surface; ranges, descriptions, and tube colors live in the
/// body, which is what the model actually quotes.
public enum LabGrounding {
    /// Every lab table as candidate documents, in presentation order:
    /// value groups first, then TDM, panels, and the About sections.
    public static func documents(from references: [LabReference]) -> [ReferenceDocument] {
        var documents: [ReferenceDocument] = []
        for reference in references {
            for group in reference.valueGroups {
                documents.append(valueGroupDocument(reference: reference, group: group))
            }
            if !reference.tdmRows.isEmpty {
                documents.append(tdmDocument(reference: reference))
            }
            if !reference.panelColumns.isEmpty {
                documents.append(panelsDocument(reference: reference))
            }
            if !reference.sections.isEmpty {
                documents.append(aboutDocument(reference: reference))
            }
        }
        return documents
    }

    /// Lexical pre-filter for the app's candidate pool: the lab documents
    /// whose *name surface* (document title + section titles) has a hook in
    /// the question, best first, capped at `limit`.
    ///
    /// Bodies are deliberately ignored here — section-body matching is the
    /// ranker's job over the whole pool. Filtering on titles only keeps
    /// non-lab questions ("sepsis bundle care") from paying for lab content
    /// in the pool, while still surfacing the right table for lab questions
    /// (the test name *is* the query: "potassium", "INR", "D-dimer").
    /// Returns [] when nothing overlaps.
    public static func documents(
        from references: [LabReference],
        matching query: String,
        limit: Int
    ) -> [ReferenceDocument] {
        let queryTokens = Set(QueryTokens.tokenize(query))
        guard !queryTokens.isEmpty, limit > 0 else { return [] }
        var scored: [(document: ReferenceDocument, overlap: Int)] = []
        for document in documents(from: references) {
            var nameTokens = Set(QueryTokens.tokenize(document.title))
            for section in document.sections {
                nameTokens.formUnion(QueryTokens.tokenize(section.title ?? ""))
            }
            let overlap = nameTokens.intersection(queryTokens).count
            if overlap > 0 { scored.append((document, overlap)) }
        }
        return scored
            .sorted {
                if $0.overlap != $1.overlap { return $0.overlap > $1.overlap }
                return $0.document.id < $1.document.id
            }
            .prefix(limit)
            .map(\.document)
    }

    // MARK: - Document builders

    private static func valueGroupDocument(
        reference: LabReference,
        group: LabValueGroup
    ) -> ReferenceDocument {
        let sections = group.tests.map { test -> ReferenceSection in
            var text = "\(test.name) — reference range: \(inline(test.range)). \(test.description)"
            if let tube = test.tubeColor, !tube.isEmpty {
                text += " Collection tube: \(tube)."
            }
            return ReferenceSection(title: test.name, text: text)
        }
        return ReferenceDocument(
            id: "labs/\(reference.id)/values/\(slug(group.title))",
            title: "Normal Lab Values — \(group.title)",
            alternateNames: [],
            sections: sections
        )
    }

    private static func tdmDocument(reference: LabReference) -> ReferenceDocument {
        // Section title = the drug name only. The document title stays free
        // of drug names so the F9 name boost can't flood every TDM row into
        // the candidate pool for an unrelated drug question; the drug's own
        // section title (2.5× ranker weight) does the targeting instead.
        var sections = reference.tdmRows.map { row -> ReferenceSection in
            let text = """
            \(row.drug) — therapeutic drug monitoring range.
            Low: \(inline(row.low))
            High: \(inline(row.high))
            Critical high: \(inline(row.criticalHigh))
            """
            return ReferenceSection(title: row.drug, text: text)
        }
        if !reference.tdmNote.isEmpty {
            sections.append(ReferenceSection(title: "TDM table notes", text: reference.tdmNote))
        }
        return ReferenceDocument(
            id: "labs/\(reference.id)/tdm",
            title: "Therapeutic Drug Monitoring (TDM) Ranges",
            alternateNames: [],
            sections: sections
        )
    }

    private static func panelsDocument(reference: LabReference) -> ReferenceDocument {
        var sections: [ReferenceSection] = reference.panelColumns.enumerated().map { index, column in
            let testNames = reference.panelTests
                .filter { $0.inPanels.indices.contains(index) && $0.inPanels[index] }
                .map(\.name)
            let text = testNames.isEmpty
                ? "The \(column.abbreviation) (\(column.fullName)) panel."
                : "The \(column.abbreviation) (\(column.fullName)) panel includes: \(testNames.joined(separator: "; "))."
            return ReferenceSection(
                title: "\(column.abbreviation) — \(column.fullName)",
                text: text
            )
        }
        if !reference.panelNote.isEmpty {
            sections.append(ReferenceSection(title: "Panel table notes", text: reference.panelNote))
        }
        return ReferenceDocument(
            id: "labs/\(reference.id)/panels",
            title: "Commonly Used Laboratory Panels",
            alternateNames: [],
            sections: sections
        )
    }

    private static func aboutDocument(reference: LabReference) -> ReferenceDocument {
        let sections = reference.sections.map {
            ReferenceSection(title: $0.title, text: $0.text)
        }
        return ReferenceDocument(
            id: "labs/\(reference.id)/about",
            title: "About Laboratory Reference Ranges",
            alternateNames: [],
            sections: sections
        )
    }

    // MARK: - Helpers

    /// Collapses a cell's newlines (sex-specific or trough/peak sub-values)
    /// into "; " and drops "—" (undefined) lines, so "Trough: 5 mcg/mL /
    /// Peak: 20 mcg/mL" survives as one readable line per cell.
    private static func inline(_ cell: String) -> String {
        cell
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && $0 != "—" }
            .joined(separator: "; ")
    }

    private static func slug(_ title: String) -> String {
        let folded = title.lowercased()
        var slug = String()
        var lastWasDash = false
        for character in folded {
            if character.isLetter || character.isNumber {
                slug.append(character)
                lastWasDash = false
            } else if !lastWasDash, !slug.isEmpty {
                slug.append("-")
                lastWasDash = true
            }
        }
        return slug
    }
}
