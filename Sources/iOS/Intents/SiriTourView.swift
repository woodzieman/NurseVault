import SwiftUI
import NurseVaultCore
#if canImport(UIKit)
import UIKit
#endif

// MARK: - Siri tour
//
// A first-run guided tour through the app's Siri / Shortcuts surface
// (plan Part A). Each step teaches one capability with a real voice
// phrase and, where one exists, a "Try it" button that runs the same
// `AppRouter` route the corresponding App Intent enqueues — so the
// demo *is* the feature, not a screenshot of it. Shown once after the
// professional-use agreement (RootView), re-openable from Settings.
//
// Safety posture mirrors the intents: voice output stays navigational
// and calculated values render in-app under the verify-per-protocol
// disclaimer; the tour never teaches a phrase that would speak a value.

struct SiriTourStep: Identifiable, Hashable {
    /// What a "Try it" button does. `.route` dismisses the tour and
    /// enqueues the route on `AppRouter.shared` (the intent bus);
    /// `.openShortcuts` opens the Shortcuts app to pin a phrase.
    enum TryAction: Hashable {
        case route(ReferenceRoute)
        case openShortcuts
    }

    let id: String
    let icon: String
    let title: String
    let body: String
    /// Example voice phrase, shown in a speech-bubble card. Nil for
    /// informational steps (Siri Suggestions, Watch).
    let phrase: String?
    let tryAction: TryAction?
    /// Label for the primary action button ("Try it" / "Open Shortcuts").
    let tryTitle: String

    init(id: String, icon: String, title: String, body: String,
         phrase: String? = nil, tryAction: TryAction? = nil, tryTitle: String = "Try it") {
        self.id = id
        self.icon = icon
        self.title = title
        self.body = body
        self.phrase = phrase
        self.tryAction = tryAction
        self.tryTitle = tryTitle
    }
}

extension SiriTourStep {
    /// The tour, in teaching order: lookup → search → sections →
    /// calculators → voice calculation → AI → suggestions → Watch → safety.
    static let steps: [SiriTourStep] = [
        SiriTourStep(
            id: "welcome",
            icon: "mic.fill",
            title: "Nurse Vault answers by voice",
            body: "Say \"Hey Siri\" and Nurse Vault opens drug cards, searches every bundled reference, runs calculators, and answers questions — hands-free, without leaving the ward. Every phrase below includes \"Nurse Vault\" so Siri picks this app over other references."
        ),
        SiriTourStep(
            id: "drug",
            icon: "pills",
            title: "Open a drug card",
            body: "Name any drug — generic or brand — and Siri opens its monograph, nursing implications included. If the name is ambiguous, Nurse Vault opens search results instead of guessing.",
            phrase: "Hey Siri, open epinephrine in Nurse Vault",
            tryAction: .route(.drug(folderName: "EPINEPHrine and Adrenaclick"))
        ),
        SiriTourStep(
            id: "search",
            icon: "magnifyingglass",
            title: "Search every reference",
            body: "Ask for anything — a lab value, a Merck topic, a DSM-5-TR entry, or one of your own vault documents. Add a scope (\"in the drug reference\", \"in the Merck Manual\") to search just that source.",
            phrase: "Search the drug reference for potassium in Nurse Vault",
            tryAction: .route(.search(query: "potassium", scope: .drugs))
        ),
        SiriTourStep(
            id: "section",
            icon: "books.vertical",
            title: "Jump to a section",
            body: "Every reference tab — drug reference, calculators, Merck Manual, DSM-5-TR, books, lab values, Code Blue, and the AI Assistant — opens by voice.",
            phrase: "Open Code Blue in Nurse Vault",
            tryAction: .route(.section(.codeBlue))
        ),
        SiriTourStep(
            id: "calculator",
            icon: "calculator",
            title: "Open a calculator",
            body: "All 36 native calculators — MELD, CHA₂DS₂-VASc, Glasgow Coma Scale, Wells scores, anion gap, and more — open by name.",
            phrase: "Open MELD in Nurse Vault",
            tryAction: .route(.calculator(specID: "MELD"))
        ),
        SiriTourStep(
            id: "calculate",
            icon: "calculator.badge.plus",
            title: "Calculate by voice",
            body: "Siri asks for each value one at a time, computes the result, and opens the calculator so you can see it in context. Results are never spoken aloud — they always render in the app, under the verify-per-protocol line.",
            phrase: "Calculate MELD in Nurse Vault",
            tryAction: .route(.calculator(specID: "MELD"))
        ),
        SiriTourStep(
            id: "assistant",
            icon: "sparkles.message",
            title: "Ask the AI Assistant",
            body: "Questions are answered from the bundled references, with sources shown. Say a question and the Assistant opens with it already sent.",
            phrase: "Ask Nurse Vault what reverses warfarin",
            tryAction: .route(.assistant(question: "What reverses warfarin?"))
        ),
        SiriTourStep(
            id: "suggestions",
            icon: "sparkles",
            title: "Siri Suggestions",
            body: "Drugs and calculators you open become Siri Suggestions and Spotlight entries. Tap one later and Nurse Vault reopens it — no need to name the app again."
        ),
        SiriTourStep(
            id: "watch",
            icon: "applewatch",
            title: "On your Watch",
            body: "The same voice commands work on Apple Watch — drug cards and calculators open standalone, with no iPhone needed. The AI Assistant stays on the phone (it needs the on-device model)."
        ),
        SiriTourStep(
            id: "shortcuts",
            icon: "command",
            title: "Pin your own phrases",
            body: "Open the Shortcuts app to pin any of these phrases to your Home Screen or Action Button, and add them to your own Shortcuts. Nurse Vault registers five shortcut types; every calculator has its own typed intent."
        ),
    ]
}

