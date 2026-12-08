import Foundation
import CryptoKit
import os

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
    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "ModelDownloader")

    /// Identifier of the background download session. Transfers run in the
    /// OS process, so a ~1.7 GiB part survives screen-lock and app suspension
    /// (a foreground session is killed within seconds of backgrounding —
    /// the exact failure seen in live-device testing of build ≤107).
    public static let backgroundSessionIdentifier = "com.josephwoods.nursevault.modeldownload"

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

    @ObservationIgnored private var currentDownloadTask: URLSessionTask?
    @ObservationIgnored private var session: URLSession?
    @ObservationIgnored private var downloadDelegate: BackgroundDownloadDelegate?
    /// Pending part downloads keyed by task identifier; the background
    /// delegate resolves them when the OS reports completion.
    @ObservationIgnored private var continuations: [Int: CheckedContinuation<URL, Error>] = [:]
    @ObservationIgnored private var isRunning = false
    @ObservationIgnored private var activeModel: HostedModel = ModelDownloader.hostedModel
    @ObservationIgnored private var bytesBeforeCurrentPart: Int64 = 0

    public init() {}

    // MARK: - Paths

    public nonisolated static var modelsDirectory: URL {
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
        Self.log.info("cancel requested")
        // Cancelling a background task delivers didCompleteWithError(.cancelled)
        // to the delegate, which resumes the continuation; runDownload's defer
        // then invalidates the session. Do NOT invalidate here — that would
        // drop the cancellation event before the continuation resumes.
        currentDownloadTask?.cancel()
        currentDownloadTask = nil
        if case .downloading = state { state = .idle }
    }

    // MARK: - Download pipeline

    private func runDownload(of model: HostedModel) async throws -> URL {
        activeModel = model
        bytesBeforeCurrentPart = 0
        defer {
            session?.finishTasksAndInvalidate()
            session = nil
            currentDownloadTask = nil
            downloadDelegate = nil
            continuations.removeAll()
        }
        Self.log.info("runDownload start; totalSize=\(model.totalSizeBytes)")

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
        // BACKGROUND session: the transfer runs in the OS process and survives
        // screen lock / app suspension. A foreground session stalls the moment
        // the device locks — unusable for a 1.7 GiB part (build ≤107 failure).
        let config = URLSessionConfiguration.background(withIdentifier: Self.backgroundSessionIdentifier)
        config.timeoutIntervalForResource = 7200
        config.isDiscretionary = false          // user-initiated: never defer on the system's schedule
        config.sessionSendsLaunchEvents = true  // relaunch the app when a transfer finishes
        if #available(iOS 17.0, macOS 14.0, *) {
            config.allowsExpensiveNetworkAccess = true
            config.allowsConstrainedNetworkAccess = true
        }

        let delegate = BackgroundDownloadDelegate()
        delegate.onProgress = { [weak self] written, _ in
            Task { @MainActor in self?.updatePartProgress(bytesWrittenThisPart: written) }
        }
        delegate.onPartFinished = { [weak self] taskID, partURL, error in
            Task { @MainActor in self?.handlePartFinished(taskID, partURL, error) }
        }
        downloadDelegate = delegate
        let newSession = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        session = newSession

        // Cancel tasks left over from a previous launch (app killed mid-download):
        // they would otherwise race this run's fresh task onto the same part file.
        let stale = await withCheckedContinuation { (cont: CheckedContinuation<[URLSessionTask], Never>) in
            newSession.getAllTasks { tasks in cont.resume(returning: tasks) }
        }
        for task in stale where task.state == .running || task.state == .suspended {
            Self.log.info("cancelling stale task \(task.taskIdentifier) from a previous run")
            task.cancel()
        }

        let task = newSession.downloadTask(with: url)
        currentDownloadTask = task
        Self.log.info("starting background task \(task.taskIdentifier) for \(url.lastPathComponent, privacy: .public)")
        return try await withCheckedThrowingContinuation { continuation in
            continuations[task.taskIdentifier] = continuation
            task.resume()
        }
    }

    // MARK: - Progress / completion (driven by BackgroundDownloadDelegate)

    @MainActor private func updatePartProgress(bytesWrittenThisPart written: Int64) {
        guard case .downloading = state else { return }
        let received = bytesBeforeCurrentPart + written
        state = .downloading(
            fraction: ModelDownloader.fraction(received, of: activeModel),
            bytesDownloaded: received
        )
    }

    @MainActor private func handlePartFinished(_ taskID: Int, _ partURL: URL?, _ error: (any Error)?) {
        // removeValue makes double-delivery (didFinish + didCompleteWithError)
        // safe: only the first event resumes the continuation.
        guard let continuation = continuations.removeValue(forKey: taskID) else { return }
        if let error {
            Self.log.error("part task \(taskID) failed: \(error.localizedDescription, privacy: .public)")
            continuation.resume(throwing: error)
        } else if let partURL {
            Self.log.info("part task \(taskID) finished: \(partURL.lastPathComponent, privacy: .public)")
            continuation.resume(returning: partURL)
        } else {
            continuation.resume(throwing: ModelDownloaderError.noFile)
        }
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

/// Delegate for the background download session. Background sessions deliver
/// progress and completion here — never via per-task completion handlers —
/// and the OS keeps transfers alive while the app is suspended or terminated.
///
/// All callbacks arrive on the session's delegate queue. The part file exists
/// only for the duration of `didFinishDownloadingTo`, so it is moved to its
/// final path there (a rename; same volume). Closures are @Sendable and hop
/// to the MainActor themselves, keeping ModelDownloader's isolation intact.
private final class BackgroundDownloadDelegate: NSObject, URLSessionDownloadDelegate {
    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "ModelDownloader")

    var onProgress: (@Sendable (_ bytesWrittenThisPart: Int64, _ totalExpectedThisPart: Int64) -> Void)?
    var onPartFinished: (@Sendable (_ taskID: Int, _ partURL: URL?, _ error: (any Error & Sendable)?) -> Void)?

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64,
                    totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        onProgress?(totalBytesWritten, totalBytesExpectedToWrite)
    }

    func urlSession(_ session: URLSession,
                    downloadTask: URLSessionDownloadTask,
                    didFinishDownloadingTo location: URL) {
        let taskID = downloadTask.taskIdentifier

        // Reject non-2xx before moving the file into place.
        if let http = downloadTask.response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            Self.log.error("task \(taskID) got HTTP \(http.statusCode)")
            try? FileManager.default.removeItem(at: location)
            onPartFinished?(taskID, nil, ModelDownloaderError.httpStatus(http.statusCode))
            return
        }

        // Part path mirrors downloadPart's `destination`: Application Support/Models
        // under the piece's file name (derived from the original request URL).
        guard let fileName = downloadTask.originalRequest?.url?.lastPathComponent else {
            onPartFinished?(taskID, nil, ModelDownloaderError.noFile)
            return
        }
        let destination = ModelDownloader.modelsDirectory.appendingPathComponent(fileName)
        do {
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: location, to: destination)
            Self.log.info("task \(taskID) wrote \(destination.lastPathComponent, privacy: .public)")
            onPartFinished?(taskID, destination, nil)
        } catch {
            Self.log.error("task \(taskID) move failed: \(error.localizedDescription, privacy: .public)")
            onPartFinished?(taskID, nil, error as NSError)
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        // Successful downloads already finished in didFinishDownloadingTo; the
        // downloader de-dupes via its continuation map. This path surfaces
        // failures and cancellations (NSURLErrorCancelled).
        if let error {
            Self.log.error("task \(task.taskIdentifier) completed with error: \(error.localizedDescription, privacy: .public)")
            onPartFinished?(task.taskIdentifier, nil, error as NSError)
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Self.log.info("background session delivered all pending events")
    }
}
