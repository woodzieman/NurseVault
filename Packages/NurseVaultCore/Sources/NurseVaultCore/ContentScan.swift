import Foundation

/// One file to read in a parallel content scan. `payload` carries the
/// library's own entry type so the hit factory can build its result without
/// a second lookup by id.
public struct ContentScanTarget<Payload: Sendable>: Sendable {
    public let id: String
    public let fileURL: URL
    public let payload: Payload

    public init(id: String, fileURL: URL, payload: Payload) {
        self.id = id
        self.fileURL = fileURL
        self.payload = payload
    }
}

extension VaultSearch {

    /// The standard parallel content scan shared by the Drug, Merck, and DSM
    /// reference libraries: read each target's file, fold (case/diacritic
    /// insensitive) it, substring-match the folded query, and build a hit for
    /// the first match via `makeHit` (runs in the same worker that holds the
    /// text in memory, so the folded string is never copied out).
    ///
    /// `makeHit` receives the folded text, the first match's integer offsets,
    /// and the *occurrence count* of the query in the file (capped at 999) —
    /// a cheap relevance signal for ranking scan hits (audit F3): a monograph
    /// mentioning the query term 20 times is almost certainly a better
    /// candidate than one mentioning it once.
    ///
    /// Integer character offsets — not `String.Index` values — cross the
    /// worker boundary: indices are only valid for the exact string instance
    /// they were created on, and under concurrent load (COW buffer aliasing,
    /// compiler specialization) passing them across can trap with a
    /// `validateCharacterIndex` failure.
    public static func scanContent<Payload: Sendable, H: Sendable>(
        query: String,
        targets: [ContentScanTarget<Payload>],
        workers: Int,
        makeHit: @Sendable @escaping (ContentScanTarget<Payload>, String, ClosedRange<Int>, Int) -> H?
    ) async -> [H] {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard needle.count >= AppLimits.minContentSearchLength else { return [] }
        let foldedNeedle = normalize(needle)
        guard !foldedNeedle.isEmpty, !targets.isEmpty else { return [] }

        let chunkSize = max(1, (targets.count + workers - 1) / workers)
        var hits: [H] = []
        await withTaskGroup(of: [H].self) { group in
            for start in stride(from: 0, to: targets.count, by: chunkSize) {
                let chunk = targets[start ..< min(start + chunkSize, targets.count)]
                group.addTask {
                    var workerHits: [H] = []
                    for target in chunk {
                        if Task.isCancelled { break }
                        guard let text = try? String(contentsOf: target.fileURL, encoding: .utf8) else {
                            continue
                        }
                        let folded = normalize(text)
                        guard let match = folded.range(of: foldedNeedle) else { continue }
                        let matchStart = folded.distance(from: folded.startIndex, to: match.lowerBound)
                        let matchEnd = folded.distance(from: folded.startIndex, to: match.upperBound)
                        let occurrences = countOccurrences(of: foldedNeedle, in: folded)
                        if let hit = makeHit(target, folded, matchStart...matchEnd, occurrences) {
                            workerHits.append(hit)
                        }
                    }
                    return workerHits
                }
            }
            for await workerHits in group {
                hits.append(contentsOf: workerHits)
            }
        }
        return hits
    }

    /// Counts non-overlapping occurrences of `needle` in already-folded
    /// `text` (capped at 999 — relevance ranking only needs the rough shape).
    /// Only ever runs for files that already matched, so the extra pass is
    /// bounded by the hit count, not the corpus size.
    public static func countOccurrences(of needle: String, in folded: String, cap: Int = 999) -> Int {
        guard !needle.isEmpty else { return 0 }
        var count = 0
        var rest = Substring(folded)
        while count < cap, let range = rest.range(of: needle) {
            count += 1
            rest = rest[range.upperBound...]
        }
        return count
    }

    /// A single-line window of `text` around a match (±`context` characters),
    /// whitespace-collapsed, with ellipses at truncated ends. Takes integer
    /// character offsets so it is safe across concurrency boundaries.
    public static func snippet(in text: String, matchStart: Int, matchEnd: Int, context: Int = 120) -> String {
        let startOffset = max(0, matchStart - context)
        let endOffset = min(text.count, matchEnd + context)
        let startIndex = text.index(text.startIndex, offsetBy: startOffset, limitedBy: text.endIndex) ?? text.startIndex
        let endIndex = text.index(text.startIndex, offsetBy: endOffset, limitedBy: text.endIndex) ?? text.endIndex
        // Single pass: collapse any run of whitespace (newlines, tabs,
        // spaces) to one space, instead of rescanning per replacement.
        var snippet = ""
        snippet.reserveCapacity(endOffset - startOffset)
        var pendingSpace = false
        for ch in text[startIndex..<endIndex] {
            if ch.isWhitespace {
                pendingSpace = true
            } else {
                if pendingSpace, !snippet.isEmpty { snippet.append(" ") }
                pendingSpace = false
                snippet.append(ch)
            }
        }
        if startIndex != text.startIndex { snippet = "…" + snippet }
        if endIndex != text.endIndex { snippet += "…" }
        return snippet
    }
}
