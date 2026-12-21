import SwiftUI
import NurseVaultCore
import NurseVaultLLM

/// The app's settings pane (gear button): watch sync controls, a plain-language
/// security & privacy summary, and version info. Grew out of the old
/// watch-sync-only sheet so "Settings" matches what it contains.
struct VaultSettingsView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteModelConfirm = false
    @AppStorage("assistant.metrics.enabled") private var showPerformanceStats = false
    @State private var aiModelPresent = false
    @State private var showingSiriTour = false

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Watch Sync") {
                    Text("Choose which sections appear on your Apple Watch.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Sections") {
                    ForEach(library.sections, id: \.self) { section in
                        Toggle(isOn: Binding(
                            get: { section.syncToWatch },
                            set: { newValue in
                                section.syncToWatch = newValue
                                _ = library.save()
                                library.writeWatchSummaryForced()
                            }
                        )) {
                            Label(section.name ?? "Untitled", systemImage: section.icon ?? "folder")
                        }
                    }
                }

                Section("Security & Privacy") {
                    Label("No accounts, no third-party servers. Your data syncs only through your own private iCloud database.",
                          systemImage: "lock.shield")
                    Label("Vault files are protected with the strongest iOS Data Protection class (AES-256, keys backed by the Secure Enclave) — unreadable until the device is fully unlocked.",
                          systemImage: "checkmark.shield")
                    Label("Camera and text recognition run entirely on-device; nothing is uploaded for processing.",
                          systemImage: "camera.viewfinder")
                }

                Section("Post-Quantum Security") {
                    // The app ships no networking or crypto code of its own, so its
                    // quantum-safety comes entirely from the platform — stated
                    // specifically (Apple Platform Security, 2026) rather than
                    // hand-waved. PQ3 itself is Apple's iMessage-only protocol and
                    // has no third-party API; claiming it here would be false.
                    Label("This app contains no networking or encryption code of its own — every byte that leaves the device travels through Apple system services, whose cryptography updates with iOS.",
                          systemImage: "cpu")
                    Label("On iOS 26 and later, all Apple network traffic (including iCloud sync) negotiates quantum-secure hybrid TLS key exchange (X25519MLKEM768) automatically. Keeping the device current keeps your sync path post-quantum.",
                          systemImage: "network")
                    Label("The iPhone↔Apple Watch link adds ML-KEM post-quantum key exchange in watchOS 26, protecting reference-data sync to the watch.",
                          systemImage: "applewatch")
                    Label("Stored data uses AES-256 with Secure Enclave-backed keys — quantum-resistant per NSA CNSA 2.0, which mandates AES-256 at all classification levels.",
                          systemImage: "lock.shield")
                }

                Section("AI Assistant") {
                    Toggle(isOn: Binding(
                        get: { UserDefaults.standard.bool(forKey: "assistant.thinking.enabled") },
                        set: { UserDefaults.standard.set($0, forKey: "assistant.thinking.enabled") }
                    )) {
                        Label("Show reasoning steps", systemImage: "brain")
                    }
                    Text("When enabled, models that support chain-of-thought (e.g., Qwen3) will show their reasoning process before the final answer. MedGemma 2 does not use this — answers appear immediately. Also available as a pill toggle above the chat.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    // Answer-mode toggle shared with the chat header's "Use app
                    // data" pill: grounding against the bundled references on/off.
                    Toggle(isOn: Binding(
                        get: { UserDefaults.standard.object(forKey: "assistant.useAppData.enabled") as? Bool ?? true },
                        set: { UserDefaults.standard.set($0, forKey: "assistant.useAppData.enabled") }
                    )) {
                        Label("Use bundled references", systemImage: "books.vertical")
                    }
                    Text("On by default: answers are grounded in the bundled drug monographs, Merck Manual, DSM-5-TR, lab ranges, and books, with sources shown. When off, the assistant answers purely from the model's general knowledge — no retrieval, no citations — and badges every answer accordingly. Also available as a pill toggle above the chat.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    // C-13: multi-turn context is on by default — the toggle
                    // turns it off for strictly single-turn answers.
                    Toggle(isOn: Binding(
                        get: { UserDefaults.standard.object(forKey: AssistantDefaults.conversationContextEnabled) as? Bool ?? true },
                        set: { UserDefaults.standard.set($0, forKey: AssistantDefaults.conversationContextEnabled) }
                    )) {
                        Label("Carry conversation context", systemImage: "bubble.left.and.bubble.right")
                    }
                    Text("On by default: the assistant sees the last 3 turns (up to 6 messages) of the conversation, so follow-ups like \"and its side effects?\" work. Messages are truncated within a character budget to keep the prompt small on the on-device model.")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    // Free-space story (audit §5 D-21): without this row users
                    // had to find 3.3 GB via iOS Settings gymnastics.
                    if aiModelPresent {
                        Button("Delete AI Model", role: .destructive) { showDeleteModelConfirm = true }
                    }
                }

                Section("Siri & Shortcuts") {
                    Button {
                        showingSiriTour = true
                    } label: {
                        Label("Take the Siri Tour", systemImage: "mic.fill")
                    }
                    Text("A guided walkthrough of everything Nurse Vault does by voice: opening drug cards, searching references, running calculators, and asking the AI Assistant — with live demos for each.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Agreement & Compliance") {
                    NavigationLink {
                        AgreementSettingsView()
                    } label: {
                        Label("Professional Use Agreement", systemImage: "doc.text.badge.plus")
                    }
                }

                Section("About") {
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Sync status", value: syncStatusText)
                        .accessibilityIdentifier("syncStatusRow")
                    // Persistent counterpart to RootView's one-shot alert: a
                    // failed save stays visible here until it succeeds again.
                    if let saveError = library.lastSaveError {
                        LabeledContent("Last save error", value: saveError.localizedDescription)
                    }
                }
            }
            .navigationTitle("Settings")
            #if os(macOS)
            .formStyle(.grouped)
            .frame(minWidth: 420, minHeight: 380)
            #endif
            .onAppear { aiModelPresent = ModelDownloader.hasStoredModelFiles() }
            .sheet(isPresented: $showingSiriTour) {
                SiriTourView(onFinish: {})
            }
            .confirmationDialog(
                "Delete the downloaded AI model?",
                isPresented: $showDeleteModelConfirm,
                titleVisibility: .visible
            ) {
                Button("Delete Model", role: .destructive) {
                    Task {
                        await AssistantController.shared.deleteModel()
                        aiModelPresent = ModelDownloader.hasStoredModelFiles()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Frees about 3.3 GB on this device. The AI Assistant will offer to download the model again; your vault data and references are not affected.")
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var syncStatusText: String {
        switch library.syncState {
        case .synced: "Up to date"
        case .syncing: "Syncing…"
        case .offline: "Offline — changes will sync later"
        case .notSignedIn: "Not signed in to iCloud"
        }
    }
}

/// UserDefaults keys for assistant behaviour, in one place so the settings
/// view and any future surface cannot drift apart.
enum AssistantDefaults {
    static let conversationContextEnabled = "assistant.conversationContext.enabled"
}