/// Whether the Siri tour should auto-show for this launch. Keyed on the
/// app version (not a one-time flag) so the tour reappears once after
/// every update — new Siri features need re-teaching — and stays hidden
/// on repeat launches within the same version. An empty `seenVersion`
/// (fresh install, or the pre-versioning boolean flag) always shows.
enum SiriTourGate {
    static func shouldShow(seenVersion: String, currentVersion: String) -> Bool {
        seenVersion != currentVersion
    }
}

struct SiriTourView: View {
    /// Called whenever the tour leaves the screen (Done, Skip, or a
    /// "Try it" demo) so the host can record that it was seen.
    var onFinish: () -> Void = {}

    @Environment(\.dismiss) private var dismiss
    @State private var index = 0

    private var step: SiriTourStep { SiriTourStep.steps[index] }
    private var isLast: Bool { index == SiriTourStep.steps.count - 1 }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Image(systemName: step.icon)
                            .font(.system(size: 44))
                            .foregroundStyle(Color.accentColor)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 28)
                        Text(step.title)
                            .font(.title2.bold())
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                        Text(step.body)
                            .font(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                        if let phrase = step.phrase {
                            phraseBubble(phrase)
                        }
                        Spacer(minLength: 12)
                    }
                    .padding(.horizontal, 24)
                }
                footer
            }
            .navigationTitle("Siri & Shortcuts")
            #if os(iOS)
            // The inline title style and the top-bar placement are
            // iOS-only; the macOS target keeps the footer navigation.
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip") { finish() }
                }
            }
            #endif
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("Step \(index + 1) of \(SiriTourStep.steps.count)")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            ProgressView(value: Double(index + 1), total: Double(SiriTourStep.steps.count))
                .progressViewStyle(.linear)
        }
        .padding(.horizontal, 24)
        .padding(.top, 12)
    }

    private func phraseBubble(_ phrase: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "mic.fill")
                .foregroundStyle(Color.accentColor)
                .accessibilityHidden(true)
            Text(phrase)
                .font(.body.bold())
                .italic()
                .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityLabel("Example phrase: \(phrase)")
    }

    private var footer: some View {
        VStack(spacing: 10) {
            if let action = step.tryAction {
                Button(step.tryTitle) {
                    tryIt(action)
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
            }
            HStack {
                if index > 0 {
                    Button("Back") { withAnimation { index -= 1 } }
                        .buttonStyle(.bordered)
                }
                Spacer()
                Button(isLast ? "Done" : "Next") {
                    if isLast { finish() } else { withAnimation { index += 1 } }
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
    }

    private func finish() {
        onFinish()
        dismiss()
    }

    /// Runs the step's demo: dismiss first, then route, so RootView
    /// consumes the route once the sheet is gone (a route enqueued
    /// under a sheet would still apply, but the user would miss it).
    private func tryIt(_ action: SiriTourStep.TryAction) {
        finish()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            switch action {
            case .route(let route):
                AppRouter.shared.enqueue(route)
            case .openShortcuts:
                openShortcutsApp()
            }
        }
    }

    private func openShortcutsApp() {
        #if canImport(UIKit)
        guard let url = URL(string: "shortcuts://"),
              UIApplication.shared.canOpenURL(url) else { return }
        UIApplication.shared.open(url)
        #endif
    }
}
