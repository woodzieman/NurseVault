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
    /// Integer character offsets — not `String.Index` values — cross the
    /// worker boundary: indices are only valid for the exact string instance
    /// they were created on, and under concurrent load (COW buffer aliasing,
    /// compiler specialization) passing them across can trap with a
    /// `validateCharacterIndex` failure.
    public static func scanContent<Payload: Sendable, H: Sendable>(
        query: String,
        targets: [ContentScanTarget<Payload>],
        workers: Int,
        makeHit: @Sendable @escaping (ContentScanTarget<Payload>, String, ClosedRange<Int>) -> H?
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
                        if let hit = makeHit(target, folded, matchStart...matchEnd) {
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

    /// A single-line window of `text` around a match (±`context` characters),
    /// whitespace-collapsed, with ellipses at truncated ends. Takes integer
    /// character offsets so it is safe across concurrency boundaries.
    public static func snippet(in text: String, matchStart: Int, matchEnd: Int, context: Int = 120) -> String {
        let startOffset = max(0, matchStart - context)
        let endOffset = min(text.count, matchEnd + context)
        let startIndex = text.index(text.startIndex, offsetBy: startOffset, limitedBy: text.endIndex) ?? text.startIndex
        let endIndex = text.index(text.startIndex, offsetBy: endOffset, limitedBy: text.endIndex) ?? text.endIndex
        var snippet = String(text[startIndex..<endIndex]).replacingOccurrences(of: "\n", with: " ")
        snippet = snippet.replacingOccurrences(of: "\t", with: " ")
        while snippet.contains("  ") {
            snippet = snippet.replacingOccurrences(of: "  ", with: " ")
        }
        if startIndex != text.startIndex { snippet = "…" + snippet }
        if endIndex != text.endIndex { snippet += "…" }
        return snippet
    }
}
