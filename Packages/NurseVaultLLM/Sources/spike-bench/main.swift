import Foundation
import Darwin
import NurseVaultLLM

// Headless spike benchmark + grounded-pipeline validator.
//
// Plain mode:  spike-bench <model.gguf> [--prompt text] [--max-tokens N]
// Grounded:    spike-bench <model.gguf> --grounded-query "question"
//                   --drug-info-dir ../../DrugInfo [--folder-prefix Warfarin]
//              Retrieves real monograph sections, assembles the safety prompt,
//              and streams a grounded answer — the full C2 pipeline headlessly.

setbuf(stdout, nil) // unbuffered so progress is visible when piped

let args = Array(CommandLine.arguments.dropFirst())

if args.contains("--list-templates") {
    print("built-in chat templates (\(LlamaEngine.builtinChatTemplates().count)):")
    for name in LlamaEngine.builtinChatTemplates() { print("  \(name)") }
    exit(0)
}

if args.contains("--retrieval-eval") { _exit(runRetrievalEval(args: args) == 0 ? 0 : 1) }

guard let firstArg = args.first, !firstArg.hasPrefix("--") else {
    print("usage: spike-bench <model.gguf> [--prompt text] [--max-tokens N]")
    exit(2)
}
let modelURL = URL(fileURLWithPath: firstArg)
guard FileManager.default.fileExists(atPath: modelURL.path) else {
    print("error: no such file: \(modelURL.path)")
    exit(2)
}

var prompt = "You are a clinical reference assistant. In 3 short sentences, explain how often vital signs should be checked on a stable adult medical-surgical patient."
var maxTokens = 192
var groundedQuery: String?
var drugInfoDir: String?
var folderPrefix = "Warfarin"
var i = 1
while i < args.count {
    switch args[i] {
    case "--prompt" where i + 1 < args.count:
        prompt = args[i + 1]; i += 1
    case "--max-tokens" where i + 1 < args.count:
        maxTokens = Int(args[i + 1]) ?? maxTokens; i += 1
    case "--grounded-query" where i + 1 < args.count:
        groundedQuery = args[i + 1]; i += 1
    case "--drug-info-dir" where i + 1 < args.count:
        drugInfoDir = args[i + 1]; i += 1
    case "--folder-prefix" where i + 1 < args.count:
        folderPrefix = args[i + 1]; i += 1
    default: break
    }
    i += 1
}

/// Serves preloaded documents regardless of the query — mirrors how the app's
/// DrugMonographProvider scopes answers to a single monograph.
struct FileDocProvider: ReferenceProviding {
    let docs: [ReferenceDocument]
    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] { docs }
}

/// Builds a document from a raw DrugInfo folder using the debug splitter and
/// names.txt brand list (test/tooling path; the app uses DrugLibrary's parser).
func loadMonograph(folderURL: URL) throws -> ReferenceDocument {
    let text = try String(contentsOf: folderURL.appendingPathComponent("drug-information.txt"), encoding: .utf8)
    var brands: [String] = []
    if let names = try? String(contentsOf: folderURL.appendingPathComponent("names.txt"), encoding: .utf8) {
        for line in names.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("- ") { brands.append(String(trimmed.dropFirst(2))) }
        }
    }
    return ReferenceDocument(
        id: folderURL.lastPathComponent,
        title: folderURL.lastPathComponent,
        alternateNames: [folderURL.lastPathComponent] + brands,
        sections: RawMonographSplitter.split(text: text)
    )
}

let engine = LlamaEngine(contextSize: 4096)

