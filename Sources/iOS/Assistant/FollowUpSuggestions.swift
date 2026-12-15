import NurseVaultLLM

/// C-16: one-tap follow-up questions, always built from the documents an
/// answer actually cited.
///
/// The chips are never free associations: every suggestion names a document
/// that was in the answer's grounding, so tapping one continues the
/// conversation inside the same references. Templates are universal (no
/// clinical logic lives here); a template whose filled-in form merely re-asks
/// the question the user just asked is dropped.
enum FollowUpSuggestions {
    /// Universal question shapes. `%@` is the cited document's title.
    private static let templates: [String] = [
        "Tell me more about %@.",
        "What are the key nursing considerations for %@?",
        "What are the most important warnings for %@?",
        "How is %@ relevant to nursing practice?"
    ]

    /// Up to three follow-ups for the latest answer: up to two distinct
    /// cited documents, each paired with a different template angle.
    /// Returns an empty array when the answer cited nothing.
    static func forAnswer(excerpts: [RetrievedExcerpt]?, asked: String) -> [String] {
        guard let excerpts, !excerpts.isEmpty else { return [] }

        // Up to 2 distinct documents from the answer's own citations.
        var titles: [String] = []
        for excerpt in excerpts {
            let title = excerpt.documentTitle.trimmingCharacters(in: .whitespacesAndNewlines)
            if !title.isEmpty, !titles.contains(title) {
                titles.append(title)
            }
            if titles.count == 2 { break }
        }
        guard !titles.isEmpty else { return [] }

        let askedLower = asked.lowercased()
        var suggestions: [String] = []
        // Template-major order: the first pass gives each cited document one
        // angle, so both documents appear before a third chip is added.
        for template in templates {
            for title in titles {
                let suggestion = String(format: template, title)
                // Drop a candidate that merely re-asks the question just asked.
                if askedLower.contains(suggestion.lowercased()) { continue }
                if !suggestions.contains(suggestion) {
                    suggestions.append(suggestion)
                }
                if suggestions.count == 3 { return suggestions }
            }
        }
        return suggestions
    }
}