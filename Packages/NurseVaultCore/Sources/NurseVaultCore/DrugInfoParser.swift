import Foundation

/// Structured representation of a bundled drug monograph, parsed from a
/// `drug-information.txt` file by `DrugInfoParser`.
///
/// Lives in NurseVaultCore (not the app target) so the parsing rules —
/// Merck/Elsevier and Davis (19th and 16th ed.) formats — are unit-tested
/// directly instead of only through the UI.
public struct DrugInfoParsed: Sendable {
    /// Ordered key-value pairs for the Quick Reference Summary
    /// (Class, Routes, Side Effects, Overdose, Nursing — display order is
    /// preserved rather than alphabetical so it reads top-down).
    public let summary: [(key: String, value: String)]
    /// Detailed sections of the prescribing information.
    public let sections: [DrugSection]

    public init(summary: [(key: String, value: String)], sections: [DrugSection]) {
        self.summary = summary
        self.sections = sections
    }
}

public struct DrugSection: Identifiable, Hashable, Sendable {
    public var id: String { title }
    public let title: String
    public let content: String

    public init(title: String, content: String) {
        self.title = title
        self.content = content
    }
}

/// Pure text -> structured parse for bundled drug monographs.
///
/// Handles both source styles: Elsevier/Merck full text (with a
/// `NURSING QUICK-REFERENCE SUMMARY` block) and Davis's Drug Guide scans
/// (no summary block; one is synthesized from the Davis fields).
/// Touches no instance state, so it is safe to call off the main actor.
public enum DrugInfoParser {
public static func parse(_ text: String) -> DrugInfoParsed {
    // Preserve blank lines: `omittingEmptySubsequences` defaults to true,
    // which collapses the blank-line delimiters the summary block relies on
    // and (silently) produced an empty summary for every drug.
    let lines: [String] = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline).map(String.init)

    // Davis-sourced files (scanned from Davis's Drug Guide) have no nursing
    // quick-reference block; one is synthesized from the Davis fields below
    // so the card looks the same as the Merck-sourced ones.
    //
    // Detection: the reliable marker is the "Davis's Drug Guide" title that
    // every Davis scan carries in its header (325 cards). Older imports also
    // stamped "Updated with Davis" (248 cards, a strict subset). Matching
    // either catches all Davis cards — without it, ~77 Davis scans fell
    // through to the Merck parser and lost their NURSING IMPLICATIONS /
    // Classification sections (their headers weren't recognized).
    let isDavis = text.contains("Updated with Davis") || text.contains("Davis's Drug Guide")

    // MARK: Quick-reference summary block
    //
    // File structure (Elsevier full-text and Merck-native both use it):
    //   === Name — Drug Information ... ===
    //   Source: ... / Retrieved: ...
    //   NURSING QUICK-REFERENCE SUMMARY
    //   Auto-generated on ...; full details follow below.
    //   (blank line)
    //   Drug Class: ...
    //   (blank line)
    //   Routes: ...
    //   (blank line)
    //   Common Side Effects (...): ...
    //   (blank line)
    //   In an Overdose: ...
    //   (blank line)
    //   Key Nursing Considerations: ...
    //   (blank line — summary ends)
    //   (detailed content follows, which may repeat these keys)
    //
    // We walk the pairs and stop only when we hit a *non-pair, non-blank*
    // line after at least one pair — that is the start of the detailed
    // content (e.g. the all-caps drug name / "Close" / table of contents).
    var summary: [(key: String, value: String)] = []
    func addSummary(_ key: String, _ value: String) {
        if let idx = summary.firstIndex(where: { $0.key == key }) {
            summary[idx].value = value
        } else {
            summary.append((key, value))
        }
    }

    enum SummaryState { case beforeHeader, inHeader, inPairs, done }
    var state: SummaryState = .beforeHeader
    var foundAnyPair = false

