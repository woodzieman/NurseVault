import SwiftUI
import NurseVaultCore
import NurseVaultLLM

// MARK: - Scope

/// Where an `AssistantChatView` grounds its answers (audit F13: one shared
/// chat UI for both surfaces, parameterized by scope + presentation copy).
enum AssistantScope {
    /// The whole bundled library: drug monographs, Merck topics, DSM-5-TR,
    /// lab ranges, and PDF books (when the build ships them).
    case libraryWide
    /// A single drug monograph.
    case drug(DrugEntry)
}

// MARK: - Chat model

/// One message in the grounded chat transcript. `excerpts` is attached to
/// assistant replies so the UI can always show what the model was allowed to
/// use — citations are structural, not decorative.
struct AssistantChatItem: Identifiable {
    enum Role { case user, assistant }

    /// Retrieval vs. generation sub-phase of an in-progress answer
    /// (audit §5 B-6): users tolerate a 10 s wait when it is narrated.
    enum Phase { case searching, writing }

    let id = UUID()
    let role: Role
    var text: String
    var excerpts: [RetrievedExcerpt]?
    /// True while retrieval/generation has not produced the first token yet —
    /// renders a phase indicator instead of an empty bubble.
    var isThinking = false
    /// Which sub-phase a thinking answer is in (B-6).
    var phase: Phase = .searching
    /// True when no bundled reference matched: the answer came from the model's
    /// general knowledge. Renders a labeled badge under the message.
    var isUngrounded = false
    /// True when the user pressed Stop — the text above is partial (B-7).
    var wasStopped = false
    /// True when generation hit the token cap (or context window) without an
    /// end-of-generation token (C-12, engine side): the answer very likely
    /// ends mid-sentence, so the UI notes it and offers "Continue".
    var hitTokenLimit = false
    /// Decode throughput of the finished answer, from GenerationMetrics.
    var tokensPerSecond: Double?
    /// Total tokens generated for this answer.
    var tokenCount: Int?
}

/// Per-scope presentation copy. The two surfaces differ only in what they
/// ground over and how they label it — everything structural is shared.
private struct AssistantSurfaceConfig {
    let emptyTitle: String
    let emptyDescription: String
    let placeholder: String
    let modelSizeText: String
    let disclaimer: String
}

// MARK: - Shared chat surface

/// The grounded Q&A chat, shared by the AI Assistant tab (library-wide) and
/// the per-drug "Ask" sheet (audit F13 — the ~300 lines of duplicated chat UI
/// are now one implementation). Owns the model setup panel, the transcript,
/// the send/stop controls, and every assistant UX behavior:
///
/// - **B-6** phase-labeled progress ("Searching references…" → "Writing answer…")
/// - **B-7** Stop button during generation; the partial answer is kept and marked
/// - **C-9** confidence tier badge (strong/related/weak) under every grounded answer
/// - **C-11** tappable citations: a source row opens the full, untruncated text
/// - **C-12** truncation detection via `GenerationMetrics.hitTokenLimit`, with a
///   "Continue" action that replays the grounded prompt statelessly
/// - **C-13** multi-turn context (Settings → "Carry conversation context")
/// - **C-15** friendly failure copy with the technical detail kept visible and
///   a Retry action that reuses the question
/// - **C-16** one-tap follow-up suggestions under the latest answer
/// - **D-18** resume-aware download panel (pieces already on disk are named)
/// - **F10** the developer tok/s readout is gated behind a Settings toggle
struct AssistantChatView: View {
    let scope: AssistantScope

    /// GUI 5: the id of the zero-height sentinel below the transcript, so
    /// "scroll to bottom" also reveals the follow-up chips.
    private static let bottomAnchorID = "transcript-bottom"

