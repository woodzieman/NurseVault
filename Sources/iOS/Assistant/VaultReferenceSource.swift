import Foundation
import NurseVaultCore
import NurseVaultLLM

/// Grounding provider for the user's **vault** — the central repository of
/// imported files, notes, and camera/OCR scans (facility policy handbooks,
/// unit procedures, the way *this* facility wants tasks completed).
///
/// The assistant's library-wide retrieval searches this source alongside the
/// bundled references; `VaultGrounding` marks its sections with a priority
/// boost so a relevant facility policy outranks a generic reference match —
/// "the AI references the user's own data first" (2026-12-23 request).
///
/// Text resolution (kept here, out of the pure mapper): OCR scans and notes
/// carry their text in `noteText`; imported PDFs/text carry the cached
/// extraction in `extractedText` (maintained by `VaultSearch`'s index).
/// Image-only documents have no text and are skipped.
struct VaultReferenceSource: ReferenceProviding {
    let library: Library

    /// How many candidate documents to hand the ranker (it picks the final
    /// excerpts; the pool just needs to be bigger than `limit`).
    static let candidateMultiplier = 3

    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] {
        let inputs = await MainActor.run { collectInputs(for: query, limit: limit) }
        return VaultGrounding.documents(from: inputs)
    }

    /// Main-actor vault read: filter documents to plausible matches, best
    /// match first, capped at `limit * candidateMultiplier`. `@MainActor`
    /// because `Library` is main-actor isolated and this runs inside the
    /// `MainActor.run` hop above.
    @MainActor
    private func collectInputs(for query: String, limit: Int) -> [VaultGrounding.DocumentInput] {
        let foldedQuery = VaultSearch.normalize(query).lowercased()
        let queryTokens = query
            .split(whereSeparator: { !$0.isLetter && !$0.isNumber })
            .map { VaultSearch.normalize(String($0)).lowercased() }
            .filter { $0.count >= 4 }

        struct Scored {
            let input: VaultGrounding.DocumentInput
            /// Phrase containment beats token coverage; token count breaks ties.
            let phraseMatch: Bool
            let tokenHits: Int
            let title: String
        }

        var scored: [Scored] = []
        for doc in library.docs {
            let text = doc.extractedText ?? doc.noteText ?? ""
            guard !text.isEmpty || !(doc.title ?? "").isEmpty else { continue }
            let title = doc.title ?? ""
            let foldedTitle = VaultSearch.normalize(title).lowercased()
            let foldedText = text.isEmpty ? "" : VaultSearch.normalize(text).lowercased()

            let phraseMatch = !foldedQuery.isEmpty
                && (foldedTitle.contains(foldedQuery) || foldedText.contains(foldedQuery))
            let tokenHits = queryTokens.isEmpty ? 0 : queryTokens.reduce(into: 0) { hits, token in
                if foldedTitle.contains(token) || foldedText.contains(token) { hits += 1 }
            }
            guard phraseMatch || tokenHits > 0 else { continue }

            scored.append(Scored(
                input: VaultGrounding.DocumentInput(
                    id: doc.objectID.uriRepresentation().absoluteString,
                    title: title.isEmpty ? "Untitled document" : title,
                    sectionName: doc.section?.name,
                    text: text
                ),
                phraseMatch: phraseMatch,
                tokenHits: tokenHits,
                title: title
            ))
        }

        return scored
            .sorted { lhs, rhs in
                if lhs.phraseMatch != rhs.phraseMatch { return lhs.phraseMatch }
                if lhs.tokenHits != rhs.tokenHits { return lhs.tokenHits > rhs.tokenHits }
                return lhs.title.localizedCompare(rhs.title) == .orderedAscending
            }
            .prefix(limit * Self.candidateMultiplier)
            .map(\.input)
    }
}
