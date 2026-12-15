import Foundation
import NurseVaultLLM

// MARK: - Persistence model
//
// Codable mirrors of the in-memory chat types. `isThinking`/`phase` are
// transient UI state and are deliberately NOT persisted: a restored answer
// always renders as finished text. `complete` is the persistence-side
// counterpart of an in-flight generation (lifecycle FMEA F-PR-3): an item
// whose generation was still running at the last save is stored without a
// completion marker, so a restore re-marks it as stopped.

/// One message in a persisted transcript.
private struct PersistedChatItem: Codable {
    let role: String
    let text: String
    let excerpts: [PersistedExcerpt]
    let isUngrounded: Bool
    let wasStopped: Bool
    let hitTokenLimit: Bool
    let tokensPerSecond: Double?
    let tokenCount: Int?
    /// False while the item's generation task was still running at the last
    /// save — on restore, such an answer is re-marked as stopped (the app
    /// died or the surface was torn down mid-answer).
    let complete: Bool
}

/// Codable mirror of `RetrievedExcerpt` so citations survive a restore.
private struct PersistedExcerpt: Codable {
    let documentID: String
    let documentTitle: String
    let sectionTitle: String?
    let text: String
    let wasTruncated: Bool
    let score: Double
}

private struct PersistedTranscript: Codable {
    let items: [PersistedChatItem]
}

// MARK: - Store

/// Per-scope transcript persistence (lifecycle FMEA F-PR-3): the chat state
/// is `@State`-only, so a termination while backgrounded loses the
/// transcript. Each scope gets one JSON file under
/// `Application Support/AssistantTranscripts`, written atomically. Failures
/// are non-fatal — an uncached transcript on next launch is an acceptable
/// degradation, mirroring `PdfBookTextStore`'s failure semantics.
enum AssistantTranscriptStore {
    /// Loads the persisted transcript for `scope`, if any. An item saved
    /// without a completion marker (its generation was still running at the
    /// last save) comes back marked as stopped, per F-PR-3.
    static func load(scope: AssistantScope) -> [AssistantChatItem] {
        guard let url = transcriptURL(scope: scope),
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(PersistedTranscript.self, from: data)
        else { return [] }
        return decoded.items.map { persisted in
            AssistantChatItem(
                role: persisted.role == "assistant" ? .assistant : .user,
                text: persisted.text,
                excerpts: persisted.excerpts.map {
                    RetrievedExcerpt(
                        documentID: $0.documentID,
                        documentTitle: $0.documentTitle,
                        sectionTitle: $0.sectionTitle,
                        text: $0.text,
                        wasTruncated: $0.wasTruncated,
                        score: $0.score
                    )
                },
                isThinking: false,
                phase: .searching,
                isUngrounded: persisted.isUngrounded,
                wasStopped: persisted.wasStopped || !persisted.complete,
                hitTokenLimit: persisted.hitTokenLimit,
                tokensPerSecond: persisted.tokensPerSecond,
                tokenCount: persisted.tokenCount
            )
        }
    }

    /// Persists a transcript snapshot. An item whose id is passed as
    /// `inFlightID` is the one still being generated into: it is stored
    /// without a completion marker, so a restore re-marks it as stopped.
    static func save(scope: AssistantScope, items: [AssistantChatItem], inFlightID: UUID? = nil) {
        let snapshot = PersistedTranscript(items: items.map { item in
            PersistedChatItem(
                role: item.role == .assistant ? "assistant" : "user",
                text: item.text,
                excerpts: (item.excerpts ?? []).map {
                    PersistedExcerpt(
                        documentID: $0.documentID,
                        documentTitle: $0.documentTitle,
                        sectionTitle: $0.sectionTitle,
                        text: $0.text,
                        wasTruncated: $0.wasTruncated,
                        score: $0.score
                    )
                },
                isUngrounded: item.isUngrounded,
                wasStopped: item.wasStopped,
                hitTokenLimit: item.hitTokenLimit,
                tokensPerSecond: item.tokensPerSecond,
                tokenCount: item.tokenCount,
                complete: item.id != inFlightID
            )
        })
        guard let url = transcriptURL(scope: scope) else { return }
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.sortedKeys]
            let data = try encoder.encode(snapshot)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: [.atomic])
        } catch {
            // A cache miss on next launch is an acceptable degradation.
        }
    }

    /// One JSON file per scope under Application Support. The scope key is
    /// the drug folder name (already filesystem-safe); it is sanitized
    /// defensively so a crafted name could never escape the directory.
    private static func transcriptURL(scope: AssistantScope) -> URL? {
        guard let base = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        else { return nil }
        let dir = base.appendingPathComponent("AssistantTranscripts", isDirectory: true)
        switch scope {
        case .libraryWide:
            return dir.appendingPathComponent("library.json")
        case .drug(let entry):
            let safe = entry.folderName
                .replacingOccurrences(of: "/", with: "-")
                .replacingOccurrences(of: ":", with: "-")
            guard !safe.isEmpty else { return nil }
            return dir.appendingPathComponent("\(safe).json")
        }
    }
}