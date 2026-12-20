import Foundation

/// Splits a reference article's body into display paragraphs so the UI can
/// render them lazily.
///
/// Merck Manual and DSM-5-TR articles can exceed 700 KB (24k lines). A single
/// SwiftUI `Text` for a string that large — especially with
/// `.textSelection(.enabled)` and `.fixedSize(vertical:)` — forces one
/// enormous eager layout pass and can hang the view or blank it entirely.
/// Rendering paragraph-by-paragraph in a `LazyVStack` bounds each layout pass
/// to a small slice of the article and keeps scrolling smooth.
///
/// A paragraph is a run of non-blank lines; blank lines (and runs of them)
/// separate paragraphs and are dropped here — the display layer supplies
/// uniform paragraph spacing. A run longer than `maxLinesPerParagraph` is
/// hard-split so no single paragraph can grow pathological.
public enum ArticleParagraphs {

    /// Splits `text` into paragraphs for lazy display.
    /// - Parameters:
    ///   - text: the article body (metadata header already stripped).
    ///   - maxLinesPerParagraph: hard cap on lines per paragraph; runs longer
    ///     than this are split. Defaults to 200 — every bundled Merck/DSM
    ///     article's longest run is ≤ 59 lines, so this only guards against
    ///     future data.
    public static func paragraphs(in text: String, maxLinesPerParagraph: Int = 200) -> [String] {
        var result: [String] = []
        var current: [String] = []
        let limit = max(1, maxLinesPerParagraph)
        for line in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty {
                // Blank line: paragraph boundary. Runs of blanks collapse.
                if !current.isEmpty {
                    result.append(current.joined(separator: "\n"))
                    current.removeAll(keepingCapacity: true)
                }
                continue
            }
            current.append(String(line))
            if current.count == limit {
                result.append(current.joined(separator: "\n"))
                current.removeAll(keepingCapacity: true)
            }
        }
        if !current.isEmpty {
            result.append(current.joined(separator: "\n"))
        }
        return result
    }
}
