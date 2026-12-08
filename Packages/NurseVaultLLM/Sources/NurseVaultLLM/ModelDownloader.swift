import Foundation
import CryptoKit

/// A model hosted as GitHub Releases assets, split into pieces because GitHub
/// caps each individual release asset at 2 GiB. The app downloads the pieces
/// in order, concatenates them, and only uses the assembled file once its
/// SHA-256 matches `sha256`.
public struct HostedModel: Sendable {
    /// Final GGUF file name on disk (same name used when bundled into an app).
    public let fileName: String
    /// Piece download URLs, concatenated in this order.
    public let partURLs: [URL]
    /// Expected byte size of each piece, used to skip already-downloaded
    /// pieces when resuming.
    public let partSizes: [Int64]
    /// Expected byte size of the assembled GGUF.
    public let totalSizeBytes: Int64
    /// Expected SHA-256 of the assembled GGUF (hex, lowercase).
    public let sha256: String
    /// Human-facing release page, for support/error copy.
    public let releasePageURL: URL?

    public init(
        fileName: String,
        partURLs: [URL],
        partSizes: [Int64],
        totalSizeBytes: Int64,
        sha256: String,
        releasePageURL: URL? = nil
    ) {
        self.fileName = fileName
        self.partURLs = partURLs
        self.partSizes = partSizes
        self.totalSizeBytes = totalSizeBytes
        self.sha256 = sha256
        self.releasePageURL = releasePageURL
    }
}

/// Errors surfaced by `ModelDownloader` to the UI.
public enum ModelDownloaderError: LocalizedError, Sendable {
    case alreadyRunning
    case httpStatus(Int)
    case noFile
    case sizeMismatch(expected: Int64, actual: Int64)
    case checksumMismatch(expected: String, actual: String)

    public var errorDescription: String? {
        switch self {
        case .alreadyRunning:
            return "A download is already in progress."
        case .httpStatus(let code):
            return "Download failed with HTTP \(code)."
        case .noFile:
            return "Download returned no file."
        case .sizeMismatch(let expected, let actual):
            return "Assembled model is \(actual) bytes; expected \(expected)."
        case .checksumMismatch(let expected, let actual):
            return "Model failed its integrity check (SHA-256 mismatch). Expected \(expected), got \(actual). Completed pieces were kept, so retrying resumes."
        }
    }
}

/// Downloads a GGUF model into Application Support/Models with progress
/// reporting, verifies it with SHA-256, then hands the file to `LlamaEngine`.
///
/// Distribution: the model lives on the developer's own GitHub Releases
/// (`woodzieman/NurseVault`), split under the 2 GiB per-asset cap. There is no
/// dependency on third-party model hubs, and downloads are user-initiated
/// only — the model file never phones home and never leaves the device, which
/// keeps the app's privacy story intact.
///
/// Builds that bundle the model inline (under `LLMModels/` in the app) skip
/// downloading entirely: `resolvedModelURL()` prefers the bundled copy.
@Observable
@MainActor
public final class ModelDownloader {
    public enum State: Equatable {
        case idle
        case downloading(fraction: Double, bytesDownloaded: Int64)
        case completed(URL)
        case failed(String)
    }

    // MARK: - Hosted model catalog

    /// MedGemma 2 E4B Instruct (UD quantization, IQ2_M, ~3.3 GB), hosted as two
    /// 1.65 GiB pieces on GitHub Releases tag `models-v1`.
    public static let hostedModel = HostedModel(
        fileName: "medgemma-2-E4B-it-UD-IQ2_M.gguf",
        partURLs: [
            URL(string: "https://github.com/woodzieman/NurseVault/releases/download/models-v1/medgemma-2-E4B-it-UD-IQ2_M.gguf.001")!,
            URL(string: "https://github.com/woodzieman/NurseVault/releases/download/models-v1/medgemma-2-E4B-it-UD-IQ2_M.gguf.002")!,
        ],
        partSizes: [1_772_539_504, 1_772_539_504],
        totalSizeBytes: 3_545_079_008,
        sha256: "cde46226c11d6b0b946bfdc8a8d0a730dbbbda3298b379ce838c5a093acefc51",
        releasePageURL: URL(string: "https://github.com/woodzieman/NurseVault/releases/tag/models-v1")
    )

    /// Model file name, whether bundled inline or downloaded.
    public static let bundledModelName = hostedModel.fileName

    /// Rough on-disk size of the model, for UI copy.
    public static let bundledModelSizeBytes: Int64 = hostedModel.totalSizeBytes

    // MARK: - State

    public private(set) var state: State = .idle

    @ObservationIgnored private var currentDownloadTask: URLSessionDownloadTask?
    @ObservationIgnored private var session: URLSession?
    @ObservationIgnored private var progressPoller: Task<Void, Never>?
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var activeModel: HostedModel = ModelDownloader.hostedModel
    @ObservationIgnored private var bytesBeforeCurrentPart: Int64 = 0

