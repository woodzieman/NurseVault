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
}

// MARK: - Ask sheet

/// One message in the grounded chat transcript. `excerpts` is attached to
/// assistant replies so the UI can always show what the model was allowed to
/// use — citations are structural, not decorative.
struct AssistantChatItem: Identifiable {
    enum Role { case user, assistant }
    let id = UUID()
    let role: Role
    var text: String
    var excerpts: [RetrievedExcerpt]?
    /// True while retrieval/generation has not produced the first token yet —
    /// renders a "Thinking…" indicator instead of an empty bubble.
    var isThinking = false
    /// True when no bundled reference matched: the answer came from the model's
    /// general knowledge. Renders a labeled badge under the message.
    var isUngrounded = false
    /// Decode throughput of the finished answer, from GenerationMetrics.
    var tokensPerSecond: Double?
    /// Total tokens generated for this answer.
    var tokenCount: Int?
}

/// Grounded Q&A scoped to a single drug monograph. Each question is answered
/// from freshly retrieved sections of *this* drug's bundled reference text.
/// When retrieval finds nothing relevant, the model still answers — from its
/// general knowledge — but states that it did so, and the UI badges the message.
struct AskAboutDrugSheet: View {
    @Environment(DrugLibrary.self) private var drugs
    @ObservationIgnored private let controller = AssistantController.shared

    let entry: DrugEntry

    @State private var items: [AssistantChatItem] = []
    @State private var input = ""
    @State private var isBusy = false
    @State private var errorMessage: String?

    private var provider: DrugMonographProvider { DrugMonographProvider(library: drugs, entry: entry) }