    for line in lines {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        switch state {
        case .beforeHeader:
            if trimmed.contains("NURSING QUICK-REFERENCE SUMMARY") { state = .inHeader }

        case .inHeader:
            if trimmed.isEmpty { state = .inPairs }
            // else: skip the "Auto-generated ..." note line

        case .inPairs:
            if trimmed.isEmpty { continue }
            var matched = false
            if trimmed.hasPrefix("Drug Class:") {
                addSummary("Class", String(trimmed.dropFirst("Drug Class:".count)).trimmingCharacters(in: .whitespaces))
                matched = true
            } else if trimmed.hasPrefix("Routes:") {
                addSummary("Routes", String(trimmed.dropFirst("Routes:".count)).trimmingCharacters(in: .whitespaces))
                matched = true
            } else if trimmed.contains("Common Side Effects"), trimmed.contains(":") {
                let parts = trimmed.split(separator: ":", maxSplits: 1)
                if parts.count == 2 {
                    addSummary("Side Effects", String(parts[1]).trimmingCharacters(in: .whitespaces))
                    matched = true
                }
            } else if trimmed.hasPrefix("In an Overdose:") {
                addSummary("Overdose", String(trimmed.dropFirst("In an Overdose:".count)).trimmingCharacters(in: .whitespaces))
                matched = true
            } else if trimmed.hasPrefix("Key Nursing Considerations:") {
                addSummary("Nursing", String(trimmed.dropFirst("Key Nursing Considerations:".count)).trimmingCharacters(in: .whitespaces))
                matched = true
            }
            if matched {
                foundAnyPair = true
            } else if foundAnyPair {
                // First non-pair line after we captured pairs = end of the block.
                state = .done
            }

        case .done:
            break
        }
    }

    // MARK: Detailed sections
    //
    // Both source styles put a table of contents (a run of bare header
    // lines) and, for the Elsevier style, an "... by Elsevier" disclaimer
    // between the TOC and the real content. We map every known header
    // (singular *and* plural variants) to one canonical title and *append*
    // to it, so a repeated header (TOC entry + real section) merges into a
    // single entry and the boilerplate never survives into the display.
    let canonical: [(variants: [String], display: String)] = [
        (["Brand Names", "Brand Name"], "Brand Names"),
        (["Indication Specific Dosing", "Indication-Specific Dosing"], "Indication Specific Dosing"),
        (["Contraindications And Precaution", "Contraindications And Precautions"], "Contraindications and Precautions"),
        (["Pregnancy And Lactation"], "Pregnancy and Lactation"),
        (["Interactions"], "Interactions"),
        (["Adverse Reaction", "Adverse Reactions"], "Adverse Reactions"),
        (["Description"], "Description"),
        (["Mechanism Of Action"], "Mechanism of Action"),
        (["Pharmacokinetics"], "Pharmacokinetics"),
        (["Administration"], "Administration"),
        (["Maximum Dosage Limits", "Maximum Dosage Limit"], "Maximum Dosage Limits"),
        (["Dosage Forms"], "Dosage Forms"),
        (["Dosage Adjustment Guidelines", "Dosage Adjustment Guideline"], "Dosage Adjustment Guidelines"),
    ]

    // Davis's Drug Guide section headers. Scanned pages vary in case and
    // can carry stray trailing OCR punctuation (an underscore), so the
    // Davis match is case-insensitive on the trimmed form. Display names
    // deliberately reuse the old format's titles where the content is the
    // same, so a card reads the same regardless of source.
    let davisCanonical: [(variants: [String], display: String)] = [
        (["classification"], "Classification"),
        (["indications"], "Indications"),
        (["action"], "Action"),
        (["pharmacokinetics"], "Pharmacokinetics"),
        (["interactions"], "Interactions"),
        (["evaluation/desired outcomes", "evaluation/desired outcome"], "Evaluation / Desired Outcomes"),
        (["contraindications/precautions"], "Contraindications and Precautions"),
        (["contraindications"], "Contraindications"),
        (["precautions"], "Contraindications and Precautions"),
        (["adverse reactions/side effects", "reactions/side effects"], "Adverse Reactions"),
        (["route/dosage"], "Route/Dosage"),
        (["nursing implications"], "Nursing Implications"),
        (["overdose"], "Overdose"),
        (["general use"], "General Use"),
        (["general action and information"], "Action"),
        (["pharmacologic profile"], "Classification"),
    ]
    func canonicalTitle(for line: String) -> String? {
        let h = line.trimmingCharacters(in: .whitespaces)
        for entry in canonical where entry.variants.contains(h) { return entry.display }
        guard isDavis else { return nil }
        var d = h.trimmingCharacters(in: CharacterSet(charactersIn: "_-"))
        d = d.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        // "Availability (generic available)" and friends are one header.
        if d.hasPrefix("availability") { return "Availability" }
        for entry in davisCanonical where entry.variants.contains(d) { return entry.display }
        return nil
    }
    func isBoilerplate(_ line: String) -> Bool {
        let t = line.trimmingCharacters(in: .whitespaces)
        if t == "Close" { return true }
        if t.hasPrefix("Drug Information Provided by Elsevier") { return true }
        if t.hasPrefix("This information reflects approved US FDA") { return true }
        // Scanned Davis pages carry page-break banners; drop them so the
        // section text reads continuously.
        if t.count >= 10, t.allSatisfy({ $0 == "=" }) { return true }
        if t.hasPrefix("[Page ") { return true }
        return false
    }

