import SwiftUI
import NurseVaultCore

/// Dedicated sidebar tab for the built-in resuscitation algorithms and
/// emergency reference. Shows all algorithms — adult, pediatric, and neonatal —
/// organized by clinical scenario.
struct CodeBlueView: View {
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
        NavigationStack {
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
        }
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

