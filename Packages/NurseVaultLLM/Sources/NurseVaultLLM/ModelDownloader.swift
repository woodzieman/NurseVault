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
    /// Expected SHA-256 (hex, lowercase) of each piece, in `partURLs` order.
    /// Empty (or short) disables per-piece verification — older catalogs and
    /// test models omit it (audit F5).
    public let partSHA256: [String]
    /// Human-facing release page, for support/error copy.
    public let releasePageURL: URL?

    public init(
        fileName: String,
        partURLs: [URL],
        partSizes: [Int64],
        totalSizeBytes: Int64,
        sha256: String,
        partSHA256: [String] = [],
        releasePageURL: URL? = nil
    ) {
        self.fileName = fileName
        self.partURLs = partURLs
        self.partSizes = partSizes
        self.totalSizeBytes = totalSizeBytes
        self.sha256 = sha256
        self.partSHA256 = partSHA256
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
    /// A piece failed its per-piece SHA-256 check twice (audit F5).
    case pieceChecksumMismatch(piece: Int)
    /// The volume can't hold the model plus its download working set (F7).
    case insufficientDiskSpace(requiredBytes: Int64)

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
        case .pieceChecksumMismatch(let piece):
            return "Download piece \(piece) failed its integrity check twice. The server may have served a corrupt file — tap Retry to re-download that piece."
        case .insufficientDiskSpace(let requiredBytes):
            let gb = Double(requiredBytes) / 1_073_741_824
            return String(format: "Not enough free space — the model needs about %.1f GB free. Free up space, then try again.", gb)
        }
    }
}


