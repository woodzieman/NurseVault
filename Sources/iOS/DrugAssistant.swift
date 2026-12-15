import SwiftUI
import NurseVaultLLM

// MARK: - Provider adapter

/// Bridges one bundled drug monograph into the grounding layer as a single
/// candidate document. Parsing stays with `DrugLibrary` (single source of
/// truth); this type only reshapes its output for `SectionRanker`.
@MainActor
final class DrugMonographProvider: ReferenceProviding {
    private let library: DrugLibrary
    private let entry: DrugEntry

    init(library: DrugLibrary, entry: DrugEntry) {
        self.library = library
        self.entry = entry
    }

    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] {
        guard entry.hasInfo, let parsed = await library.detailedContent(for: entry) else { return [] }

        var sections: [ReferenceSection] = []
        if !parsed.summary.isEmpty {
            // The quick-reference block is dense with the facts nurses ask
            // about most (class, routes, overdose response, key considerations).
            let text = parsed.summary.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
            sections.append(ReferenceSection(title: "Nursing Quick-Reference Summary", text: text))
        }
        for section in parsed.sections {
            sections.append(ReferenceSection(title: section.title, text: section.content))
        }
        guard !sections.isEmpty else { return [] }

        return [ReferenceDocument(
            id: entry.folderName,
            title: entry.drugName,
            alternateNames: [entry.folderName] + entry.brandNames,
            sections: sections
        )]
    }
}

// MARK: - Shared assistant state

/// App-lifetime owner of the LLM engine and model download state. A singleton
/// keeps the (expensive-to-load) engine alive across sheet openings instead of
/// re-loading a 1.2 GB model per visit. C3 will add gating, backgrounding
/// unload, and device-tier model selection on top of this seam.
@MainActor
@Observable
final class AssistantController {
    static let shared = AssistantController()
    private init() {}

    /// Model download manager — active when the build does not bundle the
    /// model inline (the shipped app downloads it once, from GitHub Releases).
    let downloader = ModelDownloader()

    enum ModelState: Equatable {
        case notDownloaded
        case loading
        case loaded(URL)
        case failed(String)
    }

    private(set) var engine = LlamaEngine(contextSize: 4096)
    private(set) var modelState: ModelState = .notDownloaded

    /// Loads the model into the engine if needed. No-op (fast path) when
    /// already loaded. Prefers a model bundled in the app, falls back to a
    /// verified download in Application Support; throws `.notDownloaded` when
    /// neither exists — callers should then offer `startModelDownload()`.
    func ensureModelLoaded() async throws -> URL {
        if case .loaded(let url) = modelState { return url }
        guard let modelURL = ModelDownloader.resolvedModelURL() else {
            modelState = .notDownloaded
            throw ModelStateError.notDownloaded
        }
        modelState = .loading
        do {
            _ = try await engine.loadModel(at: modelURL)
            modelState = .loaded(modelURL)
            return modelURL
        } catch {
            modelState = .failed(error.localizedDescription)
            throw error
        }
    }

    /// Downloads the hosted model (~3.3 GB — user-initiated, resumable at
    /// part granularity, SHA-256 verified) and loads it when the transfer
    /// completes. Failure/cancel states surface through `downloader.state`.
    func startModelDownload() {
        Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await self.downloader.download()
                _ = try? await self.ensureModelLoaded()
            } catch {
                // downloader.state already shows .idle (cancelled) or
                // .failed (retryable) — the setup panel renders it.
            }
        }
    }

    /// Deletes the downloaded model from disk (audit §5 D-21, Settings row).
    /// A session that already has the model loaded keeps its in-memory copy
    /// until the app restarts — there is no engine-unload API yet (audit F8) —
    /// but the UI returns to the download offer either way.
    func deleteModel() async {
        await downloader.deleteStoredModel()
        switch modelState {
        case .loaded, .failed:
            modelState = .notDownloaded
        case .notDownloaded, .loading:
            break
        }
    }

    enum ModelStateError: Error { case notDownloaded }

    /// Whether the active model needs explicit `/no_think` prompting. Qwen3-family
    /// models otherwise burn the token budget on chain-of-thought meta-analysis.
    /// Respects the user's Settings toggle: when "Show reasoning steps" is on,
    /// the model is allowed to think even if the family would normally suppress it.
    var disableThinkingForCurrentModel: Bool {
        let userWantsThinking = UserDefaults.standard.bool(forKey: "assistant.thinking.enabled")
        if userWantsThinking { return false }
        if case .loaded(let url) = modelState {
            return GroundingPromptBuilder.modelRequiresNoThinking(modelFileName: url.lastPathComponent)
        }
        // Chat is only reachable once loaded; fall back to the bundled model's needs.
        return GroundingPromptBuilder.modelRequiresNoThinking(modelFileName: ModelDownloader.bundledModelName)
    }

    // MARK: - Single-generation lock (lifecycle FMEA F-PR-2)

    /// The one in-flight generation owner across all surfaces. The engine is
    /// a single shared, reentrant context: two both-alive surfaces would
    /// interleave `llama_memory_clear`/decode calls on the one context and
    /// corrupt both answers (lifecycle FMEA F-PR-2 residual risk — the
    /// onDisappear cancel only covers teardown, not a second surface
    /// starting its own generation while the first is still alive).
    @ObservationIgnored private var ownerTask: Task<Void, Never>?

    /// Takes over the generation slot: removes the previous owner (if any),
    /// cancels it, and returns it, so the caller can await its actual exit
    /// before its first decode call. A finished task completes immediately,
    /// so a stale slot is harmless — the next claimant's await returns at
    /// once, and at most one decode loop is ever alive on the engine.
    func claimGeneration() -> Task<Void, Never>? {
        let previous = ownerTask
        ownerTask = nil
        previous?.cancel()
        return previous
    }

    /// Registers the new owner. Called after the caller creates its task, so
    /// the slot always names the latest claimant; the claimant's own body
    /// then waits for the previous owner to exit before its first token.
    func setActiveGeneration(_ task: Task<Void, Never>) {
        ownerTask = task
    }
}

// MARK: - Ask sheet

/// Grounded Q&A scoped to a single drug monograph. Each question is answered
/// from freshly retrieved sections of *this* drug's bundled reference text.
/// When retrieval finds nothing relevant, the model still answers — from its
/// general knowledge — but states that it did so, and the UI badges the message.
///
/// The chat itself is the shared `AssistantChatView` (audit F13 — this sheet
/// and the AI Assistant tab are now one implementation); this type only
/// supplies the scope, title, and Done button.
struct AskAboutDrugSheet: View {
    let entry: DrugEntry

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        AssistantChatView(scope: .drug(entry))
            .navigationTitle("Ask about \(entry.drugName)")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
    }
}
