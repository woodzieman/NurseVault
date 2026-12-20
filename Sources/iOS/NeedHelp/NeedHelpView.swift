import SwiftUI
import NurseVaultCore

// MARK: - I Need Help

/// Dedicated emergency-support tab (v5.14.0): a one-tap grid of emergency
/// tiles that deep-link into the Code Blue algorithm corpus, non-code
/// checklists (needlestick, fire, behavioral), and the "Assess the Scene"
/// wizard.
///
/// SAFETY DESIGN: routing is decided by `SceneAssessment` — a deterministic,
/// unit-tested rule tree — never by the on-device model. The model is an
/// optional walkthrough *after* triage ("Ask AI" hands the result's
/// pre-composed prompt to the AI Assistant via `AppRouter`), so latency and
/// hallucination risk stay out of the critical path. Where the assessment
/// cannot tell, it defaults to the cardiac-arrest (Code Blue) pathway.
struct NeedHelpView: View {
    /// Routes a resolved algorithm into the Code Blue tab; RootView switches
    /// tabs and pushes the algorithm's detail view.
    var onOpenAlgorithm: (CodeBlueAlgorithm) -> Void

    @State private var path = NavigationPath()
    @State private var showingWizard = false

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    assessHero
                    tileSection(
                        title: "What's happening?",
                        tiles: NeedHelpContent.tiles.filter { $0.algorithmID != nil }
                    )
                    tileSection(
                        title: "Non-code emergencies",
                        tiles: NeedHelpContent.tiles.filter { $0.checklistID != nil }
                    )
                    disclaimer
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationTitle("I Need Help")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .sheet(isPresented: $showingWizard) {
                SceneAssessmentWizardView(onOpenAlgorithm: onOpenAlgorithm)
            }
            .navigationDestination(for: EmergencyChecklist.self) { checklist in
                EmergencyChecklistView(checklist: checklist)
            }
        }
    }

    // MARK: Hero

    private var assessHero: some View {
        Button { showingWizard = true } label: {
            HStack(spacing: 14) {
                Image(systemName: "stethoscope")
                    .font(.system(size: 30, weight: .semibold))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Assess the Scene")
                        .font(.title3.bold())
                    Text("A few quick questions route you to the right algorithm — and when in doubt, they default to the cardiac-arrest pathway.")
                        .font(VaultTypography.caption)
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.white)
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.red, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the guided scene assessment")
    }

    // MARK: Tiles

    private func tileSection(title: String, tiles: [NeedHelpTile]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(VaultTypography.headline)
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 165), spacing: 12)],
                spacing: 12
            ) {
                ForEach(tiles) { tile in
                    Button { open(tile) } label: {
                        EmergencyTileCard(tile: tile)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func open(_ tile: NeedHelpTile) {
        if let algorithm = NeedHelpContent.algorithm(for: tile) {
            onOpenAlgorithm(algorithm)
        } else if let checklistID = tile.checklistID,
                  let checklist = NeedHelpContent.checklist(id: checklistID) {
            path.append(checklist)
        }
    }

    // MARK: Footer

    private var disclaimer: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle")
                .accessibilityHidden(true)
            Text("Decision support only — Nurse Vault does not diagnose or treat. In a life-threatening emergency, activate your facility's emergency response first and follow facility protocol.")
                .font(VaultTypography.caption2)
        }
        .foregroundStyle(.secondary)
    }
}

// MARK: - Tile card

/// One grid tile: tinted icon + title + subtitle. Per the design system's
/// colorblind rule the tint is never the only signal — the icon and both text
/// lines carry the meaning.
private struct EmergencyTileCard: View {
    let tile: NeedHelpTile

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: tile.symbolName)
                .font(.title2)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(tile.title)
                .font(VaultTypography.headline)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)
            Text(tile.subtitle)
                .font(VaultTypography.caption2)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.gray.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(tint.opacity(0.35), lineWidth: 1)
        )
    }

    private var tint: Color {
        switch tile.tint {
        case .red: return .red
        case .orange: return .orange
        case .blue: return .blue
        case .purple: return .purple
        case .teal: return Color.teal
        case .green: return .green
        }
    }
}

// MARK: - Scene assessment wizard

/// The guided assessment: deterministic questions from `SceneAssessment`
/// render as large tap targets; the terminal result offers the algorithm
/// deep link, the AI walkthrough handoff, and an immediate-actions list.
struct SceneAssessmentWizardView: View {
    var onOpenAlgorithm: (CodeBlueAlgorithm) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router

    @State private var answers = SceneAssessmentAnswers()
    /// Answer snapshots for the Back button (one per question answered).
    @State private var history: [SceneAssessmentAnswers] = []

    private var step: SceneStep? { SceneAssessment.nextStep(answers: answers) }