    @Environment(DrugLibrary.self) private var drugs
    /// Siri/Shortcuts route bus (same instance App Intents enqueue onto).
    @Environment(AppRouter.self) private var router
    @Environment(MerckTopicLibrary.self) private var merckLibrary
    @Environment(DsmTopicLibrary.self) private var dsmLibrary
    @Environment(PdfBookLibrary.self) private var books
    @ObservationIgnored private let controller = AssistantController.shared

    /// F10: decode stats are a tuning signal, not clinical information.
    /// Settings → AI Assistant → "Show performance stats" (default off).
    @AppStorage("assistant.metrics.enabled") private var showPerformanceStats = false
    /// C-13: multi-turn context is on by default — the turns before the
    /// question are fed back with it unless the user turned this off
    /// (Settings → AI Assistant).
    @AppStorage(AssistantDefaults.conversationContextEnabled) private var carryContext = true
    /// Thinking control, shared with Settings → AI Assistant ("Show reasoning
    /// steps"): when on, models that support chain-of-thought (Qwen3 family)
    /// may reason before answering. Read per question in `send()` via
    /// `AssistantController.disableThinkingForCurrentModel`.
    @AppStorage("assistant.thinking.enabled") private var thinkingEnabled = false
    /// Whether answers are grounded in the app's bundled references. Off →
    /// general-knowledge-only mode: no retrieval runs, no citations, and every
    /// answer is badged ungrounded. Shared with Settings → AI Assistant.
    @AppStorage("assistant.useAppData.enabled") private var useAppData = true
    /// Focus of the conversation field — drives keyboard visibility so the
    /// transcript can minimize it (drag-to-dismiss + tap-to-dismiss).
    @FocusState private var inputFocused: Bool

    @State private var items: [AssistantChatItem] = []
    @State private var input = ""
    @State private var isBusy = false
    @State private var errorMessage: String?
    @State private var errorDetail: String?
    /// B-7: held so the Stop button can cancel mid-generation.
    @State private var generationTask: Task<Void, Never>?
    /// C-12: the grounded prompt of the latest answer, for stateless continuation.
    @State private var lastPrompt: GroundedPrompt?
    @State private var lastQuestion = ""
    /// C-11: the cited excerpt whose full text the source viewer is showing.
    @State private var sourceTarget: AssistantSource?
    /// "New chat" confirmation — clearing a transcript is destructive.
    @State private var showClearConfirm = false

    var body: some View {
        VStack(spacing: 0) {
            switch controller.modelState {
            case .notDownloaded, .loading, .failed:
                modelSetupPanel
            case .loaded:
                chatPanel
            }
        }
        .task {
            // F-PR-3: restore the persisted transcript on appear — chat state
            // is @State-only, so a termination while backgrounded would
            // otherwise lose it.
            items = AssistantTranscriptStore.load(scope: scope)
        }
        .task(id: controller.modelState) {
            // Auto-load on first appearance when a model file is available
            // (bundled copy or a previous verified download).
            if case .notDownloaded = controller.modelState, ModelDownloader.resolvedModelURL() != nil {
                _ = try? await controller.ensureModelLoaded()
            }
        }
        .onDisappear {
            // Lifecycle corrective action (LIFECYCLE_FMEA F-PR-2): a dismissed
            // Ask sheet or navigated-away surface must not leave the shared
            // engine decoding an answer nobody can see — it burns battery and
            // keeps the actor busy. Worse, if another surface starts its own
            // generation meanwhile, the two decode loops interleave
            // `llama_memory_clear`/decode calls on the one shared context
            // (the engine awaits between tokens, so it is reentrant) and
            // corrupt both answers. Cancelling here makes the teardown
            // deterministic; the task's cancellation path marks any partial
            // answer as stopped.
            generationTask?.cancel()
            // F-PR-3: snapshot the transcript while the State storage is
            // still alive — the task's own teardown runs after this callback,
            // once the storage may be released.
            persistTranscript(
                inFlightID: isBusy ? items.last(where: { $0.role == .assistant })?.id : nil)
        }
        .onAppear { consumeRoutedQuestion() }
        .onChange(of: router.routeID) { _, _ in consumeRoutedQuestion() }
    }