do {
    print("== loading \(modelURL.lastPathComponent)")
    let info = try await engine.loadModel(at: modelURL)
    print(String(format: "load: %.2fs | chat template: %@ | footprint after load: %.0f MB",
                 info.loadSeconds,
                 info.chatTemplateAvailable ? "yes" : "no",
                 info.footprintMBAfterLoad))

    // ---- Grounded pipeline mode ----
    if let query = groundedQuery {
        guard let drugInfoDir else {
            print("error: --grounded-query requires --drug-info-dir")
            _exit(2)
        }
        let dirURL = URL(fileURLWithPath: drugInfoDir)
        guard let folder = try FileManager.default.contentsOfDirectory(atPath: dirURL.path)
            .first(where: { $0.hasPrefix(folderPrefix) }) else {
            print("error: no folder starting with '\(folderPrefix)' in \(drugInfoDir)")
            _exit(2)
        }
        let document = try loadMonograph(folderURL: dirURL.appendingPathComponent(folder))
        print("== grounded pipeline | doc: \(document.id) | sections: \(document.sections.count)")

        // Mirror the app: enable /no_think when the model family needs it.
        var service = GroundingService(
            provider: FileDocProvider(docs: [document]),
            disableThinking: GroundingPromptBuilder.modelRequiresNoThinking(
                modelFileName: modelURL.lastPathComponent
            )
        )
        let grounded = await service.groundedPrompt(for: query)
        if grounded.isUngrounded {
            print("retrieval found nothing relevant — answering from general knowledge (labeled)")
            fflush(stdout)
        }
        print("question: \(query)")
        print("thinking control: \(service.disableThinking ? "disabled (/no_think in prompt: \(grounded.userPrompt.contains(GroundingPromptBuilder.noThinkingSuffix)))" : "not requested")")
        for (index, excerpt) in grounded.excerpts.enumerated() {
            let title = excerpt.sectionTitle.map { " — \($0)" } ?? ""
            print("  [\(RetrievedExcerpt.label(for: index))] \(excerpt.documentTitle)\(title) (\(excerpt.text.count) chars, score \(String(format: "%.2f", excerpt.score)))")
        }

        if CommandLine.arguments.contains("--dump-prompt") {
            let formatted = try await engine.formattedPrompt(messages: [
                ChatMessage(role: "system", content: grounded.systemPrompt),
                ChatMessage(role: "user", content: grounded.userPrompt)
            ])
            print("== formatted prompt (\(formatted.count) chars) ==")
            print(formatted.prefix(600))
            print("...[tail]...")
            print(formatted.suffix(300))
            print("== end formatted prompt ==")
        }

        let t0 = CFAbsoluteTimeGetCurrent()
        var collected = ""
        var metrics: GenerationMetrics?
        for try await event in await engine.generate(
            messages: [
                ChatMessage(role: "system", content: grounded.systemPrompt),
                ChatMessage(role: "user", content: grounded.userPrompt)
            ],
            maxTokens: GroundingSampling.maxTokens,
            temperature: GroundingSampling.temperature
        ) {
            switch event {
            case .token(let piece):
                collected += piece
                FileHandle.standardOutput.write(Data(piece.utf8))
            case .metrics(let m):
                metrics = m
            }
        }
        let wall = CFAbsoluteTimeGetCurrent() - t0
        print("\n== grounded response (\(collected.count) chars, wall \(String(format: "%.2f", wall))s)")
        if let m = metrics {
            print(String(format: "prompt tokens: %d | generated: %d @ %.1f tok/s | footprint %.0f MB",
                         m.promptTokens, m.generatedTokens, m.decodeTokPerSec, m.footprintMB))
        }
        fflush(stdout)
        await engine.unload()
        _exit(0)
    }

    print("== generating (max \(maxTokens) tokens)")
    let t0 = CFAbsoluteTimeGetCurrent()
    var collected = ""
    var metrics: GenerationMetrics?
    for try await event in await engine.generate(
        messages: [ChatMessage(role: "user", content: prompt)],
        maxTokens: maxTokens,
        temperature: 0.7
    ) {
        switch event {
        case .token(let piece):
            collected += piece
            FileHandle.standardOutput.write(Data(piece.utf8))
        case .metrics(let m):
            metrics = m
        }
    }
    let wall = CFAbsoluteTimeGetCurrent() - t0
    print("\n== response (\(collected.count) chars)")
    if let m = metrics {
        print(String(format: "prompt tokens: %d | prefill: %.2fs (%.1f tok/s)", m.promptTokens, m.prefillSeconds, m.prefillTokPerSec))
        print(String(format: "generated: %d tokens in %.2fs decode => %.1f tok/s (wall %.2fs incl. template+tokenize)",
                     m.generatedTokens, m.decodeSeconds, m.decodeTokPerSec, wall))
        print(String(format: "footprint at end: %.0f MB", m.footprintMB))
    } else {
        print("no metrics event received")
        exit(1)
    }
} catch {
    print("error: \(error.localizedDescription)")
    fflush(stdout)
    _exit(1) // skip static destructors; ggml-metal asserts during cleanup at exit
}
fflush(stdout)
await engine.unload()
_exit(0)