/// Builds a release URL without force-unwrapping: a malformed constant
/// would surface as a download failure, never a crash at startup.
func nurseVaultReleaseURL(_ path: String, isFullURL: Bool = false) -> URL {
    let string = isFullURL ? path
        : "https://github.com/woodzieman/NurseVault/releases/download/models-v1/\(path)"
    return URL(string: string) ?? URL(fileURLWithPath: "/")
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
        /// `rateBytesPerSec` is an exponentially smoothed transfer speed
        /// (0 until ~2 s of samples exist); `etaSeconds` is the estimated
        /// time to finish at that rate (-1 when unknown). Audit §5 D-19.
        case downloading(fraction: Double, bytesDownloaded: Int64, rateBytesPerSec: Double, etaSeconds: Double)
        case completed(URL)
        case failed(String)
    }

    // MARK: - Hosted model catalog

    /// MedGemma 2 E4B Instruct (UD quantization, IQ2_M, ~3.3 GB), hosted as two
    /// 1.65 GiB pieces on GitHub Releases tag `models-v1`.
    public static let hostedModel = HostedModel(
        fileName: "medgemma-2-E4B-it-UD-IQ2_M.gguf",
        partURLs: [
            nurseVaultReleaseURL("medgemma-2-E4B-it-UD-IQ2_M.gguf.001"),
            nurseVaultReleaseURL("medgemma-2-E4B-it-UD-IQ2_M.gguf.002"),
        ],
        partSizes: [1_772_539_504, 1_772_539_504],
        totalSizeBytes: 3_545_079_008,
        sha256: "cde46226c11d6b0b946bfdc8a8d0a730dbbbda3298b379ce838c5a093acefc51",
        // Per-piece hashes (audit F5): computed from the canonical split of
        // the assembled GGUF — the same bytes the release's SHA256SUMS.txt
        // publishes. A piece that is wrong-at-full-size is detected and
        // re-downloaded instead of trapping the user in a retry loop.
        partSHA256: [
            "1205d2237ad8427e6b6bb6a65dcb232648da9232f2a5fd3017402e209fb99463",
            "d1e4cd82ea0415cb00f2f80a2d55f914be84292ad5c8f2913e8a2d05aee1b0c1",
        ],
        releasePageURL: nurseVaultReleaseURL("https://github.com/woodzieman/NurseVault/releases/tag/models-v1", isFullURL: true)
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
    /// Speed/ETA estimation state (audit §5 D-19), reset per piece.
    @ObservationIgnored private var rateSampleDate: Date?
    @ObservationIgnored private var rateSampleBytes: Int64 = 0
    @ObservationIgnored private var smoothedRate: Double = 0

    // MARK: - Cold-relaunch event drain (pause/terminate → resume)

    /// Session created by `handleBackgroundSessionRelaunch` to receive the
    /// events the OS buffered while the app was terminated. Held until the
    /// events are fully delivered.
    private static var drainSession: URLSession?
    /// The system completion handler, stored for the duration of the drain.
    private static var drainCompletion: (() -> Void)?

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
        // Start the progress readout at whatever is already on disk so a
        // resumed download doesn't appear to restart from zero (audit F6d).
        let resume = resumableDownload(model: model)
        state = .downloading(
            fraction: resume?.fraction ?? 0,
            bytesDownloaded: resume?.bytesOnDisk ?? 0,
            rateBytesPerSec: 0,
            etaSeconds: -1
        )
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
        let resume = resumableDownload(model: model)
        state = .downloading(
            fraction: resume?.fraction ?? 0,
            bytesDownloaded: resume?.bytesOnDisk ?? 0,
            rateBytesPerSec: 0,
            etaSeconds: -1
        )
        return try await runDownload(of: model)
    }

    // MARK: Resume / storage introspection

    /// A download that can resume from pieces already on disk (audit F6 /
    /// §5 D-18). The setup panel shows this instead of the cold idle state.
    public struct ResumableDownload: Equatable, Sendable {
        public let bytesOnDisk: Int64
        public let completedParts: Int
        public let totalParts: Int
        public let totalSizeBytes: Int64
        /// Fraction of the whole model already on disk.
        public var fraction: Double {
            totalSizeBytes > 0 ? min(1, Double(bytesOnDisk) / Double(totalSizeBytes)) : 0
        }
    }

    /// Pieces of `model` already on disk at full size. Nil when nothing is
    /// resumable. Counts only whole-size pieces — a background transfer
    /// either completed its piece or left nothing behind, and a wrong-size
    /// leftover is corrupt, not progress.
    public func resumableDownload(model: HostedModel = ModelDownloader.hostedModel) -> ResumableDownload? {
        var bytesOnDisk: Int64 = 0
        var completed = 0
        for (index, partURL) in model.partURLs.enumerated() {
            let local = Self.modelsDirectory.appendingPathComponent(partURL.lastPathComponent)
            guard let size = Self.fileSize(at: local), size == model.partSizes[index] else { continue }
            bytesOnDisk += size
            completed += 1
        }
        guard completed > 0 else { return nil }
        return ResumableDownload(
            bytesOnDisk: bytesOnDisk,
            completedParts: completed,
            totalParts: model.partURLs.count,
            totalSizeBytes: model.totalSizeBytes
        )
    }

    /// Every file this model occupies on disk (assembled GGUF, leftover
    /// pieces, persisted resume data) — for the Settings "Delete AI model"
    /// action (audit §5 D-21).
    public static func storedFileURLs(model: HostedModel = hostedModel) -> [URL] {
        var urls = [modelsDirectory.appendingPathComponent(model.fileName)]
        for partURL in model.partURLs {
            let local = modelsDirectory.appendingPathComponent(partURL.lastPathComponent)
            urls.append(local)
            urls.append(local.appendingPathExtension("resume"))
        }
        return urls
    }

    /// True when any part of the model (assembled file, piece, resume data)
    /// exists on disk — the Settings "Delete AI model" row only makes sense
    /// then (audit §5 D-21).
    public static func hasStoredModelFiles(model: HostedModel = hostedModel) -> Bool {
        storedFileURLs(model: model).contains { FileManager.default.fileExists(atPath: $0.path) }
    }

    /// Deletes everything the model occupies on disk (audit §5 D-21): the
    /// assembled GGUF, leftover pieces, and persisted resume data. A running
    /// download is cancelled first; removal runs off the main actor because
    /// freeing ~3.3 GB can take a moment. After this returns, `resumableDownload`
    /// is nil and the setup panel offers a cold start.
    public func deleteStoredModel(model: HostedModel = ModelDownloader.hostedModel) async {
        if isRunning { cancel() }
        let urls = Self.storedFileURLs(model: model)
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            Task.detached(priority: .utility) {
                let fm = FileManager.default
                for url in urls { try? fm.removeItem(at: url) }
                continuation.resume()
            }
        }
        state = .idle
        Self.log.info("stored model files deleted")
    }

    /// Free-space check for the download (audit F7 / §5 D-20). A volume that
    /// can't report capacity is treated as "proceed" — the OS surfaces a
    /// real failure if space actually runs out mid-write.
    nonisolated static func hasEnoughFreeSpace(for requiredBytes: Int64, at url: URL = modelsDirectory) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]),
              let available = values.volumeAvailableCapacityForImportantUsage else { return true }
        return Int64(available) >= requiredBytes
    }

    /// Checks one piece against the catalog's per-piece SHA-256 (audit F5).
    /// Pieces without a catalog hash pass through (older catalogs, test
    /// models). Hashing 1.65 GiB takes seconds — runs detached, off-main.
    private func verifyPiece(at url: URL, index: Int, of model: HostedModel) async -> Bool {
        guard index < model.partSHA256.count, !model.partSHA256[index].isEmpty else { return true }
        let expected = model.partSHA256[index].lowercased()
        let digest = await Task.detached(priority: .utility) {
            try? ModelDownloader.sha256(of: url)
        }.value
        return digest?.lowercased() == expected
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

            // Disk-space precheck (audit F7 / §5 D-20): assembly streams each
            // piece into the destination and deletes it once consumed, so the
            // working set stays near totalSize + the largest piece in flight.
            let requiredBytes = model.totalSizeBytes + (model.partSizes.max() ?? 0)
            guard Self.hasEnoughFreeSpace(for: requiredBytes) else {
                throw ModelDownloaderError.insufficientDiskSpace(requiredBytes: requiredBytes)
            }

            // Fully assembled file from a previous run: verify its hash before
            // trusting it (audit F5) — a same-size-but-corrupt assembly would
            // otherwise load and fail at inference time.
            if let size = Self.fileSize(at: destination), size == model.totalSizeBytes {
                let existingHash = await Task.detached(priority: .utility) {
                    try? ModelDownloader.sha256(of: destination)
                }.value
                if existingHash?.lowercased() == model.sha256.lowercased() {
                    state = .completed(destination)
                    return destination
                }
                Self.log.error("pre-existing assembled file failed its hash; rebuilding from pieces")
                try fm.removeItem(at: destination)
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

                // Resume: skip a piece already on disk at full size — but
                // verify its per-piece hash first (audit F5). A piece that is
                // wrong-at-full-size is corrupt; deleting it (and its stale
                // resume data) ends the infinite-retry loop.
                if let size = Self.fileSize(at: localPart), size == expectedPartSize {
                    if await verifyPiece(at: localPart, index: index, of: model) {
                        bytesDone += size
                        state = .downloading(
                            fraction: Self.fraction(bytesDone, of: model),
                            bytesDownloaded: bytesDone,
                            rateBytesPerSec: 0,
                            etaSeconds: -1
                        )
                        assembledParts.append(localPart)
                        continue
                    }
                    Self.log.error("on-disk piece \(index + 1) failed its hash; re-downloading")
                    try? fm.removeItem(at: localPart)
                    try? fm.removeItem(at: localPart.appendingPathExtension("resume"))
                }

                bytesBeforeCurrentPart = bytesDone
                rateSampleDate = nil
                rateSampleBytes = 0
                smoothedRate = 0
                var downloadedPart: URL
                do {
                    downloadedPart = try await downloadPart(partURL, to: localPart)
                } catch {
                    // A stale resume-data file can make the resumed task fail
                    // immediately; drop it and retry once from scratch unless
                    // the user cancelled.
                    if Self.isCancellation(error) { throw error }
                    Self.log.error("part \(index + 1) failed (\(error.localizedDescription, privacy: .public)); retrying without resume data")
                    try? fm.removeItem(at: localPart.appendingPathExtension("resume"))
                    downloadedPart = try await downloadPart(partURL, to: localPart)
                }
                // Per-piece integrity (audit F5): verify; on mismatch delete +
                // re-download exactly once before failing loudly.
                if !(await verifyPiece(at: downloadedPart, index: index, of: model)) {
                    Self.log.error("piece \(index + 1) failed verification; re-downloading once")
                    try? fm.removeItem(at: downloadedPart)
                    try? fm.removeItem(at: downloadedPart.appendingPathExtension("resume"))
                    downloadedPart = try await downloadPart(partURL, to: localPart)
                    guard await verifyPiece(at: downloadedPart, index: index, of: model) else {
                        throw ModelDownloaderError.pieceChecksumMismatch(piece: index + 1)
                    }
                }
                bytesDone += expectedPartSize
                state = .downloading(
                    fraction: Self.fraction(bytesDone, of: model),
                    bytesDownloaded: bytesDone,
                    rateBytesPerSec: 0,
                    etaSeconds: -1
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
                // deleteAfterCopy keeps the disk working set near the model
                // size instead of pieces+destination coexisting (audit F7:
                // the old ~6.6 GB peak). A later failure simply re-downloads
                // the consumed pieces on retry.
                try ModelDownloader.assemble(parts: parts, into: dest, expectedSize: total, deleteAfterCopy: true)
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

        let delegate = BackgroundDownloadDelegate(
            onProgress: { [weak self] written, _ in
                Task { @MainActor in self?.updatePartProgress(bytesWrittenThisPart: written) }
            },
            onPartFinished: { [weak self] taskID, partURL, error in
                Task { @MainActor in self?.handlePartFinished(taskID, partURL, error) }
            }
        )
        downloadDelegate = delegate
        let newSession = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        session = newSession

        // Background sessions with the same identifier re-attach to transfers
        // the OS kept running after the app was killed (audit F6). Handle
        // re-attached tasks *before* deciding anything is stale:
        //   1. A live task for THIS piece is adopted — the old cleanup
        //      cancelled it, discarding up to 1.65 GiB of progress (F6b).
        //   2. Live tasks for OTHER pieces of this model are left running;
        //      they complete into their final paths and the verified resume
        //      check picks them up when their turn comes.
        //   3. Only genuinely foreign tasks (different model) are cancelled.
        let stale = await withCheckedContinuation { (cont: CheckedContinuation<[URLSessionTask], Never>) in
            newSession.getAllTasks { tasks in cont.resume(returning: tasks) }
        }
        let liveTasks = stale.filter { $0.state == .running || $0.state == .suspended }
        if let adopted = liveTasks.first(where: { $0.originalRequest?.url == url }) {
            Self.log.info("adopting re-attached task \(adopted.taskIdentifier) for \(url.lastPathComponent, privacy: .public)")
            currentDownloadTask = adopted
            return try await withCheckedThrowingContinuation { continuation in
                continuations[adopted.taskIdentifier] = continuation
            }
        }
        let wantedPartURLs = Set(activeModel.partURLs)
        for task in liveTasks {
            if let taskURL = task.originalRequest?.url, wantedPartURLs.contains(taskURL) { continue }
            Self.log.info("cancelling foreign stale task \(task.taskIdentifier)")
            task.cancel()
        }

        // Intra-piece resume (audit F6c / §5 D-18): a cancelled or interrupted
        // transfer persisted its resumeData blob (the delegate writes
        // `<part>.resume`); use it when present so a 1.65 GiB piece continues
        // instead of restarting from byte 0.
        let resumeFile = url.appendingPathExtension("resume")
        let task: URLSessionDownloadTask
        if let resumeData = try? Data(contentsOf: resumeFile), !resumeData.isEmpty {
            task = newSession.downloadTask(withResumeData: resumeData)
            Self.log.info("resuming \(url.lastPathComponent, privacy: .public) from persisted resume data")
        } else {
            task = newSession.downloadTask(with: url)
        }
        currentDownloadTask = task
        Self.log.info("starting background task \(task.taskIdentifier) for \(url.lastPathComponent, privacy: .public)")
        return try await withCheckedThrowingContinuation { continuation in
            continuations[task.taskIdentifier] = continuation
            task.resume()
        }
    }

    /// Satisfies the iOS background-URLSession contract when the OS relaunches
    /// a terminated app to deliver events buffered by
    /// `backgroundSessionIdentifier` (`sessionSendsLaunchEvents = true`).
    ///
    /// Recreates a session with the same identifier so the OS redelivers the
    /// events: the delegate moves any completed part files into their final
    /// paths (the next download start verifies and skips them), and
    /// `completionHandler` is called once everything has been delivered.
    /// Without this, a relaunch-triggered completion delivers nothing and the
    /// OS may suppress future event delivery for the session — the exact
    /// "app paused mid-download, resumed after being killed" failure.
    public static func handleBackgroundSessionRelaunch(completionHandler: @escaping () -> Void) {
        drainCompletion = completionHandler
        let config = URLSessionConfiguration.background(withIdentifier: backgroundSessionIdentifier)
        let delegate = BackgroundDownloadDelegate(
            onProgress: nil,
            onPartFinished: nil,
            onEventsFinished: {
                Task { @MainActor in finishBackgroundSessionDrain() }
            }
        )
        drainSession = URLSession(configuration: config, delegate: delegate, delegateQueue: nil)
        log.info("recreated background session to drain relaunch events")
    }

    @MainActor
    private static func finishBackgroundSessionDrain() {
        let completion = drainCompletion
        drainCompletion = nil
        drainSession?.finishTasksAndInvalidate()
        drainSession = nil
        completion?()
        log.info("background session drain complete")
    }

    // MARK: - Progress / completion (driven by BackgroundDownloadDelegate)

    @MainActor private func updatePartProgress(bytesWrittenThisPart written: Int64) {
        guard case .downloading = state else { return }
        let received = bytesBeforeCurrentPart + written

        // Speed + ETA (audit §5 D-19): exponential moving average over ~2 s
        // samples so the readout doesn't jitter with each delegate callback.
        let now = Date()
        if let lastDate = rateSampleDate {
            let elapsed = now.timeIntervalSince(lastDate)
            if elapsed >= 2 {
                let instant = Double(written - rateSampleBytes) / elapsed
                smoothedRate = smoothedRate == 0 ? instant : smoothedRate * 0.6 + instant * 0.4
                rateSampleDate = now
                rateSampleBytes = written
            }
        } else {
            rateSampleDate = now
            rateSampleBytes = written
        }
        let remaining = max(0, activeModel.totalSizeBytes - received)
        let eta = smoothedRate > 1_024 ? Double(remaining) / smoothedRate : -1
        state = .downloading(
            fraction: ModelDownloader.fraction(received, of: activeModel),
            bytesDownloaded: received,
            rateBytesPerSec: smoothedRate,
            etaSeconds: eta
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
    ///
    /// - Parameter deleteAfterCopy: removes each piece right after its bytes
    ///   are consumed — keeps the disk working set near the model size instead
    ///   of pieces+destination coexisting (audit F7). Default false preserves
    ///   the old behavior for tests and other callers.
    public nonisolated static func assemble(
        parts: [URL], into destination: URL, expectedSize: Int64, deleteAfterCopy: Bool = false
    ) throws {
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
            if deleteAfterCopy {
                try? fm.removeItem(at: part)
            }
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

    // Set once at creation, never mutated afterwards — `let` keeps the
    // class free of mutable stored state for Swift 6's Sendable checking.
    private let onProgress: (@Sendable (_ bytesWrittenThisPart: Int64, _ totalExpectedThisPart: Int64) -> Void)?
    private let onPartFinished: (@Sendable (_ taskID: Int, _ partURL: URL?, _ error: (any Error & Sendable)?) -> Void)?
    /// Fired once the OS has delivered every buffered event for a
    /// cold-relaunch drain session (see `handleBackgroundSessionRelaunch`).
    private let onEventsFinished: (@Sendable () -> Void)?

    init(
        onProgress: (@Sendable (_ bytesWrittenThisPart: Int64, _ totalExpectedThisPart: Int64) -> Void)?,
        onPartFinished: (@Sendable (_ taskID: Int, _ partURL: URL?, _ error: (any Error & Sendable)?) -> Void)?,
        onEventsFinished: (@Sendable () -> Void)? = nil
    ) {
        self.onProgress = onProgress
        self.onPartFinished = onPartFinished
        self.onEventsFinished = onEventsFinished
        super.init()
    }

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
            // A completed piece makes any persisted resume data obsolete.
            try? FileManager.default.removeItem(at: destination.appendingPathExtension("resume"))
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
            // Persist intra-piece resume data (audit F6c / §5 D-18): the OS
            // hands back a `resumeData` blob on cancellation/interruption
            // that lets the next run continue this piece instead of
            // restarting a 1.65 GiB transfer from byte 0.
            if let resumeData = (error as NSError).userInfo["NSURLSessionDownloadTaskResumeData"] as? Data,
               let fileName = task.originalRequest?.url?.lastPathComponent {
                let target = ModelDownloader.modelsDirectory.appendingPathComponent(fileName + ".resume")
                do {
                    try resumeData.write(to: target)
                    Self.log.info("persisted resume data for \(fileName, privacy: .public)")
                } catch {
                    Self.log.error("resume-data persist failed: \(error.localizedDescription, privacy: .public)")
                }
            }
            Self.log.error("task \(task.taskIdentifier) completed with error: \(error.localizedDescription, privacy: .public)")
            onPartFinished?(task.taskIdentifier, nil, error as NSError)
        }
    }

    func urlSessionDidFinishEvents(forBackgroundURLSession session: URLSession) {
        Self.log.info("background session delivered all pending events")
        onEventsFinished?()
    }
}