    var body: some View {
        NavigationStack {
            Group {
                switch step {
                case .question(let question):
                    questionView(question)
                case .result(let result):
                    resultView(result)
                case .none:
                    // Unreachable: the engine resolves every walk. Defensive
                    // so a future branch gap degrades, never crashes.
                    ContentUnavailableView(
                        "Assessment Incomplete",
                        systemImage: "exclamationmark.triangle",
                        description: Text("Start over to run the assessment again.")
                    )
                }
            }
            .navigationTitle("Assess the Scene")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !history.isEmpty {
                        Button {
                            goBack()
                        } label: {
                            Label("Back", systemImage: "arrow.left")
                        }
                        .accessibilityIdentifier("sceneAssessment.back")
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Close", systemImage: "xmark.circle.fill")
                    }
                    .accessibilityIdentifier("sceneAssessment.close")
                }
            }
        }
    }

    // MARK: Question

    private func questionView(_ question: SceneQuestion) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Step counter (the iOS 17 floor has no navigationSubtitle).
                Text("QUESTION \(history.count + 1)")
                    .font(VaultTypography.caption2)
                    .foregroundStyle(.secondary)
                Text(question.prompt)
                    .font(.title2.bold())
                if let guidance = question.guidance {
                    Text(guidance)
                        .font(VaultTypography.body)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 10) {
                    ForEach(question.choices, id: \.self) { choice in
                        Button { advance(choice) } label: {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(choice.label)
                                    .font(VaultTypography.headline)
                                    .fixedSize(horizontal: false, vertical: true)
                                if let hint = choice.hint {
                                    Text(hint)
                                        .font(VaultTypography.caption)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                            .padding(14)
                            .background(Color.gray.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .strokeBorder(Color.gray.opacity(0.25), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(.isButton)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding()
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Result

    private func resultView(_ result: SceneTriageResult) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                urgencyBanner(result.urgency)
                Text(result.headline)
                    .font(.title2.bold())

                VStack(alignment: .leading, spacing: 10) {
                    Text("Do this now")
                        .font(VaultTypography.headline)
                    ForEach(Array(result.immediateActions.enumerated()), id: \.offset) { index, action in
                        HStack(alignment: .top, spacing: 8) {
                            Text("\(index + 1).")
                                .font(VaultTypography.caption)
                                .foregroundStyle(.secondary)
                            Text(action)
                                .font(VaultTypography.body)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Why this pathway")
                        .font(VaultTypography.headline)
                    Text(result.why)
                        .font(VaultTypography.body)
                        .foregroundStyle(.secondary)
                }

                actionButtons(result)

                Text("Decision support only — verify against facility protocol and the full reference. In a life-threatening emergency, activate your facility's emergency response first.")
                    .font(VaultTypography.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func urgencyBanner(_ urgency: SceneUrgency) -> some View {
        HStack(spacing: 12) {
            Image(systemName: urgency.symbolName)
                .font(.title2)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(urgency.displayName)
                    .font(VaultTypography.headline)
                Text(urgency.detail)
                    .font(VaultTypography.caption)
            }
        }
        .foregroundStyle(urgency.color)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(urgency.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private func actionButtons(_ result: SceneTriageResult) -> some View {
        VStack(spacing: 10) {
            if let algorithmID = result.algorithmID,
               let algorithm = NeedHelpContent.algorithm(id: algorithmID) {
                Button {
                    onOpenAlgorithm(algorithm)
                    dismiss()
                } label: {
                    Label("Open \(algorithm.title)", systemImage: "book.pages")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(result.urgency.color)
                .accessibilityIdentifier("sceneAssessment.openAlgorithm")
            }
            Button {
                // Handoff to the on-device assistant: RootView consumes the
                // route, switches to the AI Assistant tab, and the chat
                // auto-sends the question (AssistantChatView.consumeRoutedQuestion).
                router.enqueue(.assistant(question: result.assistantPrompt))
                dismiss()
            } label: {
                Label("Ask AI to walk me through this", systemImage: "brain.head.profile")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .accessibilityIdentifier("sceneAssessment.askAI")
            Button {
                answers = SceneAssessmentAnswers()
                history = []
            } label: {
                Label("Start Over", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            Button {
                dismiss()
            } label: {
                Text("Done")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    // MARK: Navigation

    private func advance(_ choice: SceneChoice) {
        history.append(answers)
        answers.apply(choice.mutation)
    }

    private func goBack() {
        guard !history.isEmpty else { return }
        answers = history.removeLast()
    }
}

private extension SceneUrgency {
    /// Icon paired with the urgency label — color is never the only signal.
    var symbolName: String {
        switch self {
        case .startNow: return "exclamationmark.octagon.fill"
        case .activateResponse: return "exclamationmark.triangle.fill"
        case .monitor: return "eye.fill"
        }
    }

    var color: Color {
        switch self {
        case .startNow: return .red
        case .activateResponse: return .orange
        case .monitor: return .green
        }
    }
}

// MARK: - Checklist detail

/// Full-screen rendering of a non-code emergency checklist.
struct EmergencyChecklistView: View {
    let checklist: EmergencyChecklist

    var body: some View {
        List {
            Section {
                Text(checklist.summary)
                    .font(VaultTypography.body)
                    .foregroundStyle(.secondary)
            } header: {
                Label(checklist.title, systemImage: "checklist")
                    .font(VaultTypography.headline)
            }
            Section("Steps") {
                ForEach(Array(checklist.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1).")
                            .font(VaultTypography.caption)
                            .foregroundStyle(.secondary)
                        Text(step)
                            .font(VaultTypography.body)
                    }
                }
            }
            if let note = checklist.note {
                Section {
                    Text(note)
                        .font(VaultTypography.caption)
                        .foregroundStyle(.secondary)
                } header: {
                    Label("Facility protocol", systemImage: "info.circle")
                }
            }
        }
        .navigationTitle(checklist.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}