    public init() {}

    // MARK: - Paths

    public static var modelsDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("Models", isDirectory: true)
    }

    public var modelsDirectory: URL { Self.modelsDirectory }

    public func localURL(for name: String = ModelDownloader.hostedModel.fileName) -> URL {
        Self.modelsDirectory.appendingPathComponent(name)
    }

    // MARK: - Model resolution (bundled first, downloaded second)

    /// URL of a model copy bundled inside the app, if this build ships one.
    public static func bundledModelURL(bundle: Bundle = .main) -> URL? {
        // Folder references land in `resourceURL`: the bundle root on iOS,
        // Contents/Resources on macOS.
        guard let resourceURL = bundle.resourceURL else { return nil }
        let url = resourceURL.appendingPathComponent("LLMModels/").appendingPathComponent(bundledModelName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// True when a model file is bundled in the app (no download required).
    public var isBundledModelAvailable: Bool {
        Self.bundledModelURL() != nil
    }

    /// The model to load: the bundled copy when present, otherwise a previously
    /// downloaded, size-verified copy in Application Support/Models. Returns
    /// nil when neither exists — the caller should offer `startDownload()`.
    public static func resolvedModelURL(bundle: Bundle = .main) -> URL? {
        if let bundled = bundledModelURL(bundle: bundle) { return bundled }
        let downloaded = modelsDirectory.appendingPathComponent(hostedModel.fileName)
        guard let size = fileSize(at: downloaded), size == hostedModel.totalSizeBytes else { return nil }
        return downloaded
    }

    // MARK: - Download API

    /// Fire-and-forget download that drives `state` for UI observation.
    /// Already-complete pieces are skipped, so this doubles as resume.
    public func startDownload(model: HostedModel = ModelDownloader.hostedModel) {
        guard !isRunning else { return }
        isRunning = true
        state = .downloading(fraction: 0, bytesDownloaded: 0)
        Task { [weak self] in
            guard let self else { return }
            _ = try? await self.runDownload(of: model)
            self.isRunning = false
        }
    }

    /// Awaiting variant of `startDownload`: returns the verified model URL (or
    /// throws). `state` updates identically, so observers keep working.
    @discardableResult
    public func download(model: HostedModel = ModelDownloader.hostedModel) async throws -> URL {
        guard !isRunning else { throw ModelDownloaderError.alreadyRunning }
        isRunning = true
        defer { isRunning = false }
        state = .downloading(fraction: 0, bytesDownloaded: 0)
        return try await runDownload(of: model)
    }

    public func cancel() {
        currentDownloadTask?.cancel()
        currentDownloadTask = nil
        progressPoller?.cancel()
        progressPoller = nil
        session?.finishTasksAndInvalidate()
        session = nil
        if case .downloading = state { state = .idle }
    }

    // MARK: - Download pipeline

    private func runDownload(of model: HostedModel) async throws -> URL {
        activeModel = model
        bytesBeforeCurrentPart = 0
        defer {
            stopProgressPolling()
            session?.finishTasksAndInvalidate()
            session = nil
            currentDownloadTask = nil
        }

        do {
            let fm = FileManager.default
            try fm.createDirectory(at: Self.modelsDirectory, withIntermediateDirectories: true)
            let destination = Self.modelsDirectory.appendingPathComponent(model.fileName)

            // Fully assembled file from a previous run: done, no re-download.
            if let size = Self.fileSize(at: destination), size == model.totalSizeBytes {
                state = .completed(destination)
                return destination
            }
            // Stale or partial assembly: remove it. Existing pieces still
            // allow the download to resume.
            if fm.fileExists(atPath: destination.path) {
                try fm.removeItem(at: destination)
            }

            var bytesDone: Int64 = 0
            var assembledParts: [URL] = []
            for (index, partURL) in model.partURLs.enumerated() {
                try Task.checkCancellation()
                let expectedPartSize = model.partSizes[index]
                let localPart = Self.modelsDirectory.appendingPathComponent(partURL.lastPathComponent)

                // Resume: skip a piece that is already on disk at full size.
                if let size = Self.fileSize(at: localPart), size == expectedPartSize {
                    bytesDone += size
                    state = .downloading(
                        fraction: Self.fraction(bytesDone, of: model),
                        bytesDownloaded: bytesDone
                    )
                    assembledParts.append(localPart)
                    continue
                }

                bytesBeforeCurrentPart = bytesDone
                let downloadedPart = try await downloadPart(partURL, to: localPart)
                bytesDone += expectedPartSize
                state = .downloading(
                    fraction: Self.fraction(bytesDone, of: model),
                    bytesDownloaded: bytesDone
                )
                assembledParts.append(downloadedPart)
            }

            try Task.checkCancellation()

            // Assemble + verify off the main actor. Streaming I/O keeps memory
            // flat regardless of model size.
            let dest = destination
            let expectedHash = model.sha256.lowercased()
            let total = model.totalSizeBytes
            let parts = assembledParts
            try await Task.detached(priority: .utility) {
                try ModelDownloader.assemble(parts: parts, into: dest, expectedSize: total)
                let digest = try ModelDownloader.sha256(of: dest)
                guard digest == expectedHash else {
                    try? FileManager.default.removeItem(at: dest)
                    throw ModelDownloaderError.checksumMismatch(expected: expectedHash, actual: digest)
                }
                // Verified — the piece files are no longer needed.
                for part in parts where part != dest {
                    try? FileManager.default.removeItem(at: part)
                }
            }.value

            state = .completed(destination)
            return destination
        } catch {
            if Self.isCancellation(error) {
                state = .idle
            } else {
                state = .failed(error.localizedDescription)
            }
            throw error
        }
    }

    private func downloadPart(_ url: URL, to destination: URL) async throws -> URL {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForResource = 7200
        // Large downloads should survive brief app-backgrounding.
        if #available(iOS 17.0, macOS 14.0, *) {
            config.allowsExpensiveNetworkAccess = true
            config.allowsConstrainedNetworkAccess = true
        }
        let newSession = URLSession(configuration: config)
        session = newSession

        return try await withCheckedThrowingContinuation { continuation in
            let task = newSession.downloadTask(with: url) { tempURL, response, error in
                Task { @MainActor in
                    if let error {
                        continuation.resume(throwing: error)
                        return
                    }
                    if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
                        continuation.resume(throwing: ModelDownloaderError.httpStatus(http.statusCode))
                        return
                    }
                    guard let tempURL else {
                        continuation.resume(throwing: ModelDownloaderError.noFile)
                        return
                    }
                    do {
                        if FileManager.default.fileExists(atPath: destination.path) {
                            try FileManager.default.removeItem(at: destination)
                        }
                        try FileManager.default.moveItem(at: tempURL, to: destination)
                        continuation.resume(returning: destination)
                    } catch {
                        continuation.resume(throwing: error)
                    }
                }
            }
            currentDownloadTask = task
            startProgressPolling()
            task.resume()
        }
    }

    // MARK: - Progress

    private func startProgressPolling() {
        guard progressPoller == nil else { return }
        progressPoller = Task { [weak self] in
            while !Task.isCancelled {
                guard let self, let task = self.currentDownloadTask, task.state == .running else { break }
                if case .downloading = self.state {
                    let received = self.bytesBeforeCurrentPart + task.progress.completedUnitCount
                    self.state = .downloading(
                        fraction: ModelDownloader.fraction(received, of: self.activeModel),
                        bytesDownloaded: received
                    )
                }
                try? await Task.sleep(for: .milliseconds(250))
            }
            self?.progressPoller = nil
        }
    }

    private func stopProgressPolling() {
        progressPoller?.cancel()
        progressPoller = nil
    }

    // MARK: - Pure helpers (testable, no network)

    /// Concatenates `parts` into `destination` with streaming I/O (memory stays
    /// flat regardless of model size) and enforces the expected total size.
    public nonisolated static func assemble(parts: [URL], into destination: URL, expectedSize: Int64) throws {
        let fm = FileManager.default
        if fm.fileExists(atPath: destination.path) {
            try fm.removeItem(at: destination)
        }
        fm.createFile(atPath: destination.path, contents: nil)
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }

        let chunkSize = 4 * 1024 * 1024
        var total: Int64 = 0
        for part in parts {
            let input = try FileHandle(forReadingFrom: part)
            while true {
                guard let chunk = try input.read(upToCount: chunkSize), !chunk.isEmpty else { break }
                try output.write(contentsOf: chunk)
                total += Int64(chunk.count)
            }
            try input.close()
        }
        guard total == expectedSize else {
            try? fm.removeItem(at: destination)
            throw ModelDownloaderError.sizeMismatch(expected: expectedSize, actual: total)
        }
    }

    /// Streaming SHA-256 (lowercase hex). Constant memory regardless of file size.
    public nonisolated static func sha256(of url: URL) throws -> String {
        var hasher = SHA256()
        let input = try FileHandle(forReadingFrom: url)
        defer { try? input.close() }
        while let chunk = try input.read(upToCount: 4 * 1024 * 1024), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    nonisolated static func fileSize(at url: URL) -> Int64? {
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize else { return nil }
        return Int64(size)
    }

    nonisolated static func fraction(_ bytes: Int64, of model: HostedModel) -> Double {
        guard model.totalSizeBytes > 0 else { return 0 }
        return min(1.0, Double(bytes) / Double(model.totalSizeBytes))
    }

    nonisolated static func isCancellation(_ error: Error) -> Bool {
        if error is CancellationError { return true }
        if let urlError = error as? URLError { return urlError.code == .cancelled }
        return false
    }
}
