import Foundation

// MARK: - Prompt types

/// A fully assembled, grounded prompt plus the excerpts it cites — the UI uses
/// `excerpts` to render the collapsible "Sources" list next to the answer.
public struct GroundedPrompt: Sendable {
    public let systemPrompt: String
    public let userPrompt: String
    /// Positionally labeled (S1…Sn), identical order to what appears in
    /// `userPrompt`. Empty for ungrounded prompts.
    public let excerpts: [RetrievedExcerpt]
    /// True when no reference text matched the question: the model answers
    /// from general knowledge and is instructed to say so in its reply.
    /// The UI renders a distinct badge from this flag.
    public let isUngrounded: Bool

    public init(systemPrompt: String, userPrompt: String, excerpts: [RetrievedExcerpt], isUngrounded: Bool = false) {
        self.systemPrompt = systemPrompt
        self.userPrompt = userPrompt
        self.excerpts = excerpts
        self.isUngrounded = isUngrounded
    }
}

/// Sampling settings appropriate for grounded answers. Grounding wants
/// determinism, not creativity; callers pass these to `LlamaEngine.generate`.
public enum GroundingSampling {
    public static let temperature: Float = 0.3
    public static let maxTokens: Int = 512
}

// MARK: - Builder

/// Assembles the system + user prompts for a grounded question.
///
/// Safety contract (mirrored in the system prompt text):
/// - The model may use ONLY the provided excerpts.
/// - If the excerpts don't cover the question, it must say so instead of guessing.
/// - Doses/rates/lab values must be quoted exactly — never rounded or converted.
/// - Every statement sourced from an excerpt carries its [S#] label.
public enum GroundingPromptBuilder {
    public static let systemPrompt = """
    You are a clinical reference assistant built into a nursing reference app. \
    You answer strictly from the reference excerpts provided with each question.

    Rules:
    1. Prefer the information in the excerpt blocks. Answer from outside knowledge \
    only for the parts the excerpts do not cover.
    2. Cite the excerpt labels you used (for example [S1]) inline after each \
    statement taken from them.
    3. For any part of your answer NOT supported by the excerpts, begin that part \
    with the exact phrase "(general knowledge — not in the bundled references)" \
    and do not attach a citation to it.
    4. Quote doses, rates, intervals, and lab values exactly as written in the \
    excerpts; never round, convert units, or infer numbers. Numbers you give from \
    general knowledge must be flagged as approximate and institution-dependent.
    5. Be concise: short paragraphs or bullets, no preamble, no sign-off.

    The reader is a nurse who will verify against the full monograph; your job is \
    to surface the relevant reference text accurately, not to replace clinical judgment.
    """

    /// System prompt for questions with NO matching reference text. The model \
    /// answers from general knowledge but must state that it did so — the app's \
    /// grounding-first contract, with an explicit, labeled fallback.
    public static let fallbackSystemPrompt = """
    You are a clinical reference assistant built into a nursing reference app. \
    The app's bundled references had nothing relevant for this question, so you \
    are answering from your general medical knowledge.

    Rules:
    1. Begin your reply with exactly this sentence: \
    "The bundled references don't cover this — answering from general knowledge."
    2. After that sentence, answer the question helpfully and accurately from \
    general knowledge.
    3. Do not attach excerpt citations — there are no reference sources for \
    this answer. Flag doses, rates, and values that vary by institution or \
    protocol as approximate.
    4. Be concise: short paragraphs or bullets, no sign-off.

    The reader is a nurse who will verify independently; make clear that this \
    answer is general knowledge rather than reference text.
    """

    /// System prompt for general-knowledge-only mode: the user has turned the
    /// app's references off (chat header / Settings → AI Assistant), so no
    /// retrieval ran and no excerpts exist. Unlike `fallbackSystemPrompt`
    /// (retrieval found nothing), this mode must not claim the bundled
    /// references were consulted or came up empty — they were never used.
    public static let generalKnowledgeSystemPrompt = """
    You are a clinical reference assistant built into a nursing reference app. \
    The user has turned the app's bundled references off, so you are answering \
    purely from your general medical knowledge.

    Rules:
    1. Answer the question helpfully and accurately from general knowledge.
    2. Do not cite or claim to consult any reference sources — none were \
    provided with this question.
    3. Flag doses, rates, intervals, and lab values that vary by institution \
    or protocol as approximate, and remind the reader to verify against the \
    full reference and facility protocol.
    4. Be concise: short paragraphs or bullets, no sign-off.

    The reader is a nurse who will verify independently; make clear that this \
    answer is general knowledge rather than reference text.
    """

    /// Hybrid-reasoning models (Qwen3 family) otherwise leak chain-of-thought
    /// into the answer — "1. Analyze the Request…" can consume the entire token
    /// budget before any content is produced. Appending this suffix to a user
    /// turn switches them to direct-answer mode.
    public static let noThinkingSuffix = "/no_think"

