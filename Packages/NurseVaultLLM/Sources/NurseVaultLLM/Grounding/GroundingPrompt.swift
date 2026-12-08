import Foundation

// MARK: - Prompt types

/// A fully assembled, grounded prompt plus the excerpts it cites — the UI uses
/// `excerpts` to render the collapsible "Sources" list next to the answer.
public struct GroundedPrompt: Sendable {
    public let systemPrompt: String
    public let userPrompt: String
    /// Positionally labeled (S1…Sn), identical order to what appears in
    /// `userPrompt`.
    public let excerpts: [RetrievedExcerpt]

    public init(systemPrompt: String, userPrompt: String, excerpts: [RetrievedExcerpt]) {
        self.systemPrompt = systemPrompt
        self.userPrompt = userPrompt
        self.excerpts = excerpts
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
    1. Use ONLY the information in the excerpt blocks. Never add outside knowledge, \
    drug facts, or dosing guidance that is not present in the excerpts.
    2. If the excerpts do not contain enough information to answer, reply exactly: \
    "The bundled references don't cover this." Do not guess or extrapolate.
    3. Cite the excerpt labels you used (for example [S1]) inline after each \
    statement taken from them.
    4. Quote doses, rates, intervals, and lab values exactly as written in the \
    excerpts; never round, convert units, or infer numbers.
    5. Be concise: short paragraphs or bullets, no preamble, no sign-off.

    The reader is a nurse who will verify against the full monograph; your job is \
    to surface the relevant reference text accurately, not to replace clinical judgment.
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

    /// Builds the prompt from ranked excerpts. Returns nil when there is nothing
    /// to ground on — callers should show their "references don't cover this"
    /// fallback rather than asking the model an ungrounded question.
    ///
    /// - Parameter disableThinking: Appends the `/no_think` control suffix to the
    ///   question for models that leak reasoning otherwise (see
    ///   `modelRequiresNoThinking(modelFileName:)`).
    public static func build(
        question: String,
        excerpts: [RetrievedExcerpt],
        disableThinking: Bool = false
    ) -> GroundedPrompt? {
        guard !excerpts.isEmpty else { return nil }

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

    /// Returns a grounded prompt for `question`, or nil when no reference text
    /// clears the relevance threshold.
    public func groundedPrompt(for question: String) async -> GroundedPrompt? {
        let documents = await provider.candidateDocuments(for: question, limit: candidateLimit)
        guard !documents.isEmpty else { return nil }
        let excerpts = SectionRanker.retrieve(question: question, documents: documents, config: config)
        return GroundingPromptBuilder.build(
            question: question,
            excerpts: excerpts,
            disableThinking: disableThinking
        )
    }
}