import SwiftUI
import NurseVaultCore
#if canImport(UIKit)
import UIKit
import Vision
import CoreGraphics
import ImageIO
#endif

/// Camera capture and document OCR for the Add menu.
///
/// These are only offered where a live camera makes sense (iPhone and
/// iPads with a camera): the Mac hides both buttons, and the watch app
/// is read-only. Everything runs on device — the camera and the Vision
/// OCR never touch the network.
enum CameraSupport {
    #if canImport(UIKit)
    @MainActor static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }
    #else
    static let isAvailable = false
    #endif
}

#if canImport(UIKit)

/// The capture + OCR content for the Take Photo and Scan & OCR import
/// flows. Rendered inside `ImportView`'s form; saves directly to the
/// library and dismisses.
struct CameraImportSection: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    let kind: ImportKind
    let section: VaultSection?
    /// The folder the capture started from, if any.
    var folder: VaultFolder? = nil
    /// Resolves the save folder at save time (the parent ImportView owns
    /// folder creation for its "New Folder…" option). When nil, `folder` is
    /// used as-is.
    var resolveFolder: (@MainActor () -> VaultFolder?)? = nil

    @State private var capturedImage: UIImage?
    @State private var showingCamera = false
    @State private var ocrTitle = ""
    @State private var ocrText = ""
    @State private var ocrInProgress = false
    /// Handle for the in-flight Vision OCR request so a dismissed sheet or
    /// a retake cancels the stale pass instead of letting it finish
    /// invisibly (and overwrite a newer capture's result).
    @State private var ocrTask: Task<Void, Never>?
    /// Incremented on every OCR start. A pass only clears `ocrInProgress`
    /// while it is still the newest, so a superseded pass can't stomp a
    /// newer run's state and a cancel with no successor still clears it
    /// (fourth-pass audit, finding 6).
    @State private var ocrGeneration = 0
    @State private var showingErrorAlert = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            Section {
                if let image = capturedImage {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity)
                        .frame(maxHeight: 220)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    Button("Retake", systemImage: "arrow.clockwise") {
                        capturedImage = nil
                        if kind == .ocr {
                            ocrText = ""
                        }
                        showingCamera = true
                    }
                    .accessibilityLabel("Retake photo with camera")
                } else {
                    Button {
                        showingCamera = true
                    } label: {
                        Label("Open Camera", systemImage: "camera")
                    }
                    .accessibilityLabel("Open camera to take a photo of a document or reference material")
                }
            } footer: {
                Text(
                    kind == .ocr
                        ? "Point the camera at a printed reference — a drug label, a lab sheet — and capture it. The text is read on device and becomes an editable, searchable note."
                        : "Captures a photo from the camera and stores it as an image that syncs like any other document."
                )
            }

            if kind == .ocr {
                Section("Recognized Text") {
                    TextField("Title", text: $ocrTitle)
                    ZStack(alignment: .topTrailing) {
                        TextField("Recognized text", text: $ocrText, axis: .vertical)
                            .lineLimit(5...16)
                        if ocrInProgress {
                            ProgressView()
                                .padding(.trailing, 8)
                                .padding(.top, 8)
                        }
                    }
                }
            }

            Section {
                if kind == .camera {
                    Button("Save Photo", systemImage: "checkmark") {
                        saveCapturedPhoto()
                    }
                    .accessibilityLabel("Save captured photo to library")
                    .disabled(capturedImage == nil)
                } else {
                    Button(ocrInProgress ? "Reading…" : "Save Note", systemImage: "checkmark") {
                        saveOCRNote()
                    }
                    .accessibilityLabel(ocrInProgress ? "Reading text from photo, please wait" : "Save OCR note to library")
                    .disabled(ocrInProgress || ocrText.isEmpty)
                }
            }
        }
        .sheet(isPresented: $showingCamera) {
            CameraCaptureSheet(isPresented: $showingCamera) { captured in
                capturedImage = captured
                if kind == .ocr {
                    startOCR(captured)
                }
            }
        }
        .alert("Couldn't Save", isPresented: $showingErrorAlert) {
            Button("OK") { }
        } message: {
            Text(errorMessage ?? "")
        }
        .onDisappear {
            // The import sheet can be dismissed mid-OCR; cancel the stale
            // pass so its completion can't mutate a gone view's state.
            ocrTask?.cancel()
        }
    }

    private func saveCapturedPhoto() {
        guard let capturedImage,
              let data = capturedImage.jpegData(compressionQuality: 0.8) else { return }
        let name = "photo-\(Int(Date.now.timeIntervalSince1970)).jpg"
        if let imported = try? FileSupport.importFile(
            data: data,
            suggestedName: name,
            suggestedMIMEType: "image/jpeg"
        ) {
            let targetFolder = resolveFolder?() ?? folder
            library.addDocument(
                imported: imported,
                to: targetFolder?.section ?? section,
                in: targetFolder
            )
            dismiss()
        } else {
            errorMessage = "The photo couldn't be imported."
            showingErrorAlert = true
        }
    }

    private func startOCR(_ image: UIImage) {
        // A retake cancels the previous pass first.
        ocrTask?.cancel()
        ocrGeneration += 1
        let generation = ocrGeneration
        ocrInProgress = true
        ocrTask = Task {
            defer {
                // Only the newest pass clears the flag: a cancelled
                // (superseded) pass must not stomp a newer run's state, and
                // a cancellation with no successor still clears it.
                if generation == ocrGeneration { ocrInProgress = false }
            }
            do {
                let result = try await OCRSupport.recognizeText(image: image)
                guard !Task.isCancelled else { return }
                if result.isEmpty {
                    errorMessage = "No text was detected in the photo. You can try retaking it in better light, or type your notes manually below."
                    showingErrorAlert = true
                }
                ocrText = result
            } catch {
                guard !Task.isCancelled else { return }
                errorMessage = "Couldn't read text from the photo. Retake it in better light, or type the text yourself."
                showingErrorAlert = true
            }
        }
    }

    private func saveOCRNote() {
        let trimmed = ocrTitle.trimmingCharacters(in: .whitespaces)
        let date = Date.now.formatted(date: .abbreviated, time: .omitted)
        let targetFolder = resolveFolder?() ?? folder
        library.addNote(
            title: trimmed.isEmpty ? "Scanned \(date)" : trimmed,
            body: ocrText,
            to: targetFolder?.section ?? section,
            in: targetFolder
        )
        dismiss()
    }
}