    var order: [String] = []
    var content: [String: [String]] = [:]
    var current: String?
    for line in lines {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if let title = canonicalTitle(for: trimmed) {
            current = title
            if content[title] == nil { order.append(title); content[title] = [] }
        } else if let title = current, !isBoilerplate(trimmed) {
            content[title]?.append(line)
        }
    }

    // MARK: Davis quick-reference synthesis
    //
    // Davis pages have no nursing summary block, so build the same card
    // lines from the Davis fields: Class from the Classification
    // "Therapeutic:"/"Pharmacologic:" lines, Routes from the first
    // route-coded dosing line, Side Effects from the first reactions
    // line, Overdose when present, Nursing from the first nursing
    // bullet. (For the old format this is a no-op: the block above
    // already produced the pairs.)
    func snippetValue(_ text: String, _ limit: Int) -> String {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.count > limit else { return t }
        // Cut at the last sentence end inside the window so a synthesized
        // value never ends mid-sentence; only a window with no sentence
        // end at all falls back to a hard cut marked with an ellipsis.
        let windowEnd = t.index(t.startIndex, offsetBy: limit)
        let window = t[..<windowEnd]
        if let end = window.lastIndex(where: { ".!?".contains($0) }) {
            return String(t[...end])
        }
        return String(window) + "\u{2026}"
    }
    // Davis pages wrap values mid-word (hyphen) or mid-sentence, so a
    // single physical line is often a fragment. Keep appending following
    // lines until the value ends a phrase/sentence, hits the limit, or a
    // line flagged by `stop` (sub-headers, new labels) appears.
    func joinedValue(
        _ lines: [String], from start: Int, limit: Int,
        stop: (String) -> Bool = { _ in false }
    ) -> String? {
        var value = lines[start].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }
        var i = start + 1
        while i < lines.count && value.count < limit {
            let next = lines[i].trimmingCharacters(in: .whitespaces)
            guard !next.isEmpty else { break }
            if stop(next) { break }
            let midWord = value.hasSuffix("-")
            let sentenceDone = value.last.map { ".!?;:".contains($0) } ?? false
            guard midWord || !sentenceDone else { break }
            // A trailing hyphen marks a mid-word wrap: join without a
            // space; a word-boundary break keeps the space.
            if midWord { value.removeLast() }
            else { value += " " }
            value += next
            i += 1
        }
        return value
    }
    if isDavis {
        // Generous ceiling for synthesized summary values. joinedValue
        // stops at sentence ends on its own and snippetValue cuts at a
        // sentence boundary if the ceiling is ever hit, so this is a
        // safety valve, not the normal path. The old 250/300-char caps
        // truncated long nursing bullets and dosing lines mid-sentence.
        let summaryValueLimit = 2000
        let classification = (content["Classification"] ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        var classBits: [String] = []
        for (index, line) in classification.enumerated() {
            // The scanner clips or substitutes the label's leading letters
            // ("herapeutic:", "4 Therapeutic:"), so probe with up to two
            // stray characters dropped and accept first-character variants.
            var probe = line.lowercased()
            var matched = false
            outer: for _ in 0...2 {
                for prefix in ["therapeutic", "erapeutic", "pharmacologic", "harmacologic", "armacologic"] where probe.hasPrefix(prefix) {
                    if probe.dropFirst(prefix.count).first == ":" { matched = true; break outer }
                }
                probe = String(probe.dropFirst())
            }
            guard matched else { continue }
            guard let tail = line.split(separator: ":", maxSplits: 1).last else { continue }
            let value = String(tail).trimmingCharacters(in: .whitespaces)
            guard !value.isEmpty else { continue }
            let joined = joinedValue(
                classification, from: index, limit: summaryValueLimit,
                stop: { next in
                    var l = next.lowercased()
                    for _ in 0...2 {
                        if l.hasPrefix("therapeutic") || l.hasPrefix("erapeutic") || l.hasPrefix("pharmacologic") { return true }
                        l = String(l.dropFirst())
                    }
                    return false
                }
            ) ?? value
            // Drop the label word(s); keep the value and any joined
            // continuation text after the first colon.
            let stripped = joined.split(separator: ":", maxSplits: 1).last
                .map { String($0).trimmingCharacters(in: .whitespaces) }
            if let s = stripped, !s.isEmpty { classBits.append(s) }
        }
        if classBits.isEmpty, let first = classification.first {
            classBits.append(joinedValue(classification, from: 0, limit: summaryValueLimit) ?? first)
        }
        if !classBits.isEmpty {
            addSummary("Class", classBits.joined(separator: "; "))
        }

        let routePrefixes = ["po", "iv", "im", "sc", "sq", "sl", "inhaled", "topical", "rectal", "otic", "ophthalmic", "transdermal", "nasal", "sublingual"]
        let doseLines = (content["Route/Dosage"] ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if let index = doseLines.firstIndex(where: { line in
            let lower = line.lowercased()
            return routePrefixes.contains { lower.hasPrefix($0 + " ") || lower.hasPrefix($0 + "(") }
        }), let dose = joinedValue(doseLines, from: index, limit: summaryValueLimit) {
            addSummary("Routes", snippetValue(dose, summaryValueLimit))
        }

        let reactionLines = (content["Adverse Reactions"] ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if !reactionLines.isEmpty,
           let sideEffects = joinedValue(reactionLines, from: 0, limit: summaryValueLimit) {
            addSummary("Side Effects", snippetValue(sideEffects, summaryValueLimit))
        }

        let overdoseLines = (content["Overdose"] ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        if !overdoseLines.isEmpty,
           let overdose = joinedValue(overdoseLines, from: 0, limit: summaryValueLimit) {
            addSummary("Overdose", snippetValue(overdose, summaryValueLimit))
        }

        // The first nursing line is often a sub-header (Assessment, …);
        // skip those, and OCR turns the bullet glyph into a stray leading
        // character worth dropping.
        let nursingSubheaders = ["assessment", "lab test considerations", "implementation", "patient/family teaching", "evaluation/desired outcomes"]
        let nursingLines = (content["Nursing Implications"] ?? [])
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty && !nursingSubheaders.contains($0.lowercased()) }
        if var lead = nursingLines.first {
            // OCR turns the bullet glyph into a stray leading character; drop it.
            if let scalar = lead.unicodeScalars.first,
               "\u{00A9}@\u{2022}\u{00B7}\u{25AA}".unicodeScalars.contains(scalar) || lead.hasPrefix("e ") || lead.hasPrefix("o ") {
                lead = String(lead.dropFirst())
            }
            var linesToJoin = nursingLines
            linesToJoin[0] = lead
            let joined = joinedValue(
                linesToJoin, from: 0, limit: summaryValueLimit,
                stop: { nursingSubheaders.contains($0.lowercased()) }
            ) ?? lead
            addSummary("Nursing", snippetValue(joined, summaryValueLimit))
        }
    }

    let sections: [DrugSection] = order.compactMap { title in
        let body = (content[title] ?? []).joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return body.isEmpty ? nil : DrugSection(title: title, content: body)
    }

    return DrugInfoParsed(summary: summary, sections: sections)
}

}
