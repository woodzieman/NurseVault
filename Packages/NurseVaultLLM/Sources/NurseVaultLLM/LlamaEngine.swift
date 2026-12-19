import Foundation
import llama

// MARK: - Public types

public struct ChatMessage: Sendable {
    public let role: String
    public let content: String
    public init(role: String, content: String) {
        self.role = role
        self.content = content
    }
}

public struct GenerationMetrics: Sendable {
    public let promptTokens: Int
    public let prefillSeconds: Double
    public let generatedTokens: Int
    public let decodeSeconds: Double
    /// Process physical footprint (phys_footprint) in MB at completion.
    public let footprintMB: Double
    /// True when generation stopped at the token cap (or the context window)
    /// *without* emitting an end-of-generation token — the answer very likely
    /// ends mid-sentence. The UI offers a "Continue" action instead of
    /// letting truncation look like a complete answer (audit §5 C-12).
    public let hitTokenLimit: Bool

    public var prefillTokPerSec: Double {
        prefillSeconds > 0 ? Double(promptTokens) / prefillSeconds : 0
    }
    public var decodeTokPerSec: Double {
        decodeSeconds > 0 ? Double(generatedTokens) / decodeSeconds : 0
    }
}

public enum GenerationEvent: Sendable {
    case token(String)
    case metrics(GenerationMetrics)
}

public struct ModelLoadInfo: Sendable {
    public let nCtx: UInt32
    public let chatTemplateAvailable: Bool
    public let loadSeconds: Double
    public let footprintMBAfterLoad: Double
}

public enum LlamaError: LocalizedError {
    case modelLoadFailed(String)
    case contextInitFailed
    case decodeFailed(Int32)
    case notLoaded
    case tokenizeFailed
    case noChatTemplate

    public var errorDescription: String? {
        switch self {
        case .modelLoadFailed(let path): return "Failed to load model at \(path)"
        case .contextInitFailed: return "Failed to create llama_context"
        case .decodeFailed(let code): return "llama_process failed with code \(code)"
        case .notLoaded: return "No model loaded"
        case .tokenizeFailed: return "Tokenization failed"
        case .noChatTemplate: return "Model has no built-in chat template"
        }
    }
}

// MARK: - Engine

