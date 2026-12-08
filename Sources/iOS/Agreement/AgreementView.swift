import SwiftUI
import NurseVaultCore

/// First-launch agreement view shown when user hasn't accepted current terms.
struct AgreementView: View {
    @EnvironmentObject private var agreementManager: AgreementManager
    @State private var confirmedLicensedProfessional = false
    @State private var confirmedPhysicianDirection = false
    @State private var showingFullText = false
    
    private var agreement: AgreementVersion {
        agreementManager.getCurrentAgreement()
    }
    
    private var canAccept: Bool {
        confirmedLicensedProfessional && confirmedPhysicianDirection
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Professional Use Agreement")
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Text("Version \(agreement.version)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        Text("Effective \(agreement.effectiveDate.formatted(date: .long, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    // Summary
                    GroupBox {
                        Label("Summary", systemImage: "doc.text")
                            .font(.headline)
                        
                        Text(agreement.summary)
                            .font(.body)
                            .padding(.top, 4)
                    }
                    
                    // Required confirmations
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Required Confirmations")
                            .font(.headline)
                        
                        Toggle(isOn: $confirmedLicensedProfessional) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("I am a licensed healthcare professional")
                                    .font(.body)
                                
                                Text("I confirm I am an RN, NP, PA, MD, DO, or other licensed provider in good standing in my jurisdiction.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        
                        Toggle(isOn: $confirmedPhysicianDirection) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("I use this app under physician direction")
                                    .font(.body)
                                
                                Text("I understand this app is a supplemental tool only and does not replace clinical judgment or the standard of care.")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    
                    // Full text link
                    Button(action: { showingFullText = true }) {
                        HStack {
                            Image(systemName: "doc.text.magnifyingglass")
                            Text("Read Full Agreement Text")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    
                    // Accept button
                    Button(action: acceptAgreement) {
                        Text("I Agree")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canAccept)
                    .opacity(canAccept ? 1.0 : 0.5)
                    
                    // Footer
                    Text("By tapping 'I Agree', you accept the terms of this agreement and authorize your use of NurseVault under these conditions.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding()
            }
            .navigationTitle("Terms of Use")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .sheet(isPresented: $showingFullText) {
            AgreementFullTextView(agreement: agreement)
        }
    }
    
    private func acceptAgreement() {
        agreementManager.recordAcceptance(
            confirmedLicensedProfessional: confirmedLicensedProfessional,
            confirmedPhysicianDirection: confirmedPhysicianDirection
        )
    }
}

/// Modal sheet showing the full agreement text.
struct AgreementFullTextView: View {
    let agreement: AgreementVersion
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ScrollView {
                Text(agreement.fullText)
                    .font(.body)
                    .padding()
                    .textSelection(.enabled)
            }
            .navigationTitle("Full Agreement")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

/// Re-acceptance prompt shown when a new agreement version is available.
struct AgreementReAcceptanceView: View {
    @EnvironmentObject private var agreementManager: AgreementManager
    @Environment(\.dismiss) private var dismiss
    @State private var confirmedLicensedProfessional = false
    @State private var confirmedPhysicianDirection = false
    
    private var agreement: AgreementVersion {
        agreementManager.getCurrentAgreement()
    }
    
    private var canAccept: Bool {
        confirmedLicensedProfessional && confirmedPhysicianDirection
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Updated Terms Available", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)
                        
                        Text("A new version of our Professional Use Agreement is available. Please review and accept to continue using NurseVault.")
                            .font(.body)
                    }
                    
                    Divider()
                    
                    // Version comparison
                    GroupBox {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Version \(agreement.version)")
                                .font(.headline)
                            
                            Text("Effective \(agreement.effectiveDate.formatted(date: .long, time: .omitted))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    // Confirmations (same as first-launch)
                    VStack(alignment: .leading, spacing: 16) {
                        Toggle(isOn: $confirmedLicensedProfessional) {
                            Text("I remain a licensed healthcare professional")
                        }
                        
                        Toggle(isOn: $confirmedPhysicianDirection) {
                            Text("I continue to use this app under physician direction")
                        }
                    }
                    
                    // Buttons
                    HStack(spacing: 12) {
                        Button(action: { dismiss() }) {
                            Text("Remind Me Later")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        
                        Button(action: acceptAndDismiss) {
                            Text("Accept & Continue")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!canAccept)
                        .opacity(canAccept ? 1.0 : 0.5)
                    }
                }
                .padding()
            }
            .navigationTitle("Terms Update")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
    }
    
    private func acceptAndDismiss() {
        agreementManager.recordAcceptance(
            confirmedLicensedProfessional: confirmedLicensedProfessional,
            confirmedPhysicianDirection: confirmedPhysicianDirection
        )
        dismiss()
    }
}

#Preview {
    AgreementView()
        .environmentObject(AgreementManager())
}
