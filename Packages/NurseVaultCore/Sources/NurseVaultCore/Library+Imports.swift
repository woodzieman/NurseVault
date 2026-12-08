import Foundation
import CoreData

extension Library {

    // MARK: - Documents

    @discardableResult
    public func addDocument(
        imported: ImportedFile,
        noteText: String? = nil,
        extractedText: String? = nil,
        to section: VaultSection? = nil,
        in folder: VaultFolder? = nil
    ) -> VaultDoc {
        let doc = VaultDoc(context: context)
        doc.title = imported.title
        doc.noteText = noteText
        doc.extractedText = extractedText
        doc.fileName = imported.fileName
        doc.mimeType = imported.mimeType
        doc.fileData = imported.data
        doc.addedDate = Date()
        doc.section = folder?.section ?? section
        doc.folder = folder
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return doc
    }

    // MARK: - Folder import

    /// The outcome of a folder import, for the UI to summarize.
    public struct FolderImportResult: Sendable {
        public var folderName: String
        public var importedCount: Int
        public var skippedNames: [String]
        public var skippedByTotalLimit: Int
        /// Whether the final Core Data save succeeded. A failed save means the
        /// documents exist only in memory until a later save lands — the user
        /// must be told instead of receiving "Imported N documents" (audit §5.2).
        public var savedSuccessfully: Bool = true
        /// Set when the import was refused outright (e.g. another import is
        /// already running); replaces `summary`.
        public var refusalMessage: String? = nil

        public var summary: String {
            if let refusalMessage { return refusalMessage }
            let skippedDetails = skippedDetails
            let text: String
            if importedCount > 0 {
                let imported = importedCount == 1 ? "1 document" : "\(importedCount) documents"
                var base = "Imported \(imported) into “\(folderName)”."
                if !skippedNames.isEmpty { base += "\n" + skippedDetails }
                if skippedByTotalLimit > 0 {
                    base += " (folder total limit reached; \(skippedByTotalLimit) additional file\(skippedByTotalLimit == 1 ? " was" : "s were") skipped due to total import limit)"
                }
                text = base
            } else {
                text = skippedNames.isEmpty
                    ? "“\(folderName)” didn’t contain any importable files."
                    : "Nothing could be imported from “\(folderName)”.\n\(skippedDetails)"
            }
            guard !savedSuccessfully else { return text }
            return text + "\nWarning: these changes could not be saved to disk permanently (the device may be full). Free up space, then make any change again to retry."
        }

        private var skippedDetails: String {
            let count = skippedNames.count
            let verb = count == 1 ? "1 file was" : "\(count) files were"
            let names = skippedNames.prefix(5).joined(separator: ", ")
            let extra = count > 5 ? ", and \(count - 5) more" : ""
            var text = "\(verb) skipped (too large or unreadable): \(names)\(extra)"
            if skippedByTotalLimit > 0 {
                text += "; \(skippedByTotalLimit) additional file\(skippedByTotalLimit == 1 ? " was" : "s were") skipped (total import limit reached)"
            }
            return text
        }
    }

    /// The maximum total data size for a single folder import. Files beyond
    /// this limit are skipped (even if they are under 48 MB individually).
    nonisolated private static let maxImportBytes = 1 * 1024 * 1024 * 1024  // 1 GB

    /// A name that doesn’t collide with the given sibling names
    /// (case-insensitive); appends “ (2)”, “ (3)”, and so on.
    /// The chosen name is recorded in `names` so later calls in the same
    /// run can’t reuse it.
    nonisolated private static func uniqueName(_ base: String, among names: inout Set<String>) -> String {
        var candidate = base
        var index = 2
        var attempts = 0
        let maxAttempts = 1_000
        while names.contains(candidate.lowercased()) {
            attempts += 1
            if attempts > maxAttempts {
                // Prevent pathological infinite loops; return a timestamped name.
                candidate = "\(base) (\(Int(Date().timeIntervalSince1970)))"
                break
            }
            candidate = "\(base) (\(index))"
            index += 1
        }
        names.insert(candidate.lowercased())
        return candidate
    }

    /// The plain, `Sendable` result of reading an imported directory tree
    /// off the main actor. Carries created-folder names and read files so
    /// the main actor can apply them to the model in a single pass.
    struct ImportedDirectory: Sendable {
        var name: String
        var entries: [Entry] = []
        var importedCount: Int = 0
        var skippedNames: [String] = []
        var skippedByLimit: Int = 0
        var bytesUsed: Int64 = 0

        enum Entry: Sendable {
            case file(ImportedFile)
            case directory(ImportedDirectory)
        }

        init(name: String) {
            self.name = name
        }
    }