/// Actor wrapping the llama.cpp C API (upstream b13037 idiom: `llama_batch_ext` +
/// `llama_process`). All non-Sendable C pointers stay inside actor isolation; the
/// generation loop yields to the cooperative pool between tokens so callers on the
/// main actor keep running.
public actor LlamaEngine {
    /// Built-in chat-template names this vendored llama.cpp build can apply
    /// (e.g. "qwen35", "gemma4"). A GGUF whose architecture maps to one of these
    /// is formatted correctly with no extra work on our side; anything else falls
    /// back to a generic template, so app-supported models should stay in this list.
    public static func builtinChatTemplates() -> [String] {
        var names = [UnsafePointer<CChar>?](repeating: nil, count: 256)
        let count = llama_chat_builtin_templates(&names, names.count)
        guard count > 0 else { return [] }
        return (0..<Int(count)).compactMap { index in
            names[index].map { String(cString: $0) }
        }
    }
    private var model: OpaquePointer?
    private var ctx: OpaquePointer?
    /// Guards the one-time "used built-in template fallback" diagnostic log.
    private var didLogTemplateFallback = false
    private let contextSize: UInt32
    /// Maximum tokens per `llama_process` call (from `ctx_params.n_batch`).
    /// Longer prompts are prefilled in consecutive chunks.
    private var batchCapacity: Int = 512

    /// llama_backend_init is process-wide; run it exactly once.
    private static let backendSetup: Void = {
        llama_backend_init()
    }()

    public init(contextSize: UInt32 = 4096) {
        self.contextSize = contextSize
        _ = Self.backendSetup
    }

    public var isLoaded: Bool { model != nil && ctx != nil }

    // MARK: Lifecycle

    /// Loads a GGUF model. A large positive `n_gpu_layers` offloads every layer to Metal.
    @discardableResult
    public func loadModel(at url: URL, nGpuLayers: Int32 = 99) throws -> ModelLoadInfo {
        unload()
        let t0 = CFAbsoluteTimeGetCurrent()

        var modelParams = llama_model_default_params()
        modelParams.n_gpu_layers = nGpuLayers
        guard let m = llama_model_load_from_file(url.path, modelParams) else {
            throw LlamaError.modelLoadFailed(url.path)
        }
        self.model = m

        var ctxParams = llama_context_default_params()
        ctxParams.n_ctx = contextSize
        ctxParams.n_batch = min(contextSize, 2048)
        let cores = ProcessInfo.processInfo.activeProcessorCount
        ctxParams.n_threads = Int32(max(1, cores - 2))
        guard let c = llama_init_from_model(m, ctxParams) else {
            // Free the just-loaded model: dropping the pointer without
            // freeing leaks the whole GGUF until process exit.
            llama_model_free(m)
            self.model = nil
            throw LlamaError.contextInitFailed
        }
        self.ctx = c
        self.batchCapacity = max(1, Int(ctxParams.n_batch))

        return ModelLoadInfo(
            nCtx: contextSize,
            chatTemplateAvailable: llama_model_chat_template(m, nil) != nil,
            loadSeconds: CFAbsoluteTimeGetCurrent() - t0,
            footprintMBAfterLoad: VmMetrics.physFootprintMB ?? -1
        )
    }

    public func unload() {
        if let ctx { llama_free(ctx); self.ctx = nil }
        if let model { llama_model_free(model); self.model = nil }
    }

    /// Debug helper: the exact chat-template-formatted string `generate` would
    /// feed the tokenizer for these messages. Useful when diagnosing template
    /// behavior (e.g. whether thinking-mode control tokens are injected).
    public func formattedPrompt(messages: [ChatMessage]) throws -> String {
        guard let model else { throw LlamaError.notLoaded }
        return try formatPrompt(model: model, messages: messages)
    }

    // MARK: Generation

    /// Generates a response for the full message history. Each call clears KV memory and
    /// re-processes the whole conversation (simple + correct; fine at 2B scale).
    /// Yields `.token` events as they decode, then a final `.metrics` event.
    public func generate(
        messages: [ChatMessage],
        maxTokens: Int = 512,
        temperature: Float = 0.7
    ) -> AsyncThrowingStream<GenerationEvent, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    try await self.runGeneration(
                        messages: messages, maxTokens: maxTokens, temperature: temperature
                    ) { event in
                        continuation.yield(event)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Actor-isolated generation loop. Runs C calls directly (each decode step blocks
    /// briefly, tens of ms at 2B scale on Apple silicon).
    private func runGeneration(
        messages: [ChatMessage],
        maxTokens: Int,
        temperature: Float,
        onEvent: @Sendable (GenerationEvent) -> Void
    ) async throws {
        guard let model = self.model, let ctx = self.ctx else { throw LlamaError.notLoaded }
        guard let vocab = llama_model_get_vocab(model) else { throw LlamaError.tokenizeFailed }
        guard !messages.isEmpty else { throw LlamaError.noChatTemplate }
        // Clamp caller inputs so a bad maxTokens/temperature can never drive
        // the decode loop into a zero-iteration or NaN-sampler state.
        let maxTokens = max(1, maxTokens)
        let temperature = temperature.isFinite ? min(max(temperature, 0), 2) : 0.7

        // 1. Format messages through the model's chat template.
        let prompt = try formatPrompt(model: model, messages: messages)

        // 2. Fresh KV state for this generation turn.
        if let memory = llama_get_memory(ctx) {
            llama_memory_clear(memory, true)
        }
        let isFirst = llama_memory_seq_pos_max(llama_get_memory(ctx), 0) == -1

        // 3. Tokenize (two-pass: measure, then fill).
        let promptBytes = Array(prompt.utf8)
        let nPrompt = promptBytes.withUnsafeBufferPointer { buf -> Int in
            Int(-llama_tokenize(vocab, buf.baseAddress, Int32(buf.count), nil, 0, isFirst, true))
        }
        guard nPrompt > 0 else { throw LlamaError.tokenizeFailed }
        var tokens = [llama_token](repeating: 0, count: nPrompt)
        let filled = promptBytes.withUnsafeBufferPointer { buf -> Int32 in
            llama_tokenize(vocab, buf.baseAddress, Int32(buf.count), &tokens, Int32(nPrompt), isFirst, true)
        }
        guard filled == Int32(nPrompt) else { throw LlamaError.tokenizeFailed }

        // 4. Sampler chain (matches upstream simple-chat example defaults).
        let smpl = llama_sampler_chain_init(llama_sampler_chain_default_params())
        defer { llama_sampler_free(smpl) }
        llama_sampler_chain_add(smpl, llama_sampler_init_min_p(0.05, 1))
        llama_sampler_chain_add(smpl, llama_sampler_init_temp(temperature))
        llama_sampler_chain_add(smpl, llama_sampler_init_dist(LLAMA_DEFAULT_SEED))

        let batch = llama_batch_ext_init(ctx)
        defer { llama_batch_ext_free(batch) }

        var generated = 0
        var prefillSeconds = 0.0
        var decodeSeconds = 0.0
        var nextBatch = tokens
        var tLast = CFAbsoluteTimeGetCurrent()
        // Truncation detection (audit §5 C-12): the loop exits via an
        // end-of-generation token (clean), the token cap, or the context
        // window. Only the first is clean; cancellation exits with neither.
        var sawEndOfGeneration = false
        var stoppedAtLimit = false

        while generated < maxTokens {
            if Task.isCancelled { break }
            // Stop if the batch would overflow the context window.
            let nCtxUsed = Int(llama_memory_seq_pos_max(llama_get_memory(ctx), 0)) + 1
            if nCtxUsed + nextBatch.count >= Int(contextSize) {
                stoppedAtLimit = true
                break
            }

            // Process in chunks that fit n_batch — grounded prompts routinely
            // exceed one batch. Positions continue from KV memory per chunk;
            // logits are requested only for the final token of the last chunk.
            var offset = 0
            while offset < nextBatch.count {
                let end = min(offset + batchCapacity, nextBatch.count)
                llama_batch_ext_clear(batch)
                let posBase = Int(llama_memory_seq_pos_max(llama_get_memory(ctx), 0)) + 1
                var pos = llama_pos(posBase)
                for tok in nextBatch[offset..<end] {
                    let idx = llama_batch_ext_add_token(batch, 0, tok)
                    guard idx >= 0 else { throw LlamaError.decodeFailed(-3) }
                    llama_batch_ext_set_pos(batch, idx, &pos)
                    pos += 1
                }
                if end == nextBatch.count {
                    _ = llama_batch_ext_set_output_logits(batch, Int32(end - offset - 1), true)
                }
                let ret = llama_process(ctx, LLAMA_PROCESS_TYPE_DECODE, batch)
                guard ret == 0 else { throw LlamaError.decodeFailed(ret) }
                offset = end
            }

            let now = CFAbsoluteTimeGetCurrent()
            if generated == 0 && prefillSeconds == 0 {
                prefillSeconds = now - tLast
            } else {
                decodeSeconds += now - tLast
            }
            tLast = now

            let token = llama_sampler_sample(smpl, ctx, -1)
            if llama_vocab_is_eog(vocab, token) {
                sawEndOfGeneration = true
                break
            }

            var buf = [CChar](repeating: 0, count: 512)
            let n = llama_token_to_piece(vocab, token, &buf, Int32(buf.count), 0, true)
            if n > 0 {
                let piece = String(decoding: byteSlice(of: buf, length: Int(n)), as: UTF8.self)
                onEvent(.token(piece))
            }
            generated += 1

            nextBatch = [token]
            await Task.yield() // keep the cooperative pool (and UI) alive between tokens
        }

        if !sawEndOfGeneration && generated >= maxTokens { stoppedAtLimit = true }

        let metrics = GenerationMetrics(
            promptTokens: nPrompt,
            prefillSeconds: prefillSeconds,
            generatedTokens: generated,
            decodeSeconds: decodeSeconds,
            footprintMB: VmMetrics.physFootprintMB ?? -1,
            hitTokenLimit: stoppedAtLimit
        )
        onEvent(.metrics(metrics))
    }

    // MARK: Chat template

    /// The model's architecture string (e.g. "gemma4", "qwen35"), or "".
    private func modelArchitecture(model: OpaquePointer) -> String {
        var buf = [CChar](repeating: 0, count: 64)
        let n = llama_model_meta_val_str(model, "general.architecture", &buf, buf.count)
        return n > 0 ? String(decoding: byteSlice(of: buf, length: Int(n)), as: UTF8.self) : ""
    }

    /// Applies a template — either a built-in name ("chatml", "gemma", …) or jinja
    /// source — to `messages`. Returns nil when this build's applier cannot handle
    /// the template at all (as opposed to needing a bigger buffer).
    private func applyTemplate(_ template: String, messages: [ChatMessage]) -> String? {
        // strdup'd C strings stay valid for the whole call (and are freed after).
        var owned: [UnsafeMutablePointer<CChar>] = []
        defer { for ptr in owned { free(ptr) } }
        let tmplPtr = strdup(template)
        guard let tmplPtr else { return nil }
        owned.append(tmplPtr)

        var cMessages: [llama_chat_message] = []
        for m in messages {
            let role = strdup(m.role)
            let content = strdup(m.content)
            guard let role, let content else { return nil }
            owned.append(role)
            owned.append(content)
            cMessages.append(llama_chat_message(role: role, content: content))
        }

        var capacity = messages.reduce(256) { $0 + $1.role.utf8.count + $1.content.utf8.count } * 2 + 64
        while true {
            var out = [CChar](repeating: 0, count: capacity)
            let len = Int(cMessages.withUnsafeBufferPointer { msgBuf in
                llama_chat_apply_template(tmplPtr, msgBuf.baseAddress, msgBuf.count, true, &out, Int32(out.count))
            })
            if len >= 0 {
                return String(decoding: byteSlice(of: out, length: len), as: UTF8.self)
            }
            guard len > capacity else { return nil } // applier rejected the template
            capacity = len + 64 // template needs more room; grow and retry
        }
    }

    private func formatPrompt(model: OpaquePointer, messages: [ChatMessage]) throws -> String {
        guard let tmpl = llama_model_chat_template(model, nil) else {
            throw LlamaError.noChatTemplate
        }
        if let formatted = applyTemplate(String(cString: tmpl), messages: messages) {
            return formatted
        }
        // The resolved template is not applicable by this build's applier — e.g.
        // Gemma 4 GGUFs embed macro-heavy jinja it rejects (apply returns -1).
        // Fall back to a built-in template matched to the model family; "chatml"
        // is the universal last resort and at least preserves message structure.
        let arch = modelArchitecture(model: model)
        let fallback = arch.hasPrefix("gemma") ? "gemma" : "chatml"
        guard let formatted = applyTemplate(fallback, messages: messages) else {
            FileHandle.standardError.write(Data(
                "[LlamaEngine] chat template application failed for architecture '\(arch)' (tried resolved + '\(fallback)')\n".utf8))
            throw LlamaError.noChatTemplate
        }
        if !didLogTemplateFallback {
            didLogTemplateFallback = true // once per engine — this runs on every generate
            FileHandle.standardError.write(Data(
                "[LlamaEngine] resolved template not applicable for architecture '\(arch)'; used built-in fallback '\(fallback)'\n".utf8))
        }
        return formatted
    }

}

/// Convert a prefix of a CChar buffer into UInt8 bytes for String decoding.
private func byteSlice(of bytes: [CChar], length: Int) -> [UInt8] {
    bytes.prefix(length).map { UInt8(bitPattern: $0) }
}