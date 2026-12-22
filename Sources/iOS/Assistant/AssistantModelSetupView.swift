import SwiftUI

/// The AI Assistant's model-setup surface: download progress, resume-after-
/// interruption (audit D-18), failure/retry states, and the experimental
/// disclaimer. Extracted from `AssistantChatView` so the chat file stays
/// focused on the conversation flow; shown by the chat view whenever the
/// model is not yet loaded.
struct AssistantModelSetupView: View {
    let config: AssistantSurfaceConfig

    @ObservationIgnored private let controller = AssistantController.shared

    var body: some View {
        VStack(spacing: 16) {
            switch controller.modelState {
            case .notDownloaded:
                modelDownloadSection
            case .loading:
                ContentUnavailableView(
                    "Loading AI Model…",
                    systemImage: "brain.head.profile",
                    description: Text("Preparing \(config.modelSizeText) model for private, on-device answers.")
                )
            case .loaded:
                EmptyView() // Should never reach here in this panel.
            case .failed(let message):
                ContentUnavailableView(
                    "Model Failed to Load",
                    systemImage: "exclamationmark.triangle",
                    description: Text(message)
                )
                Button("Retry") {
                    Task { _ = try? await controller.ensureModelLoaded() }
                }
                .buttonStyle(.borderedProminent)
            }

            Text(config.disclaimer)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .padding(.bottom, 6)
        }
        .padding()
    }

    /// Shown when no model file is available: offers the one-time, verified
    /// download and reflects its progress. `controller.downloader` is
    /// @Observable, so this panel updates as bytes arrive. When pieces from an
    /// interrupted download are already on disk, the panel says so and offers
    /// an explicit resume (audit D-18) — `startModelDownload()` skips verified
    /// pieces and continues the rest.
    @ViewBuilder
    private var modelDownloadSection: some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "AI Model Not Downloaded",
                systemImage: "arrow.down.circle",
                description: Text("Fetch the on-device model once (\(config.modelSizeText)). Answers stay private — inference runs entirely on this device.")
            )
            switch controller.downloader.state {
            case .idle:
                if let resume = controller.downloader.resumableDownload() {
                    Button("Resume Download (\(config.modelSizeText))") { controller.startModelDownload() }
                        .buttonStyle(.borderedProminent)
                    Text(String(
                        format: "%.1f of ~3.3 GB is already on disk (%d of %d pieces). "
                              + "Verified pieces are skipped; the rest resumes where it left off.",
                        Double(resume.bytesOnDisk) / 1_073_741_824,
                        resume.completedParts, resume.totalParts))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                } else {
                    Button("Download Model (\(config.modelSizeText))") { controller.startModelDownload() }
                        .buttonStyle(.borderedProminent)
                }
            case .downloading(let fraction, let bytes, let rate, let eta):
                ProgressView(value: fraction) {
                    Text(String(format: "Downloading… %.0f%%", fraction * 100))
                }
                Text(modelDownloadStatusLine(bytesReceived: bytes, rateBytesPerSec: rate, etaSeconds: eta))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Cancel", role: .destructive) { controller.downloader.cancel() }
            case .completed:
                ProgressView("Model verified — loading…")
            case .failed(let message):
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                Button("Retry Download") { controller.startModelDownload() }
                    .buttonStyle(.borderedProminent)
            }
        }
    }
}

/// One-line model-download status: bytes received, current smoothed speed,
/// and estimated time remaining once ~2 s of samples exist (audit §5 D-19).
func modelDownloadStatusLine(bytesReceived: Int64, rateBytesPerSec: Double, etaSeconds: Double) -> String {
    var text = String(format: "%.2f GB received", Double(bytesReceived) / 1_073_741_824)
    if rateBytesPerSec > 0 {
        text += String(format: " · %.1f MB/s", rateBytesPerSec / 1_048_576)
    }
    if etaSeconds >= 0 {
        let total = Int(etaSeconds.rounded())
        text += total >= 60
            ? String(format: " · ~%d min left", total / 60)
            : " · ~\(total) s left"
    }
    text += " · resumes where it left off"
    return text
}