    /// Reads the directory tree for a folder import off the caller's actor.
    ///
    /// Nonisolated async: when `await`ed from the main actor it runs on the
    /// cooperative pool, so directory enumeration and per-file `Data` reads
    /// (up to the 1 GB folder limit, 48 MB per file) never block the main
    /// thread. Folder naming is de-duplicated per level, mirroring the
    /// original recursive `importDirectory` exactly. The caller keeps the
    /// security scope on the root URL open for the whole operation.
    nonisolated static func collectImportDirectory(
        at url: URL,
        name: String,
        siblingNames: Set<String>
    ) async -> ImportedDirectory {
        var directory = ImportedDirectory(name: name)
        var names = siblingNames
        for entry in FileSupport.directoryEntries(at: url) {
            if FileSupport.isDirectory(at: entry) {
                let unique = uniqueName(entry.lastPathComponent, among: &names)
                let sub = await collectImportDirectory(at: entry, name: unique, siblingNames: [])
                directory.entries.append(.directory(sub))
            } else if directory.bytesUsed < maxImportBytes {
                if let file = try? await FileSupport.importFileAsync(at: entry) {
                    directory.entries.append(.file(file))
                    directory.importedCount += 1
                    directory.bytesUsed += Int64(file.data.count)
                } else {
                    directory.skippedNames.append(entry.lastPathComponent)
                }
            } else {
                directory.skippedByLimit += 1
                directory.skippedNames.append(entry.lastPathComponent)
            }
        }
        return directory
    }

    /// Imports a directory as a new folder, mirroring its subdirectories as
    /// nested vault folders. Files that are unreadable or over the size
    /// limit are skipped and reported, never fatal.
    ///
    /// The directory walk and file reads run off the main actor
    /// (`collectImportDirectory`); the main actor only applies the collected
    /// tree to the model and saves once. The security scope brackets the
    /// whole operation, including the background read.
    public func importFolder(
        at url: URL,
        to section: VaultSection? = nil,
        in folder: VaultFolder? = nil
    ) async -> FolderImportResult {
        // Serialize folder imports: a second overlapping import would snapshot
        // the same sibling-folder names before the first one has created its
        // root, and both would claim it (audit §5.7).
        guard !isFolderImportInFlight else {
            return FolderImportResult(
                folderName: url.lastPathComponent,
                importedCount: 0,
                skippedNames: [],
                skippedByTotalLimit: 0,
                refusalMessage: "Another folder import is already in progress. Wait for it to finish, then try again."
            )
        }
        isFolderImportInFlight = true
        defer { isFolderImportInFlight = false }

        let neededScope = url.startAccessingSecurityScopedResource()
        defer {
            if neededScope {
                url.stopAccessingSecurityScopedResource()
            }
        }

        // Sibling folders of the destination, for collision-free naming.
        var destinationNames = Set(
            folders
                .filter {
                    if let folder {
                        return $0.parent === folder
                    }
                    return $0.parent == nil && (section == nil || $0.section === section)
                }
                .compactMap { $0.name?.lowercased() }
        )

        let rootName = Self.uniqueName(url.lastPathComponent, among: &destinationNames)
        var tree = await Self.collectImportDirectory(at: url, name: rootName, siblingNames: destinationNames)

        let root = VaultFolder(context: context)
        root.name = tree.name
        root.section = folder?.section ?? section
        root.parent = folder

        // Apply in batches with periodic saves, and release each file's bytes
        // as soon as they're assigned to its managed object. One giant pending
        // change set saved a single time stalls the main actor for the whole
        // import; batching bounds both the stall granularity and the retained
        // buffer (audit §7.2 — full streaming collect remains a follow-up).
        let batchSize = 25
        var documentsSinceSave = 0
        func apply(_ directory: inout ImportedDirectory, to vaultFolder: VaultFolder, section: VaultSection?) {
            for index in directory.entries.indices {
                switch directory.entries[index] {
                case .file(var file):
                    let doc = VaultDoc(context: context)
                    doc.title = file.title
                    doc.fileName = file.fileName
                    doc.mimeType = file.mimeType
                    doc.fileData = file.data
                    // Core Data now owns the bytes; drop this buffer's copy.
                    file.data = Data()
                    directory.entries[index] = .file(file)
                    documentsSinceSave += 1
                    if documentsSinceSave >= batchSize {
                        _ = save()
                        documentsSinceSave = 0
                    }
                case .directory(var sub):
                    let subfolder = VaultFolder(context: context)
                    subfolder.name = sub.name
                    subfolder.section = vaultFolder.section ?? section
                    subfolder.parent = vaultFolder
                    apply(&sub, to: subfolder, section: section)
                }
            }
        }
        apply(&tree, to: root, section: section)

        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return .init(
            folderName: rootName,
            importedCount: tree.importedCount,
            skippedNames: tree.skippedNames,
            skippedByTotalLimit: tree.skippedByLimit,
            savedSuccessfully: saved
        )
    }
}
