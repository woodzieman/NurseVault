import SwiftUI
import UniformTypeIdentifiers
import NurseVaultCore

/// JSON payload wrapper so the audit trail can be shared via ShareLink on
/// both iOS and macOS (UIApplication is unavailable on macOS).
struct AuditTrailJSON: Transferable {
    let data: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .json) { $0.data }
    }
}

/// Settings view showing agreement status and audit trail.
struct AgreementSettingsView: View {
    @EnvironmentObject private var agreementManager: AgreementManager
    @State private var showingAuditTrail = false
    @State private var showingFullText = false
    
    private var agreement: AgreementVersion {
        agreementManager.getCurrentAgreement()
    }
    
    private var status: AgreementStatus {
        agreementManager.status
    }
    
    var body: some View {
        List {
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Current Agreement Version")
                            .font(.headline)
                        
                        Text("Version \(agreement.version)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    
                    Spacer()
                    
                    if status.hasAcceptedCurrent {
                        Label("Accepted", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    } else {
                        Label("Pending", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                    }
                }
                
                if let lastDate = status.lastAcceptedDate {
                    HStack {
                        Text("Last Accepted")
                            .foregroundStyle(.secondary)
                        
                        Spacer()
                        
                        Text(lastDate.formatted(date: .abbreviated, time: .shortened))
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
            }
            
            Section("Audit Trail") {
                Button(action: { showingAuditTrail = true }) {
                    HStack {
                        Label("View Acceptance History", systemImage: "list.bullet.clipboard")
                        
                        Spacer()
                        
                        Text("\(agreementManager.auditTrail.count) entries")
                            .foregroundStyle(.secondary)
                    }
                }
                
                if let exportData = agreementManager.exportAuditTrail(), !exportData.isEmpty {
                    ShareLink(
                        item: AuditTrailJSON(data: exportData),
                        preview: SharePreview("NurseVault Agreement Audit Trail")
                    ) {
                        Label("Export Audit Trail", systemImage: "square.and.arrow.up")
                    }
                }
            }
            
            Section("Agreement Text") {
                Button(action: { showingFullText = true }) {
                    Label("View Current Agreement", systemImage: "doc.text")
                }
                
                if let termsURL = URL(string: "https://developers.google.com/health-ai-developer-foundations/terms") {
                    Link(destination: termsURL) {
                        Label("Google HAI-DEF Terms", systemImage: "link")
                    }
                }
            }
        }
        .navigationTitle("Agreement & Compliance")
        .sheet(isPresented: $showingAuditTrail) {
            AuditTrailView()
        }
        .sheet(isPresented: $showingFullText) {
            AgreementFullTextView(agreement: agreement)
        }
    }
    
}

/// View showing the full audit trail of agreement acceptances.
struct AuditTrailView: View {
    @EnvironmentObject private var agreementManager: AgreementManager
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            List(agreementManager.auditTrail) { acceptance in
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Version \(acceptance.agreementVersion)")
                            .font(.headline)
                        
                        Spacer()
                        
                        Text(acceptance.acceptedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Label("Licensed Professional", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        
                        Label("Physician Direction", systemImage: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                    
                    Text("App Version: \(acceptance.appVersion)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    
                    Text("Device ID: \(acceptance.deviceIdentifier.prefix(8))…")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Acceptance History")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .overlay {
                if agreementManager.auditTrail.isEmpty {
                    ContentUnavailableView(
                        "No Acceptance History",
                        systemImage: "doc.text.magnifyingglass",
                        description: Text("Agreement acceptances will appear here.")
                    )
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        AgreementSettingsView()
            .environmentObject(AgreementManager())
    }
}