    /// True when a model file belongs to a family that needs explicit
    /// `/no_think` control (decided by filename, e.g. "Qwen3.5-2B-Q4_K_M.gguf").
    public static func modelRequiresNoThinking(modelFileName: String) -> Bool {
        let lower = modelFileName.lowercased()
        return lower.contains("qwen3")
    }

    /// Builds the prompt from ranked excerpts. When `excerpts` is empty (or all
    /// below the relevance threshold) the result is an **ungrounded** prompt:
    /// the model answers from general knowledge and states that it did so
    /// (`isUngrounded == true`), instead of refusing.
    ///
    /// - Parameter disableThinking: Appends the `/no_think` control suffix to the
    ///   question for models that leak reasoning otherwise (see
    ///   `modelRequiresNoThinking(modelFileName:)`).
    public static func build(
        question: String,
        excerpts: [RetrievedExcerpt],
        disableThinking: Bool = false
    ) -> GroundedPrompt {
        guard !excerpts.isEmpty else {
            var fallbackQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
            if disableThinking { fallbackQuestion += " \(noThinkingSuffix)" }
            return GroundedPrompt(
                systemPrompt: fallbackSystemPrompt,
                userPrompt: "Question: \(fallbackQuestion)",
                excerpts: [],
                isUngrounded: true
            )
        }

        var blocks: [String] = []
        for (index, excerpt) in excerpts.enumerated() {
            let label = RetrievedExcerpt.label(for: index)
            let sectionName = excerpt.sectionTitle.map { " — \($0)" } ?? ""
            blocks.append("""
            [\(label)] Source: \(excerpt.documentTitle)\(sectionName)
            \(excerpt.text)
            """)
        }

        var effectiveQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        if disableThinking {
            effectiveQuestion += " \(noThinkingSuffix)"
        }
        let userPrompt = """
        Reference excerpts:

        \(blocks.joined(separator: "\n"))

        Question: \(effectiveQuestion)

        Answer using only the excerpts above, citing [S#] labels as instructed.
        """

        return GroundedPrompt(systemPrompt: systemPrompt, userPrompt: userPrompt, excerpts: excerpts)
    }

    /// Builds a prompt for general-knowledge-only mode (the "use app data"
    /// toggle is off): no retrieval runs, no excerpts exist, and the result
    /// carries `isUngrounded == true` so the UI badges the answer as general
    /// knowledge with no sources.
    ///
    /// - Parameter disableThinking: Appends the `/no_think` control suffix to
    ///   the question for models that leak reasoning otherwise (see
    ///   `modelRequiresNoThinking(modelFileName:)`).
    public static func buildGeneralKnowledge(
        question: String,
        disableThinking: Bool = false
    ) -> GroundedPrompt {
        var effectiveQuestion = question.trimmingCharacters(in: .whitespacesAndNewlines)
        if disableThinking { effectiveQuestion += " \(noThinkingSuffix)" }
        return GroundedPrompt(
            systemPrompt: generalKnowledgeSystemPrompt,
            userPrompt: "Question: \(effectiveQuestion)",
            excerpts: [],
            isUngrounded: true
        )
    }
}

// MARK: - Service

/// Orchestrates candidate retrieval → ranking → prompt assembly for one app
/// feature call. Stateless; safe to hold as a `let` anywhere (including actors).
public struct GroundingService: Sendable {
    public let provider: any ReferenceProviding
    public var config: RetrievalConfig
    public var candidateLimit: Int
    /// Forwarded to `GroundingPromptBuilder.build(disableThinking:)`; callers that
    /// know their model should set this via `modelRequiresNoThinking(modelFileName:)`.
    public var disableThinking: Bool

    public init(
        provider: any ReferenceProviding,
        config: RetrievalConfig = .default,
        candidateLimit: Int = defaultCandidateLimit,
        disableThinking: Bool = false
    ) {
        self.provider = provider
        self.config = config
        self.candidateLimit = candidateLimit
        self.disableThinking = disableThinking
    }

    /// Returns a grounded prompt for `question`. When no reference text clears
    /// the relevance threshold, the result is an ungrounded prompt
    /// (`isUngrounded == true`): the model answers from general knowledge and
    /// says so, rather than refusing.
    public func groundedPrompt(for question: String) async -> GroundedPrompt {
        let documents = await provider.candidateDocuments(for: question, limit: candidateLimit)
        guard !documents.isEmpty else {
            return GroundingPromptBuilder.build(
                question: question, excerpts: [], disableThinking: disableThinking)
        }
        let excerpts = SectionRanker.retrieve(question: question, documents: documents, config: config)
        return GroundingPromptBuilder.build(
            question: question,
            excerpts: excerpts,
            disableThinking: disableThinking
        )
    }
}