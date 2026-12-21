import Foundation

// MARK: - Prompt types

/// A fully assembled, grounded prompt plus the excerpts it cites — the UI uses
/// `excerpts` to render the collapsible "Sources" list next to the answer.
///
/// No system/default prompt is attached: the model is a tuned medical AI
/// and the excerpt context alone is sent, so no prompt tokens are spent
/// on instructions the model already has. `isUngrounded` (not prompt text)
/// is how the UI badges answers that had no reference text to ground on.
public struct GroundedPrompt: Sendable {
    public let userPrompt: String
    /// Positionally labeled (S1…Sn), identical order to what appears in
    /// `userPrompt`. Empty for ungrounded prompts.
    public let excerpts: [RetrievedExcerpt]
    /// True when no reference text matched the question: the model answers
    /// from general knowledge. The UI renders a distinct badge from this flag.
    public let isUngrounded: Bool

    public init(userPrompt: String, excerpts: [RetrievedExcerpt], isUngrounded: Bool = false) {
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

/// Assembles the user prompt for a grounded question: the ranked
/// reference excerpts plus the question. No system/default prompt is
/// sent — the model is a tuned medical AI, so excerpt context alone
/// is the prompt (see `GroundedPrompt`).
public enum GroundingPromptBuilder {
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
    /// the model answers from general knowledge (`isUngrounded == true`,
    /// badged by the UI), instead of refusing.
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
        // Excerpts + question only: no instruction boilerplate — the
        // tuned model is expected to answer from the supplied context.
        let userPrompt = """
        Reference excerpts:

        \(blocks.joined(separator: "\n"))

        Question: \(effectiveQuestion)
        """

        return GroundedPrompt(userPrompt: userPrompt, excerpts: excerpts)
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