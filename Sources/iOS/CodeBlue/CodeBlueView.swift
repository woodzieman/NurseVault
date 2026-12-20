import SwiftUI
import NurseVaultCore

/// Dedicated sidebar tab for the built-in resuscitation algorithms and
/// emergency reference. Shows all algorithms — adult, pediatric, and neonatal —
/// organized by clinical scenario.
struct CodeBlueView: View {
    /// A deep-linked algorithm (pushed by the "I Need Help" tab, universal
    /// search, or a future Siri route). Only non-nil while this tab is the
    /// selected one — RootView follows the `initialEntry` pattern.
    var initialAlgorithm: CodeBlueAlgorithm? = nil
    /// Called once the deep link has been pushed, so RootView can clear it.
    var onInitialAlgorithmOpened: (() -> Void)? = nil

    /// The tab's own stack, so a deep link can push an algorithm's detail.
    @State private var path = NavigationPath()

    /// All Code Blue algorithms, organized into categories.
    private let categories = [
        Category(title: "Cardiac Arrest", algorithms: [CodeBlueContent.adultACLS, CodeBlueContent.pediatricPALS, CodeBlueContent.neonatalResuscitation]),
        Category(title: "Airway & Breathing", algorithms: [CodeBlueContent.respiratoryDistress, CodeBlueContent.pediatricRespiratoryDistress]),
        Category(title: "Arrhythmias", algorithms: [CodeBlueContent.tachycardia, CodeBlueContent.pediatricTachycardia, CodeBlueContent.bradycardia, CodeBlueContent.pediatricBradycardia]),
        Category(title: "Neurologic Emergencies", algorithms: [CodeBlueContent.acuteStroke, CodeBlueContent.pediatricStatusEpilepticus]),
        Category(title: "Medical Emergencies", algorithms: [CodeBlueContent.sepsis, CodeBlueContent.pediatricShock]),
        Category(title: "Quick Reference", algorithms: [CodeBlueContent.pediatricQuickReference])
    ]
    
    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(categories) { category in
                    Section(category.title) {
                        ForEach(category.algorithms) { algorithm in
                            NavigationLink {
                                AlgorithmDetail(algorithm: algorithm)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(algorithm.title)
                                        .font(.body)
                                        .fontWeight(.medium)
                                    Text(algorithm.summary)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(3)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Code Blue")
            .navigationDestination(for: CodeBlueAlgorithm.self) { algorithm in
                AlgorithmDetail(algorithm: algorithm)
            }
        }
        // Two arrival paths, same guard: the tab may be built fresh with the
        // deep link already pending (onAppear), or already retained in the
        // detail column when it arrives (onChange).
        .onAppear(perform: pushInitialAlgorithmIfNeeded)
        .onChange(of: initialAlgorithm) { _, algorithm in
            if let algorithm { push(algorithm) }
        }
    }

    private func pushInitialAlgorithmIfNeeded() {
        guard let initialAlgorithm else { return }
        push(initialAlgorithm)
    }

    private func push(_ algorithm: CodeBlueAlgorithm) {
        path.append(algorithm)
        onInitialAlgorithmOpened?()
    }
    
    /// Groups algorithms under a heading.
    private struct Category: Identifiable {
        let id = UUID()
        let title: String
        let algorithms: [CodeBlueAlgorithm]
    }
}

/// Detail view for a single ACLS or PALS algorithm.
private struct AlgorithmDetail: View {
    let algorithm: CodeBlueAlgorithm
    
    var body: some View {
        List {
            // Summary
            Section {
                Text(algorithm.summary)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .lineSpacing(4)
            } header: {
                Label(algorithm.title, systemImage: "heart.fill")
                    .font(.headline)
            }
            
            // Steps
            Section("Algorithm Steps") {
                ForEach(Array(algorithm.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1).")
                            .font(.caption.monospaced())
                            .foregroundStyle(.secondary)
                        Text(step)
                            .font(.body)
                    }
                }
            }
            
            // Drug doses
            Section("Drug Doses") {
                ForEach(Array(algorithm.drugs.enumerated()), id: \.offset) { _, drug in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Image(systemName: "pills")
                            .accessibilityHidden(true)
                                .font(.caption)
                            Text(drug.name)
                                .fontWeight(.semibold)
                        }
                        Text("\(drug.dose) \(drug.route)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let note = drug.note, !note.isEmpty {
                            Text(note)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
        }
        .navigationTitle(algorithm.title)
    }
}