    var body: some View {
        VStack(spacing: 0) {
            switch controller.modelState {
            case .notDownloaded, .loading, .failed:
                modelSetupPanel
            case .loaded:
                chatPanel
            }
        }
        .navigationTitle("Ask about \(entry.drugName)")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Done") { dismiss() }
            }
        }
        .task(id: controller.modelState) {
            // Auto-load on first appearance when a model file is available
            // (bundled copy or a previous verified download).
            if case .notDownloaded = controller.modelState, ModelDownloader.resolvedModelURL() != nil {
                _ = try? await controller.ensureModelLoaded()
            }
        }
    }

    @Environment(\.dismiss) private var dismiss

    // MARK: Model setup

    private var modelSetupPanel: some View {
        VStack(spacing: 16) {
            switch controller.modelState {
            case .notDownloaded:
                modelDownloadSection
            case .loading:
                ContentUnavailableView(
                    "Loading AI Model…",
                    systemImage: "brain.head.profile",
                    description: Text("Preparing \(Self.modelSizeText) model for private, on-device answers.")
                )
            case .loaded:
                EmptyView() // Should never reach here in this panel.
            case .failed(let message):
                ContentUnavailableView(
                    "Model Failed to Load",
                    systemImage: "exclamationmark.triangle",
                    description: Text(message)
                )
                Button("Retry") {
                    Task { _ = try? await controller.ensureModelLoaded() }
                }
                .buttonStyle(.borderedProminent)
            }

            disclaimer
        }
        .padding()
    }

    /// Shown when no model file is available: offers the one-time, verified
    /// download and reflects its progress. `controller.downloader` is
    /// @Observable, so this panel updates as bytes arrive.
    @ViewBuilder
    private var modelDownloadSection: some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "AI Model Not Downloaded",
                systemImage: "arrow.down.circle",
                description: Text("Fetch the on-device model once (\(Self.modelSizeText)). Answers stay private — inference runs entirely on this device.")
            )
            switch controller.downloader.state {
            case .idle:
                Button("Download Model (\(Self.modelSizeText))") { controller.startModelDownload() }
                    .buttonStyle(.borderedProminent)
            case .downloading(let fraction, let bytes, let rate, let eta):
                ProgressView(value: fraction) {
                    Text(String(format: "Downloading… %.0f%%", fraction * 100))
                }
                Text(modelDownloadStatusLine(bytesReceived: bytes, rateBytesPerSec: rate, etaSeconds: eta))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Cancel", role: .destructive) { controller.downloader.cancel() }
            case .completed:
                ProgressView("Model verified — loading…")
            case .failed(let message):
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                Button("Retry Download") { controller.startModelDownload() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }

    // MARK: Chat

    private var chatPanel: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if items.isEmpty {
                            ContentUnavailableView(
                                "Ask about \(entry.drugName)",
                                systemImage: "sparkles",
                                description: Text("Questions are answered only from this drug's bundled reference text, with sources shown.")
                            )
                        }
                        ForEach(items) { item in
                            messageRow(item).id(item.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: items.count) { _, _ in
                    if let last = items.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            if let errorMessage {
                Text(errorMessage).font(.caption).foregroundStyle(.red).padding(.horizontal)
            }

            Divider()
            HStack {
                TextField("e.g. maximum dose in renal impairment?", text: $input, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)
                Button("Ask") { send() }
                    .disabled(isBusy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            disclaimer
        }
    }

    private var disclaimer: some View {
        Text("Experimental on-device AI. Answers are grounded in the bundled monograph text; when nothing matches, the model answers from general knowledge and says so. Verify doses and guidance against the full reference and facility protocol.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal)
            .padding(.bottom, 6)
    }

    @ViewBuilder
    private func messageRow(_ item: AssistantChatItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.role == .user ? "You" : "Assistant")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            if item.role == .assistant && item.text.isEmpty && item.isThinking {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Thinking…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            } else {
                Text(item.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(item.role == .user ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 10))
            }
            if item.role == .assistant {
                if item.isUngrounded {
                    Label("Answered from general knowledge — not the app's references. Verify independently.",
                          systemImage: "exclamationmark.bubble")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
                if let tps = item.tokensPerSecond, tps > 0 {
                    Text(String(format: "⚡ %.1f tok/s · %d tokens", tps, item.tokenCount ?? 0))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            if let excerpts = item.excerpts, !excerpts.isEmpty {
                sourcesDisclosure(excerpts)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sourcesDisclosure(_ excerpts: [RetrievedExcerpt]) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(excerpts.enumerated()), id: \.offset) { index, excerpt in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("[\(RetrievedExcerpt.label(for: index))] \(excerpt.documentTitle)"
                             + (excerpt.sectionTitle.map { " — \($0)" } ?? ""))
                            .font(.caption.bold())
                        Text(excerpt.text)
                            .font(.caption)
                            .textSelection(.enabled)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 4)
        } label: {
            Label("Sources (\(excerpts.count))", systemImage: "text.book.closed")
                .font(.caption)
        }
    }

    // MARK: Actions

    private static let modelSizeText = "≈3.3 GB"

    private func send() {
        let question = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isBusy else { return }
        input = ""
        errorMessage = nil
        items.append(AssistantChatItem(role: .user, text: question))

        isBusy = true
        Task {
            defer { isBusy = false }
            do {
                // 1. Retrieve + assemble the prompt. When nothing relevant is
                //    found, the result is an ungrounded prompt: the model answers
                //    from general knowledge and states that it did so.
                var service = GroundingService(provider: provider)
                // MedGemma 2 uses native tool calling and does not leak chain-of-thought,
                // but Qwen3-family models do; keep the flag for future model swaps.
                service.disableThinking = controller.disableThinkingForCurrentModel
                let prompt = await service.groundedPrompt(for: question)

                // 2. Attach sources (when any) up front so they render while
                //    streaming; the thinking indicator shows until first token.
                items.append(AssistantChatItem(
                    role: .assistant, text: "", excerpts: prompt.excerpts,
                    isThinking: true, isUngrounded: prompt.isUngrounded))
                let assistantIndex = items.count - 1

                // 3. Stream the answer. Single-turn grounding: each question is
                //    retrieved fresh; earlier turns are not fed back (avoids
                //    stale context and keeps prompts small on a 2B model).
                var streamed = ""
                var sinceFlush = 0
                var firstToken = true
                for try await event in await controller.engine.generate(
                    messages: [
                        ChatMessage(role: "system", content: prompt.systemPrompt),
                        ChatMessage(role: "user", content: prompt.userPrompt)
                    ],
                    maxTokens: GroundingSampling.maxTokens,
                    temperature: GroundingSampling.temperature
                ) {
                    switch event {
                    case .token(let piece):
                        if firstToken {
                            updateAssistant(at: assistantIndex, thinking: false)
                            firstToken = false
                        }
                        streamed += piece
                        sinceFlush += 1
                        // Throttle UI updates (~every 6 tokens) to keep scrolling smooth.
                        if sinceFlush >= 6 {
                            updateAssistant(at: assistantIndex, text: streamed)
                            sinceFlush = 0
                        }
                    case .metrics(let metrics):
                        updateAssistant(
                            at: assistantIndex,
                            tokPerSec: metrics.decodeTokPerSec,
                            tokenCount: metrics.generatedTokens)
                    }
                }
                updateAssistant(at: assistantIndex, text: streamed)
            } catch {
                errorMessage = "Generation failed: \(error.localizedDescription)"
            }
        }
    }

    private func updateAssistant(
        at index: Int,
        text: String? = nil,
        thinking: Bool? = nil,
        tokPerSec: Double? = nil,
        tokenCount: Int? = nil
    ) {
        guard items.indices.contains(index) else { return }
        if let text { items[index].text = text }
        if let thinking { items[index].isThinking = thinking }
        if let tokPerSec { items[index].tokensPerSecond = tokPerSec }
        if let tokenCount { items[index].tokenCount = tokenCount }
    }
}

/// One-line model-download status: bytes received, current smoothed speed,
/// and estimated time remaining once ~2 s of samples exist (audit §5 D-19).
/// Shared by both assistant surfaces until the chat UI is extracted (F13).
func modelDownloadStatusLine(bytesReceived: Int64, rateBytesPerSec: Double, etaSeconds: Double) -> String {
    var text = String(format: "%.2f GB received", Double(bytesReceived) / 1_073_741_824)
    if rateBytesPerSec > 0 {
        text += String(format: " · %.1f MB/s", rateBytesPerSec / 1_048_576)
    }
    if etaSeconds >= 0 {
        let total = Int(etaSeconds.rounded())
        text += total >= 60
            ? String(format: " · ~%d min left", total / 60)
            : " · ~\(total) s left"
    }
    text += " · resumes where it left off"
    return text
}