/// Hosts the full-screen `UIImagePickerController` camera UI in a sheet.
struct CameraCaptureSheet: UIViewControllerRepresentable {
    @Binding var isPresented: Bool
    let onCapture: (UIImage) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onCapture: onCapture)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.delegate = context.coordinator
        context.coordinator.isPresented = $isPresented
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onCapture: (UIImage) -> Void
        var isPresented: Binding<Bool>?

        init(onCapture: @escaping (UIImage) -> Void) {
            self.onCapture = onCapture
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = (info[.editedImage] as? UIImage) ?? (info[.originalImage] as? UIImage)
            if let image {
                onCapture(image)
            }
            // Close the sheet hosting the camera UI.
            isPresented?.wrappedValue = false
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            isPresented?.wrappedValue = false
        }
    }
}

/// On-device text recognition (Apple Vision) for scanned documents.
enum OCRSupport {

    enum Error: LocalizedError {
        case noImage

        var errorDescription: String? {
            switch self {
            case .noImage: "The photo couldn't be read."
            }
        }
    }

    /// Recognizes the text of a JPEG, one recognized line per row.
    ///
    /// The whole request is built and run on one detached thread, so no
    /// non-Sendable Vision objects cross actor boundaries.
    ///
    /// - Parameter recognitionLanguages: BCP-47 style codes (e.g. "en",
    ///   "ch"). Defaults to `["en"]`.
    static func recognizeText(image: UIImage, recognitionLanguages: [String] = ["en"]) async throws -> String {
        let task = Task.detached(priority: .userInitiated) {
            guard let cgImage = image.cgImage else {
                throw Error.noImage
            }
            // Read results from the request after `perform` returns instead of
            // mutating captured vars inside the handler closure — the closure can
            // run on a Vision-internal queue, which made the old pattern an
            // unsynchronized cross-thread write (audit §3.1).
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = recognitionLanguages

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            try handler.perform([request])
            return (request.results ?? [])
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: "\n")
        }
        return try await task.value
    }
}

#endif
