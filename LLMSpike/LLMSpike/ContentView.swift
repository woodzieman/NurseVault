import SwiftUI
import NurseVaultLLM

struct ContentView: View {
    @State private var downloader = ModelDownloader()
    @State private var engine = LlamaEngine(contextSize: 4096)
    @State private var messages: [ChatMessage] = []
    @State private var input = ""
    @State private var isGenerating = false
    @State private var lastMetrics: GenerationMetrics?
    @State private var statusLine = "No model loaded."

    private var canSend: Bool { engine.isLoaded && !isGenerating }

    var body: some View {
        NavigationSplitView {
            modelPanel
                .navigationSplitViewColumnWidth(min: 260, ideal: 300)
        } detail: {
            chatPanel
        }
    }

    // MARK: Model panel

    private var modelPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Model").font(.headline)

            switch downloader.state {
            case .idle:
                Button("Download MedGemma 2 E4B (~3.3 GB)") {
                    downloader.startDownload()
                }
            case .downloading(let fraction, let bytes, _, _):
                ProgressView(value: fraction) {
                    Text(String(format: "Downloading… %.0f%% (%.0f MB)",
                                fraction * 100, Double(bytes) / 1_048_576))
                }
                Button("Cancel") { downloader.cancel() }
            case .completed(let url):
                Label(url.lastPathComponent, systemImage: "checkmark.circle.fill")
                    .foregroundStyle(.green)
                Button("Load into engine") { loadModel(at: url) }
                Button("Re-download", role: .destructive) { downloader.cancel(); startFresh() }
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red)
                Button("Retry") { downloader.cancel(); startFresh() }
            }

            Divider()

            if engine.isLoaded {
                Label("Model loaded — ready", systemImage: "cpu")
                    .foregroundStyle(.secondary)
                Button("Unload", role: .destructive) {
                    Task { await engine.unload(); statusLine = "No model loaded." }
                }
                Button("Clear chat") { messages = []; lastMetrics = nil }
            }

            Spacer()
            Text(statusLine).font(.caption).foregroundStyle(.secondary)
        }
        .padding()
    }

    // MARK: Chat panel

    private var chatPanel: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(messages.enumerated()), id: \.offset) { index, message in
                            bubble(message)
                                .id(index)
                        }
                        if isGenerating {
                            HLabel { Text("…").foregroundStyle(.secondary).italic() }.id("gen")
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _, _ in
                    proxy.scrollTo(messages.count - 1, anchor: .bottom)
                }
            }

            if let m = lastMetrics {
                Divider()
                Text(String(format: "last response: %d prompt tok @ %.0f tok/s prefill · %d tokens @ %.1f tok/s decode · %.0f MB footprint",
                            m.promptTokens, m.prefillTokPerSec, m.generatedTokens, m.decodeTokPerSec, m.footprintMB))
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
                    .padding(.vertical, 6)
            }

            Divider()
            HStack {
                TextField("Ask about nursing…", text: $input, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)
                Button("Send") { send() }
                    .disabled(!canSend || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
        }
    }

    private func bubble(_ message: ChatMessage) -> some View {
        HLabel {
            VStack(alignment: .leading, spacing: 2) {
                Text(message.role == "user" ? "You" : "Assistant")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text(message.content)
                    .textSelection(.enabled)
            }
            .padding(10)
            .background(message.role == "user" ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.12),
                        in: RoundedRectangle(cornerRadius: 10))
        }
    }

    // MARK: Actions

    private func startFresh() {
        downloader.startDownload()
    }

    private func loadModel(at url: URL) {
        statusLine = "Loading model…"
        Task {
            do {
                let info = try await engine.loadModel(at: url)
                statusLine = String(format: "Loaded in %.1fs · ctx %u · template %@",
                                    info.loadSeconds, info.nCtx,
                                    info.chatTemplateAvailable ? "yes" : "no")
            } catch {
                statusLine = "Load failed: \(error.localizedDescription)"
            }
        }
    }

    private func send() {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, canSend else { return }
        input = ""
        messages.append(ChatMessage(role: "user", content: text))
        isGenerating = true
        var assistantText = ""
        messages.append(ChatMessage(role: "assistant", content: ""))
        let history = Array(messages.dropLast()) // exclude the empty placeholder

        Task {
            do {
                for try await event in await engine.generate(
                    messages: history, maxTokens: 512, temperature: 0.7
                ) {
                    switch event {
                    case .token(let piece):
                        assistantText += piece
                        updateLastAssistant(assistantText)
                    case .metrics(let m):
                        lastMetrics = m
                    }
                }
            } catch {
                statusLine = "Generation error: \(error.localizedDescription)"
            }
            isGenerating = false
        }
    }

    private func updateLastAssistant(_ text: String) {
        if let idx = messages.lastIndex(where: { $0.role == "assistant" }) {
            messages[idx] = ChatMessage(role: "assistant", content: text)
        }
    }
}

/// Simple HStack wrapper to keep bubble code readable.
private struct HLabel<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        HStack { content() ; Spacer(minLength: 40) }
    }
}