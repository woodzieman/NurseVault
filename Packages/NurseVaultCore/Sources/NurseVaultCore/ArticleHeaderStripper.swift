import Foundation

/// Strips the leading metadata header from bundled reference articles so the
/// rendered body starts at real content.
///
/// The DSM-5-TR, Merck Manual, and watch reference views all need the same
/// "skip header lines, keep the article" transformation; it used to be
/// copy-pasted three times with drifting prefix lists (audit §9.3). One
/// parameterized implementation keeps them consistent — each dataset supplies
/// its own `headerPrefixes`.
public struct ArticleHeaderStripper: Sendable {
    /// Line prefixes that mark a header line (compared against the trimmed
    /// line). Empty or whitespace-only leading lines are always treated as
    /// header.
    public let headerPrefixes: [String]

    public init(headerPrefixes: [String]) {
        self.headerPrefixes = headerPrefixes
    }

    private func isHeaderLine(_ line: String) -> Bool {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return true }
        return headerPrefixes.contains { trimmed.hasPrefix($0) }
    }

    /// The article body: everything after the leading run of header lines.
    public func strippingHeaders(from text: String) -> String {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        var index = lines.startIndex
        while index < lines.endIndex, isHeaderLine(String(lines[index])) {
            index = lines.index(after: index)
        }
        return lines[index...].joined(separator: "\n")
    }

    /// Number of characters consumed by the leading header run (including the
    /// newline after each header line). Used by view-layer caches that validate
    /// a cached body against its source text.
    public func headerLength(of text: String) -> Int {
        let lines = text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
        var count = 0
        for line in lines {
            if !isHeaderLine(String(line)) { break }
            count += line.count + 1
        }
        return count
    }

    /// The first line starting with `prefix` (trimmed), e.g. the `===` title
    /// line of a DSM-5-TR article — or nil when there is none.
    public func firstLine(startingWith prefix: String, in text: String) -> String? {
        for line in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix(prefix) { return trimmed }
        }
        return nil
    }
}