    private var config: AssistantSurfaceConfig {
        switch scope {
        case .libraryWide:
            AssistantSurfaceConfig(
                emptyTitle: "Ask about any drug, condition, or lab value",
                emptyDescription: "Questions are answered only from the bundled nursing references, with sources shown.",
                placeholder: "e.g. max dose of digoxin in renal impairment?",
                modelSizeText: "~3.3 GB",
                disclaimer: "Experimental on-device AI. Answers are grounded in the bundled references; when nothing matches, the model answers from general knowledge and says so. Verify doses and guidance against the full reference and facility protocol."
            )
        case .drug(let entry):
            AssistantSurfaceConfig(
                emptyTitle: "Ask about \(entry.drugName)",
                emptyDescription: "Questions are answered only from this drug's bundled reference text, with sources shown.",
                placeholder: "e.g. maximum dose in renal impairment?",
                modelSizeText: "≈3.3 GB",
                disclaimer: "Experimental on-device AI. Answers are grounded in the bundled monograph text; when nothing matches, the model answers from general knowledge and says so. Verify doses and guidance against the full reference and facility protocol."
            )
        }
    }

    /// The grounding provider for this scope. Built per question so it always
    /// sees current library state (the libraries are long-lived classes).
    @MainActor
    private func makeProvider() -> any ReferenceProviding {
        switch scope {
        case .libraryWide:
            return LibraryWideProvider(library: drugs, merck: merckLibrary, dsm: dsmLibrary, books: books)
        case .drug(let entry):
            return DrugMonographProvider(library: drugs, entry: entry)
        }
    }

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
                    description: Text("Preparing \(config.modelSizeText) model for private, on-device answers.")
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
    /// @Observable, so this panel updates as bytes arrive. When pieces from an
    /// interrupted download are already on disk, the panel says so and offers
    /// an explicit resume (audit D-18) — `startModelDownload()` skips verified
    /// pieces and continues the rest.
    @ViewBuilder
    private var modelDownloadSection: some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "AI Model Not Downloaded",
                systemImage: "arrow.down.circle",
                description: Text("Fetch the on-device model once (\(config.modelSizeText)). Answers stay private — inference runs entirely on this device.")
            )
            switch controller.downloader.state {
            case .idle:
                if let resume = controller.downloader.resumableDownload() {
                    Button("Resume Download (\(config.modelSizeText))") { controller.startModelDownload() }
                        .buttonStyle(.borderedProminent)
                    Text(String(
                        format: "%.1f of ~3.3 GB is already on disk (%d of %d pieces). "
                              + "Verified pieces are skipped; the rest resumes where it left off.",
                        Double(resume.bytesOnDisk) / 1_073_741_824,
                        resume.completedParts, resume.totalParts))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Button("Download Model (\(config.modelSizeText))") { controller.startModelDownload() }
                        .buttonStyle(.borderedProminent)
                }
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
            // C-13 / GUI 5: the conversation's control strip — context status,
            // the thinking / app-data toggles, and the transcript controls.
            // Always visible: it now owns the two answer-mode toggles, which
            // must stay reachable even in an empty conversation.
            chatHeader

            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if items.isEmpty {
                            ContentUnavailableView(
                                config.emptyTitle,
                                systemImage: "sparkles",
                                description: Text(config.emptyDescription)
                            )
                        }
                        ForEach(items) { item in
                            messageRow(item).id(item.id)
                        }
                        // C-16: one-tap follow-ups under the latest answer.
                        if !isBusy {
                            suggestionChips(followUpSuggestions)
                        }
                        // GUI 5: the scroll target sits below the chips, so
                        // "to bottom" reveals the whole latest turn.
                        Color.clear
                            .frame(height: 1)
                            .id(Self.bottomAnchorID)
                    }
                    .padding()
                }
                // Keyboard control: dragging the transcript down minimizes the
                // keyboard interactively (Messages-style), and tapping anywhere
                // in the transcript dismisses it outright, so the conversation
                // can be read full-screen. Buttons inside the transcript (sources,
                // Continue, chips) keep their own taps — a child gesture wins.
                .scrollDismissesKeyboard(.interactively)
                .onTapGesture { inputFocused = false }
                .overlay(alignment: .bottomTrailing) {
                    // GUI 5: jump-to-bottom when the user has scrolled up.
                    // (Yielding to the user's scroll — an auto-follow that
                    // stops when they scroll away — needs iOS 18
                    // onScrollPhaseChange; on iOS 17 the follow is
                    // unconditional while generating.)
                    if items.count > 2 && !isBusy {
                        Button {
                            withAnimation { scrollToBottom(proxy) }
                        } label: {
                            Image(systemName: "chevron.down")
                                .font(.subheadline.bold())
                                .frame(width: 30, height: 30)
                                .background(.thinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .padding(.trailing, 12)
                        .padding(.bottom, 8)
                        .accessibilityLabel("Scroll to bottom")
                    }
                }
                .onChange(of: items.count) { _, _ in
                    scrollToBottom(proxy)
                }
                .onChange(of: items.last?.text) { _, _ in
                    // GUI 5: the message count doesn't change during
                    // streaming, so follow the answer on text changes instead.
                    guard isBusy else { return }
                    scrollToBottom(proxy)
                }
            }

            errorBanner

            Divider()
            HStack {
                TextField(config.placeholder, text: $input, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .focused($inputFocused)
                    .onSubmit { send() }
                if isBusy {
                    // B-7: the engine checks Task.isCancelled between tokens and
                    // chunks, so Stop lands within a second or two.
                    Button("Stop", role: .cancel) { generationTask?.cancel() }
                } else {
                    Button("Ask") { send() }
                        .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .padding()
            // The disclaimer stays until the first message, then drops so the
            // transcript gets the reading space (its terms are still shown on
            // the setup panel before the chat is ever used, and per-answer
            // badges keep the "verify independently" message where it counts).
            if items.isEmpty {
                disclaimer
            }
        }
        .sheet(item: $sourceTarget) { source in
            AssistantSourceView(source: source)
        }
        .confirmationDialog(
            "Start a new chat?",
            isPresented: $showClearConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear Transcript", role: .destructive) { startNewChat() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The current transcript will be removed from this device. Your references, the model, and vault data are not affected.")
        }
    }

    /// C-13 / GUI 5: the context indicator tells the user that earlier turns
    /// are feeding the model; "New chat" clears the transcript through the
    /// existing persistence path.
    ///
    /// The two pill toggles set the answer mode for the *next* question:
    /// "Thinking" (shared key with Settings → AI Assistant) and "Use app data"
    /// (grounding against the bundled references on/off — off answers purely
    /// from general knowledge and badges every answer accordingly).
    private var chatHeader: some View {
        HStack(spacing: 8) {
            if carryContext {
                Label("Following last 3 turns", systemImage: "bubble.left.and.bubble.right")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Toggle(isOn: $thinkingEnabled) {
                Label("Thinking", systemImage: "brain")
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .font(.caption2)
            Toggle(isOn: $useAppData) {
                Label("Use app data", systemImage: "books.vertical")
            }
            .toggleStyle(.button)
            .controlSize(.small)
            .font(.caption2)
            if !items.isEmpty {
                Button {
                    showClearConfirm = true
                } label: {
                    Label("New chat", systemImage: "square.and.pencil")
                        .font(.caption)
                }
                .buttonStyle(.plain)
                .disabled(isBusy)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
    }

    /// C-15: human copy first, technical detail kept (for support), Retry
    /// reuses the question — it was never lost. Extracted into its own
    /// @ViewBuilder: nested `if let` shorthand bindings inside the large
    /// chatPanel ViewBuilder trip a Swift 6.4 type-checker assertion
    /// (TypeCheckDecl.cpp:2766 "Querying VarDecl's type before type-checking
    /// parent stmt"), so the bindings here are explicit and shallow.
    @ViewBuilder
    private var errorBanner: some View {
        if let error = errorMessage {
            VStack(alignment: .leading, spacing: 6) {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundStyle(.red)
                if let detail = errorDetail {
                    Text(detail)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Button("Retry") {
                    errorMessage = nil
                    errorDetail = nil
                    send(retry: true)
                }
                .font(.caption)
            }
            .padding(.horizontal)
        }
    }

    private var disclaimer: some View {
        Text(config.disclaimer)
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
                    // B-6: narrate the phase instead of a silent "Thinking…".
                    Text(item.phase == .searching ? "Searching references…" : "Writing answer…")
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
                // C-9: name the match strength in words and a tint, derived
                // from the top retrieval score — the badge is a property of
                // the answer, never a UI decoration.
                if let excerpts = item.excerpts, !excerpts.isEmpty {
                    tierBadge(for: excerpts)
                }
                if item.wasStopped {
                    Label("Stopped — the answer above is partial.", systemImage: "stop.circle")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                // C-12: never let a truncated answer look complete.
                if item.hitTokenLimit {
                    Label("Answer reached the length limit — it may be cut off.",
                          systemImage: "text.badge.plus")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    if item.id == items.last?.id && !isBusy && !item.text.isEmpty {
                        Button("Continue") { continueLastAnswer() }
                            .font(.caption)
                    }
                }
                // F10: developer metrics behind a Settings toggle (default off).
                if showPerformanceStats, let tps = item.tokensPerSecond, tps > 0 {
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
                        // C-11: the header row is the tap target — one tap
                        // opens the full, untruncated text. The excerpt below
                        // stays selectable, so copying and opening never
                        // fight over the same gesture.
                        Button {
                            sourceTarget = AssistantSource(excerpt: excerpt, position: index)
                        } label: {
                            HStack(spacing: 4) {
                                Text("[\(RetrievedExcerpt.label(for: index))] \(excerpt.documentTitle)"
                                     + (excerpt.sectionTitle.map { " — \($0)" } ?? ""))
                                    .font(.caption.bold())
                                Spacer(minLength: 0)
                                Image(systemName: "arrow.up.right.square")
                                .accessibilityHidden(true)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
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

    /// Consumes a question enqueued by AskAssistantIntent (Siri/Shortcuts).
    /// Only the library-wide chat accepts routed questions — the drug-card
    /// assistant (`.drug` scope) must never hijack a global route.
    private func consumeRoutedQuestion() {
        guard case .libraryWide = scope else { return }
        guard let question = router.consumeAssistantQuestion() else { return }
        guard !isBusy else {
            // Mid-generation: prefill and let the user send manually
            // rather than dropping the question.
            input = question
            return
        }
        input = question
        send()
    }

    /// Asks `question` (or re-asks the last one on retry). Retrieval is
    /// per-question either way; when "Carry conversation context" is on
    /// (on by default), the turns before the question are fed back with it
    /// (C-13).
    private func send(retry: Bool = false) {
        guard !isBusy else { return }
        let question = retry
            ? lastQuestion
            : input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty else { return }
        if !retry { input = "" }
        errorMessage = nil
        errorDetail = nil
        if !retry {
            items.append(AssistantChatItem(role: .user, text: question))
        }
        lastQuestion = question
        // F-PR-3: the question must survive a termination before the first
        // token, so snapshot the transcript as it is handed to the engine.
        persistTranscript()

        isBusy = true
        // Single-generation lock (lifecycle FMEA F-PR-2): take the engine
        // from the previous owner — cancel its task and wait for its actual
        // exit before the first token, so the two decode loops never share
        // the reentrant context (the engine awaits between tokens, so it is
        // reentrant and interleaved calls corrupt both answers).
        let previous = controller.claimGeneration()
        let task = Task { @MainActor in
            defer {
                isBusy = false
                generationTask = nil
                // A cancelled task's snapshot is already on disk (onDisappear
                // persists while the State storage is still alive, and the
                // throttled saves cover termination mid-answer), so only a
                // clean finish re-snapshots.
                if !Task.isCancelled {
                    persistTranscript()
                }
            }
            if let previous {
                _ = await previous.value
                // The takeover wait is itself cancellable: if this surface was
                // torn down while waiting, stop before the first token.
                guard !Task.isCancelled else { return }
            }
            do {
                // 1. Retrieve + assemble the prompt (phase: searching). When
                //    nothing relevant is found, the result is an ungrounded
                //    prompt: the model answers from general knowledge and says
                //    so. With "Use app data" off, retrieval is skipped
                //    entirely: the question goes straight to the model as a
                //    general-knowledge prompt (badged ungrounded, no sources).
                let prompt: GroundedPrompt
                if useAppData {
                    var service = GroundingService(provider: makeProvider())
                    service.disableThinking = controller.disableThinkingForCurrentModel
                    prompt = await service.groundedPrompt(for: question)
                } else {
                    prompt = GroundingPromptBuilder.buildGeneralKnowledge(
                        question: question,
                        disableThinking: controller.disableThinkingForCurrentModel)
                }
                try Task.checkCancellation()

                // 2. Attach sources (when any) up front so they render while
                //    streaming; the phase indicator shows until first token.
                items.append(AssistantChatItem(
                    role: .assistant, text: "", excerpts: prompt.excerpts,
                    isThinking: true, phase: .writing, isUngrounded: prompt.isUngrounded))
                let assistantIndex = items.count - 1
                lastPrompt = prompt

                // 3. Stream the answer.
                var messages: [ChatMessage] = [
                    ChatMessage(role: "system", content: prompt.systemPrompt)
                ]
                if carryContext {
                    // C-13: multi-turn context (on by default) — the turns
                    // before the question being asked, each side truncated and
                    // capped so the prompt stays small on a 2B model.
                    messages.append(contentsOf: conversationHistory())
                }
                messages.append(ChatMessage(role: "user", content: prompt.userPrompt))

                var streamed = ""
                var sinceFlush = 0
                var sincePersist = 0
                var firstToken = true
                for try await event in await controller.engine.generate(
                    messages: messages,
                    maxTokens: GroundingSampling.maxTokens,
                    temperature: GroundingSampling.temperature
                ) {
                    try Task.checkCancellation()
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
                        // F-PR-3: snapshot the partial answer on a coarser
                        // cadence (~every 24 tokens) so a termination
                        // mid-generation restores the question and the answer
                        // so far, marked as stopped.
                        sincePersist += 1
                        if sincePersist >= 24 {
                            persistTranscript(inFlightID: items[assistantIndex].id)
                            sincePersist = 0
                        }
                    case .metrics(let metrics):
                        updateAssistant(
                            at: assistantIndex,
                            tokPerSec: metrics.decodeTokPerSec,
                            tokenCount: metrics.generatedTokens,
                            hitTokenLimit: metrics.hitTokenLimit)
                    }
                }
                updateAssistant(at: assistantIndex, text: streamed)
                if Task.isCancelled {
                    // B-7: the engine exits its loop cleanly on cancellation —
                    // keep the partial answer and mark it.
                    updateAssistant(at: assistantIndex, wasStopped: true)
                }
            } catch {
                if Task.isCancelled || error is CancellationError {
                    markStoppedIfNeeded()
                } else {
                    // C-15: friendly copy; the technical string stays visible
                    // (small, selectable) and Retry reuses the question.
                    errorMessage = "The model ran into a problem while answering. Your question wasn't lost — tap Retry to try again."
                    errorDetail = error.localizedDescription
                }
            }
        }
        controller.setActiveGeneration(task)
        generationTask = task
    }

    /// Continues an answer that hit the token limit (C-12). The engine is
    /// single-turn by design, so continuation is stateless: replay the grounded
    /// prompt with the partial answer as an assistant turn plus an explicit
    /// resume instruction. No KV history, no stale context.
    private func continueLastAnswer() {
        guard let prompt = lastPrompt, !isBusy,
              let index = items.lastIndex(where: { $0.role == .assistant }),
              items[index].hitTokenLimit, !items[index].text.isEmpty else { return }
        let partial = items[index].text

        isBusy = true
        // Single-generation lock (lifecycle FMEA F-PR-2): take the engine
        // from the previous owner before the first token (see send()).
        let previous = controller.claimGeneration()
        let task = Task { @MainActor in
            defer {
                isBusy = false
                generationTask = nil
                if !Task.isCancelled {
                    persistTranscript()
                }
            }
            if let previous {
                _ = await previous.value
                guard !Task.isCancelled else { return }
            }
            do {
                var streamed = ""
                var sinceFlush = 0
                var sincePersist = 0
                for try await event in await controller.engine.generate(
                    messages: [
                        ChatMessage(role: "system", content: prompt.systemPrompt),
                        ChatMessage(role: "user", content: lastQuestion),
                        ChatMessage(role: "assistant", content: partial),
                        ChatMessage(role: "user", content: "Continue the answer above exactly from where it stopped. Do not repeat or restate anything already written — resume mid-sentence and finish the answer.")
                    ],
                    maxTokens: GroundingSampling.maxTokens,
                    temperature: GroundingSampling.temperature
                ) {
                    try Task.checkCancellation()
                    switch event {
                    case .token(let piece):
                        streamed += piece
                        sinceFlush += 1
                        if sinceFlush >= 6 {
                            updateAssistant(at: index, text: partial + streamed)
                            sinceFlush = 0
                        }
                        sincePersist += 1
                        if sincePersist >= 24 {
                            persistTranscript(inFlightID: items[index].id)
                            sincePersist = 0
                        }
                    case .metrics(let metrics):
                        updateAssistant(
                            at: index,
                            tokPerSec: metrics.decodeTokPerSec,
                            tokenCount: metrics.generatedTokens,
                            hitTokenLimit: metrics.hitTokenLimit)
                    }
                }
                updateAssistant(at: index, text: partial + streamed)
                if Task.isCancelled {
                    updateAssistant(at: index, wasStopped: true)
                }
            } catch {
                if Task.isCancelled || error is CancellationError {
                    updateAssistant(at: index, wasStopped: true)
                } else {
                    errorMessage = "The model ran into a problem while continuing. Your question wasn't lost — tap Retry to try again."
                    errorDetail = error.localizedDescription
                }
            }
        }
        controller.setActiveGeneration(task)
        generationTask = task
    }

    /// Persists a transcript snapshot (lifecycle FMEA F-PR-3). An item whose
    /// id is passed as `inFlightID` is the one still being generated into:
    /// it is stored without a completion marker, so a restore re-marks it as
    /// stopped (the app died or the surface was torn down mid-answer).
    private func persistTranscript(inFlightID: UUID? = nil) {
        AssistantTranscriptStore.save(scope: scope, items: items, inFlightID: inFlightID)
    }

    /// B-7 fallback marker for cancellations that land before (or during) the
    /// first flush of a new answer.
    private func markStoppedIfNeeded() {
        guard let index = items.lastIndex(where: { $0.role == .assistant && $0.isThinking }) else { return }
        updateAssistant(at: index, thinking: false, wasStopped: true)
    }

    private func updateAssistant(
        at index: Int,
        text: String? = nil,
        thinking: Bool? = nil,
        wasStopped: Bool? = nil,
        tokPerSec: Double? = nil,
        tokenCount: Int? = nil,
        hitTokenLimit: Bool? = nil
    ) {
        guard items.indices.contains(index) else { return }
        if let text { items[index].text = text }
        if let thinking { items[index].isThinking = thinking }
        if let wasStopped { items[index].wasStopped = wasStopped }
        if let tokPerSec { items[index].tokensPerSecond = tokPerSec }
        if let tokenCount { items[index].tokenCount = tokenCount }
        if let hitTokenLimit { items[index].hitTokenLimit = hitTokenLimit }
    }

    /// C-13: the conversation turns fed back with a new question when
    /// "Carry conversation context" is on — everything before the current
    /// question (the last user item). Budget-based, newest-first: up to 6
    /// messages (3 full turns), each truncated to 1,200 characters, with
    /// a 3,200-character total cap, so the prompt stays small on a 2B
    /// model without the old flat 3×800-char window forgetting the
    /// exchange the user is actually following up on.
    private func conversationHistory() -> [ChatMessage] {
        Self.historyMessages(from: items)
    }

    /// Pure, testable form of `conversationHistory()` (see its doc comment).
    static func historyMessages(from items: [AssistantChatItem]) -> [ChatMessage] {
        let currentIndex = items.lastIndex(where: { $0.role == .user }) ?? items.endIndex
        var selected: [AssistantChatItem] = []
        var usedChars = 0
        for item in items[..<currentIndex].filter({ !$0.text.isEmpty }).reversed() {
            guard selected.count < 6 else { break }
            let truncated = String(item.text.prefix(1_200))
            guard selected.isEmpty || usedChars + truncated.count <= 3_200 else { break }
            usedChars += truncated.count
            selected.append(item)
        }
        return selected.reversed().map { item in
            ChatMessage(
                role: item.role == .user ? "user" : "assistant",
                content: String(item.text.prefix(1_200))
            )
        }
    }

    /// C-16: the follow-up questions for the latest answer — built from the
    /// documents it actually cited, so a chip can never lead outside the
    /// grounding.
    private var followUpSuggestions: [String] {
        guard let last = items.last, last.role == .assistant else { return [] }
        return FollowUpSuggestions.forAnswer(excerpts: last.excerpts, asked: lastQuestion)
    }

    @ViewBuilder
    private func suggestionChips(_ suggestions: [String]) -> some View {
        if !suggestions.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(suggestions, id: \.self) { suggestion in
                    VaultChip(label: suggestion, icon: "questionmark.bubble") {
                        input = suggestion
                        send()
                    }
                }
            }
        }
    }

    /// C-9: the tier badge for one answer's excerpts.
    private func tierBadge(for excerpts: [RetrievedExcerpt]) -> some View {
        let tier = GroundingConfidence.tier(
            topScore: excerpts.map(\.score).max() ?? 0,
            hasExcerpts: true)
        return VaultBadge(icon: tier.icon, label: tier.label, tint: tier.tint)
            .accessibilityLabel("\(tier.label). \(tier.explanation)")
    }

    /// GUI 5: scroll the transcript to the sentinel below the chips, so one
    /// tap (or one auto-follow) reveals the whole latest turn.
    private func scrollToBottom(_ proxy: ScrollViewProxy) {
        proxy.scrollTo(Self.bottomAnchorID, anchor: .bottom)
    }

    /// "New chat": clears the transcript through the existing persistence
    /// path — an empty snapshot overwrites the saved file, so a relaunch
    /// also starts empty.
    private func startNewChat() {
        guard !isBusy else { return }
        items = []
        lastQuestion = ""
        lastPrompt = nil
        errorMessage = nil
        errorDetail = nil
        persistTranscript()
    }
}

/// One-line model-download status: bytes received, current smoothed speed,
/// and estimated time remaining once ~2 s of samples exist (audit §5 D-19).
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
