import Foundation
import UniformTypeIdentifiers

public enum VaultImportError: LocalizedError {
    case fileTooLarge(maxMB: Int)
    case unreadable(String)

    public var errorDescription: String? {
        switch self {
        case .fileTooLarge(let maxMB):
            return "That file is too large. The maximum size is \(maxMB) MB."
        case .unreadable(let name):
            return "Couldn’t read “\(name)”. Make sure it isn’t locked or corrupted."
        }
    }
}

/// The result of reading a file from disk / the Photos library.
public struct ImportedFile: Sendable {
    public var data: Data
    public var fileName: String
    public var title: String
    public var mimeType: String?
    
    /// Creates an `ImportedFile` from a URL.
    public init(data: Data?, fileName: String, title: String, mimeType: String?) {
        self.data = data ?? Data()
        self.fileName = fileName
        self.title = title
        self.mimeType = mimeType
    }
}

/// Helpers for turning picked files and photos into library documents.
public enum FileSupport {

    /// CloudKit comfortably handles up to 50 MB per record; we leave headroom.
    public static let maxFileBytes: Int = AppLimits.maxFileSize

    public static func importFile(at url: URL) throws -> ImportedFile {
        // File-picked URLs are security-scoped on iOS. Without starting the
        // scope, `resourceValues` and `Data(contentsOf:)` both fail, which
        // makes every file look unreadable (and large ones never get caught
        // by the size check, wasting time reading them only to fail).
        let neededScope = url.startAccessingSecurityScopedResource()
        defer {
            if neededScope {
                url.stopAccessingSecurityScopedResource()
            }
        }
        do {
            // Check the size before reading so oversized files (common in
            // folder imports) are rejected without a full file read.
            let size: Int64? = {
                if let s = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                    return Int64(s)
                }
                if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
                   let s = attrs[.size] as? NSNumber {
                    return s.int64Value
                }
                return nil
            }()
            if let size, size > Int64(maxFileBytes) {
                throw VaultImportError.fileTooLarge(maxMB: maxFileBytes / (1024 * 1024))
            }
            // When the source can't report a size (some providers/pipes), read
            // in capped chunks instead of slurping an arbitrarily large file
            // fully into RAM before the post-hoc check could reject it
            // (audit §5.4).
            let data = try Self.readCapped(at: url, limit: maxFileBytes)
            guard data.count <= maxFileBytes else {
                throw VaultImportError.fileTooLarge(maxMB: maxFileBytes / (1024 * 1024))
            }
            let name = url.lastPathComponent
            let title = Self.title(forFileName: name)
            let mimeType = UTType(filenameExtension: url.pathExtension)?.preferredMIMEType
            return ImportedFile(data: data, fileName: name, title: title, mimeType: mimeType)
        } catch let error as VaultImportError {
            // Size/limit errors are deliberate outcomes with accurate
            // user-facing text — don't rewrap them as generic "unreadable"
            // (audit §5.4).
            throw error
        } catch {
            throw VaultImportError.unreadable(url.lastPathComponent)
        }
    }

    /// Reads a file in chunks, throwing `fileTooLarge` as soon as the limit is
    /// exceeded — so oversized sources never fully enter memory.
    private static func readCapped(at url: URL, limit: Int) throws -> Data {
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        var data = Data()
        data.reserveCapacity(min(limit, 4 * 1024 * 1024))
        let chunkSize = 1024 * 1024
        while true {
            guard let chunk = try handle.read(upToCount: chunkSize), !chunk.isEmpty else { break }
            data.append(chunk)
            if data.count > limit {
                throw VaultImportError.fileTooLarge(maxMB: limit / (1024 * 1024))
            }
        }
        return data
    }

    /// Async wrapper around `importFile(at:)` so the blocking file read runs
    /// off the caller's actor (typically the main actor).
    nonisolated public static func importFileAsync(at url: URL) async throws -> ImportedFile {
        return try importFile(at: url)
    }

    /// Imports raw data (e.g. from the Photos picker) where no file URL exists.
    public static func importFile(
        data: Data,
        suggestedName: String? = nil,
        suggestedMIMEType: String? = nil
    ) throws -> ImportedFile {
        guard data.count <= maxFileBytes else {
            throw VaultImportError.fileTooLarge(maxMB: maxFileBytes / (1024 * 1024))
        }

        let name = suggestedName ?? "document"
        let mimeType = suggestedMIMEType
        let title = Self.title(forFileName: name)

        return ImportedFile(data: data, fileName: name, title: title, mimeType: mimeType)
    }

    /// A display title for an imported file, derived from its filename.
    ///
    /// Never empty: a bare extension (`.pdf`), a dot-only name, or a
    /// whitespace-only stem used to produce an empty title, which Core
    /// Data then filled with the "Untitled Document" default — the source
    /// of the run of identical "Untitled" rows in All Documents. Falls
    /// back to the full filename, then to a timestamped name.
    nonisolated public static func title(forFileName fileName: String) -> String {
        let stem = URL(fileURLWithPath: fileName).deletingPathExtension().lastPathComponent
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !stem.isEmpty { return stem }
        let name = fileName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { return name }
        return "Document \(Int(Date().timeIntervalSince1970))"
    }

    /// Whether a URL points at a directory that should be imported as a
    /// folder rather than read as a file.
    ///
    /// File-picked URLs are security-scoped on iOS: until the scope is
    /// started, `resourceValues` throws and `fileExists` reports false, so a
    /// picked folder would look like a missing file. Start the scope for the
    /// duration of the check (a no-op for non-scoped URLs, e.g. Mac drops).
    public static func isDirectory(at url: URL) -> Bool {
        let neededScope = url.startAccessingSecurityScopedResource()
        defer {
            if neededScope {
                url.stopAccessingSecurityScopedResource()
            }
        }
        let values = try? url.resourceValues(forKeys: [.isDirectoryKey])
        if let isDirectory = values?.isDirectory {
            return isDirectory
        }
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// The entries of a directory (subdirectories first, both name-sorted),
    /// excluding hidden items. Returns an empty array when the directory
    /// can't be read.
    public static func directoryEntries(at url: URL) -> [URL] {
        // Same scoping rule as `isDirectory`: `contentsOfDirectory` on an
        // unscoped, security-scoped URL (as file-picked on iOS) throws and
        // would silently import the folder as empty.
        let neededScope = url.startAccessingSecurityScopedResource()
        defer {
            if neededScope {
                url.stopAccessingSecurityScopedResource()
            }
        }
        guard let entries = try? FileManager.default.contentsOfDirectory(
            at: url,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: []
        ) else { return [] }
        var result: [URL] = []
        for entry in entries where !entry.lastPathComponent.hasPrefix(".") {
            result.append(entry)
        }
        let directories = result.filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory == true }
            .sorted { $0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending }
        let files = result.filter { ((try? $0.resourceValues(forKeys: [.isDirectoryKey]))?.isDirectory) != true }
            .sorted { $0.lastPathComponent.localizedCompare($1.lastPathComponent) == .orderedAscending }
        return directories + files
    }

    /// Best-effort UTF-8/latin1 decoding for text documents.
    public static func text(from data: Data?) -> String? {
        guard let data, !data.isEmpty else { return nil }
        if let string = String(data: data, encoding: .utf8) {
            return string
        }
        return String(data: data, encoding: .isoLatin1)
    }
}

/// What a document contains, used to pick icons and preview renderers.
public enum DocKind: Sendable {
    case pdf
    case image
    case text
    case other
    case note

    public static func kind(mimeType: String?, fileName: String?, hasFile: Bool) -> DocKind {
        if !hasFile {
            return .note
        }
        let mime = (mimeType ?? "").lowercased()
        let name = (fileName ?? "").lowercased()
        if mime == "application/pdf" || name.hasSuffix(".pdf") {
            return .pdf
        }
        if mime.hasPrefix("image/") ||
            [".png", ".jpg", ".jpeg", ".heic", ".heif", ".gif", ".webp", ".svg", ".bmp"].contains(name) {
            return .image
        }
        if mime.hasPrefix("text/") || [".txt", ".md", ".csv"].contains(name) {
            return .text
        }
        return .other
    }

    public var systemImage: String {
        switch self {
        case .pdf: "doc.richtext"
        case .image: "photo"
        case .text: "note.text"
        case .other: "doc"
        case .note: "text.quote"
        }
    }
}
