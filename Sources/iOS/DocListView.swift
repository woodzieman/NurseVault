import SwiftUI
import UniformTypeIdentifiers
import NurseVaultCore

/// Where `VaultListView` is looking: the whole vault, one section, or one
/// folder. The list is recursive — folders navigate one level deeper,
/// documents open their detail view.
enum VaultContainer: Hashable {
    case section(VaultSection)
    case folder(VaultFolder)
}

/// A document reference by persistent-ID URI, for value-based navigation.
/// Core Data objects can't be navigation values across a stack owned by
/// another view, so the universal-search flow pushes these instead.
struct VaultDocRef: Hashable {
    let uri: String
}

@MainActor
extension VaultContainer? {
    /// Resolves the current section from this container.
    var currentSection: VaultSection? {
        switch self {
        case nil:
            return nil
        case .section(let section):
            return section
        case .folder(let folder):
            return folder.section
        }
    }
    
    /// Resolves the current folder from this container.
    var currentFolder: VaultFolder? {
        if case .folder(let folder) = self { return folder }
        return nil
    }
    
    /// Folders directly inside this container.
    func directFolders(in library: Library) -> [VaultFolder] {
        switch self {
        case nil:
            return library.folders(in: nil)
        case .section(let section):
            return library.folders(in: section)
        case .folder(let folder):
            return library.subfolders(of: folder)
        }
    }
    
    /// Documents directly inside this container.
    func directDocs(in library: Library) -> [VaultDoc] {
        switch self {
        case nil:
            return library.docs
                .filter { $0.folder == nil }
                .sorted { ($0.title ?? "").localizedCompare($1.title ?? "") == .orderedAscending }
        case .section(let section):
            return library.docs(in: section).filter { $0.folder == nil }
        case .folder(let folder):
            return library.docs(in: folder)
        }
    }
    
    /// Every folder in this container's subtree (for search + move menus).
    func subtreeFolders(in library: Library) -> [VaultFolder] {
        switch self {
        case nil:
            return library.folders
        case .section(let section):
            return library.folders.filter { $0.section === section }
        case .folder(let folder):
            return library.subtreeFolders(of: folder)
        }
    }
    
    /// Every document in this container's subtree, regardless of nesting.
    func subtreeDocs(in library: Library) -> [VaultDoc] {
        switch self {
        case nil:
            return library.docs
        case .section(let section):
            return library.docs(in: section)
        case .folder(let folder):
            return library.allDocs(in: folder)
        }
    }
}

struct VaultListView: View {
    @Environment(Library.self) private var library
    let container: VaultContainer?

    @State private var importKind: ImportKind?
    @State private var showingNewFolder = false
    @State private var renameTarget: RenameTarget?
    @State private var deleteTarget: DeleteTarget?
    @State private var isDropTargeted = false
    @State private var showingImportAlert = false
    @State private var showingRemoveEmptyConfirmation = false
    @State private var importErrorMessage: String?
    /// Handle for the in-flight drop-import task so a new drop cancels it
    /// (audit §8.5).
    @State private var dropImportTask: Task<Void, Never>?
    /// Current sidebar/section search query; empty means "show everything".
    @State private var searchText = ""
    /// Debounced copy of `searchText` that `visibleItems` filters on.
    /// `.searchable` fires on every keystroke; without the debounce a full
    /// subtree walk + CoreData fetch + sort ran per character typed.
    @State private var debouncedSearch = ""
    /// Handle for the pending debounce so rapid edits collapse to one run.
    @State private var searchDebounceTask: Task<Void, Never>?

    enum VaultItem: Hashable {
        case doc(VaultDoc)
        case folder(VaultFolder)
    }

    struct RenameTarget: Identifiable {
        let id = UUID()
        let folder: VaultFolder
    }

    struct DeleteTarget: Identifiable {
        let id = UUID()
        let folder: VaultFolder
    }

    // MARK: - Container helpers

    private var currentSection: VaultSection? { container.currentSection }
    
    private var currentFolder: VaultFolder? { container.currentFolder }
    
    /// Folders directly inside the container.
    private var directFolders: [VaultFolder] { container.directFolders(in: library) }
    
    /// Documents directly inside the container.
    private var directDocs: [VaultDoc] { container.directDocs(in: library) }

    /// Empty untitled shells in this container, offered for one-tap bulk removal.
    private var emptyPlaceholders: [VaultDoc] { directDocs.filter(\.isEmptyPlaceholder) }
    
    /// Every folder in the container's subtree (for search + move menus).
    private var subtreeFolders: [VaultFolder] { container.subtreeFolders(in: library) }
    
    /// Every document in the container's subtree, regardless of nesting.
    private var subtreeDocs: [VaultDoc] { container.subtreeDocs(in: library) }

    private var visibleItems: [VaultItem] {
        let trimmed = debouncedSearch.trimmingCharacters(in: .whitespacesAndNewlines)

        let items: [VaultItem]
        if trimmed.isEmpty {
            items = directFolders.map { VaultItem.folder($0) }
                + directDocs.map { VaultItem.doc($0) }
        } else {
            // Searching looks through the whole subtree so documents in
            // nested folders are still findable.
            let scope = Set(subtreeDocs.map(\.objectID))
            let matchingDocs = library.docs(matching: trimmed)
                .filter { scope.contains($0.objectID) }
                .map { VaultItem.doc($0) }
            let matchingFolders = subtreeFolders
                .filter { ($0.name ?? "").localizedCaseInsensitiveContains(trimmed) }
                .map { VaultItem.folder($0) }
            items = matchingDocs + matchingFolders
        }

        return items.sorted {
            let weight1 = itemWeight($0)
            let weight2 = itemWeight($1)
            if weight1 != weight2 { return weight1 < weight2 }
            return itemName($0).localizedCompare(itemName($1)) == .orderedAscending
        }
    }

    private func itemWeight(_ item: VaultItem) -> Int {
        switch item {
        case .folder: return 0
        case .doc: return 1
        }
    }

    private func itemName(_ item: VaultItem) -> String {
        switch item {
        case .doc(let doc): return doc.displayTitle
        case .folder(let folder): return folder.name ?? VaultTitles.untitled
        }
    }

    // MARK: - Body

    var body: some View {
        // Folder document counts in one pass instead of a per-row filter+sort
        // (audit §7.5).
        let folderCounts = library.documentCountPerFolder()
        return List {
            ForEach(visibleItems, id: \.self) { item in
                switch item {
                case .folder(let folder):
                    NavigationLink {
                        VaultListView(container: .folder(folder))
                    } label: {
                        FolderRow(folder: folder, count: folderCounts[folder.objectID] ?? 0)
                    }
                    .contextMenu {
                        folderContextMenu(folder)
                    }
                case .doc(let doc):
                    let docRef = VaultDocRef(uri: doc.objectID.uriRepresentation().absoluteString)
                    NavigationLink(value: docRef) {
                        DocRow(doc: doc)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            library.deleteDocument(doc)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                    .contextMenu {
                        docContextMenu(doc)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(navigationTitle)
        .searchable(text: $searchText, prompt: Text("Search documents"))
        .onChange(of: searchText) { _, newValue in
            // 300 ms debounce: typing "aspirin" costs one subtree walk +
            // fetch + sort instead of seven.
            searchDebounceTask?.cancel()
            searchDebounceTask = Task {
                try? await Task.sleep(nanoseconds: 300_000_000)
                guard !Task.isCancelled else { return }
                debouncedSearch = newValue
            }
        }
        .overlay {
            if visibleItems.isEmpty {
                VaultListEmptyStateView(
                    searchText: searchText,
                    showingNewFolder: $showingNewFolder,
                    importKind: $importKind
                )
            }
        }
        .overlay {
            if isDropTargeted {
                VaultListDropTargetView()
            }
        }
        .toolbar {
            if !emptyPlaceholders.isEmpty {
                ToolbarItem(placement: .primaryAction) {
                    Button(role: .destructive) {
                        showingRemoveEmptyConfirmation = true
                    } label: {
                        Label("Remove Empty (\(emptyPlaceholders.count))", systemImage: "trash")
                    }
                    .accessibilityIdentifier("removeEmptyDocuments")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                VaultListToolbarView(
                    importKind: $importKind,
                    showingNewFolder: $showingNewFolder
                )
            }
        }
        .confirmationDialog(
            "Remove \(emptyPlaceholders.count) empty document\(emptyPlaceholders.count == 1 ? "" : "s")?",
            isPresented: $showingRemoveEmptyConfirmation,
            titleVisibility: .visible
        ) {
            Button("Remove Empty", role: .destructive) {
                library.deleteDocuments(emptyPlaceholders)
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("These rows have no file, photo, or text — they are empty untitled shells. Documents with any content are kept.")
        }
        .sheet(item: $importKind) { kind in
            ImportView(
                kind: kind,
                section: currentSection,
                folder: currentFolder
            )
        }
        .sheet(isPresented: $showingNewFolder) {
            NewFolderView(section: currentSection, folder: currentFolder)
        }
        .sheet(item: $renameTarget) { target in
            RenameFolderView(folder: target.folder)
        }
        .confirmationDialog(
            "Delete “\(deleteTarget?.folder.name ?? "")”?",
            isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("Delete Folder and Contents", role: .destructive) {
                if let target = deleteTarget {
                    library.deleteFolder(target.folder)
                }
                deleteTarget = nil
            }
            Button("Cancel", role: .cancel) {
                deleteTarget = nil
            }
        } message: {
            if let target = deleteTarget {
                let docCount = library.allDocs(in: target.folder).count
                let subfolderCount = library.subtreeFolders(of: target.folder).count - 1
                Text(
                    "This deletes the folder, \(subfolderCount) subfolder\(subfolderCount == 1 ? "" : "s"), "
                    + "and \(docCount) document\(docCount == 1 ? "" : "s")."
                )
            }
        }
        .alert("Import", isPresented: $showingImportAlert) {
            Button("OK") { }
        } message: {
            Text(importErrorMessage ?? "")
        }
        .onDrop(of: [UTType.fileURL, UTType.folder, UTType.directory], isTargeted: $isDropTargeted) { providers in
            // `collectDroppedURLs` is now async; bridge it so the drop handler can
            // await without blocking the main thread (see §3.1). The task handle
            // is retained so a new drop cancels an in-flight import instead of
            // racing it, and state writes bail on cancellation (audit §8.5).
            dropImportTask?.cancel()
            dropImportTask = Task { @MainActor in
                let urls = await collectDroppedURLs(from: providers)
                guard !urls.isEmpty else { return }
                await importMultiple(urls)
            }
            return true
        }
    }

    private var navigationTitle: String {
        switch container {
        case nil:
            return "All Documents"
        case .section(let section):
            return section.name ?? "Documents"
        case .folder(let folder):
            return folder.name ?? "Folder"
        }
    }

    // MARK: - Menus and actions

    @ViewBuilder
    private func folderContextMenu(_ folder: VaultFolder) -> some View {
        Button {
            renameTarget = RenameTarget(folder: folder)
        } label: {
            Label("Rename…", systemImage: "pencil")
        }

        Menu {
            Button {
                library.moveFolder(folder, to: nil)
            } label: {
                Label("Move to Top Level", systemImage: "arrow.up.to.line")
            }
            let candidates = moveCandidates(for: folder)
            if candidates.isEmpty {
                Text("No Other Folders")
            } else {
                ForEach(candidates, id: \.self) { candidate in
                    Button {
                        library.moveFolder(folder, to: candidate)
                    } label: {
                        Label("Move to \(candidate.name ?? "Folder")", systemImage: "folder")
                    }
                }
            }
        } label: {
            Label("Move To…", systemImage: "folder")
        }

        Divider()
        Button(role: .destructive) {
            deleteTarget = DeleteTarget(folder: folder)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    /// Valid move targets: folders in the same section, excluding the
    /// folder itself and its descendants (moving into a descendant would
    /// create a cycle).
    private func moveCandidates(for folder: VaultFolder) -> [VaultFolder] {
        subtreeFolders.filter { candidate in
            !folder.isAncestor(of: candidate)
        }
        .sorted { $0.pathLabel.localizedCompare($1.pathLabel) == .orderedAscending }
    }

    @ViewBuilder
    private func docContextMenu(_ doc: VaultDoc) -> some View {
        ShareLink(
            item: doc.fileData ?? Data(),
            preview: SharePreview(doc.title ?? "Document")
        ) {
            Label("Share File", systemImage: "square.and.arrow.up")
        }
        .disabled(doc.fileData == nil)
        Button(role: .destructive) {
            library.deleteDocument(doc)
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    /// Extracts file URLs from drop providers. On macOS, Finder drops may
    /// use different type identifiers, so we try multiple.
    private func collectDroppedURLs(from providers: [NSItemProvider]) async -> [URL] {
        var urls: [URL] = []
        for provider in providers {
            if let url = await loadURL(from: provider) {
                urls.append(url)
            }
        }
        return urls
    }

    /// Extracts a dropped item's URL without blocking the main thread.
    ///
    /// `NSItemProvider.loadItem` is completion-based; we bridge it to async with
    /// `withCheckedContinuation`. A timeout of `AppLimits.providerTimeout` (enforced by a background
    /// `Task`, which is `Sendable`) preserves the safety margin the old
    /// `DispatchSemaphore` gave, so a provider that never callbacks can neither
    /// hang the drop nor freeze the UI. The `ResumeGate` guarantees the
    /// continuation resumes exactly once even if both the timeout and the
    /// callback fire.
    private func loadURL(from provider: NSItemProvider) async -> URL? {
        // Try fileURL first (most common on macOS), then public.url for some Finder drops.
        let typeIDs = [UTType.fileURL.identifier, UTType.url.identifier]
        for typeID in typeIDs where provider.hasItemConformingToTypeIdentifier(typeID) {
            guard let url = await loadItemURL(from: provider, typeID: typeID) else { continue }
            return url
        }
        return nil
    }

    private func loadItemURL(from provider: NSItemProvider, typeID: String) async -> URL? {
        let gate = ResumeGate()
        return await withCheckedContinuation { continuation in
            gate.start(continuation)
            let timeout = Task {
                try? await Task.sleep(for: .seconds(AppLimits.providerTimeout))
                gate.resume(with: nil)
            }
            provider.loadItem(forTypeIdentifier: typeID, options: nil) { item, _ in
                timeout.cancel()
                gate.resume(with: item as? URL)
            }
        }
    }

    /// Ensures a `CheckedContinuation` resumes at most once, even when both a
    /// timeout task and the real completion handler try to fire. Thread-safe so
    /// they can race without double-resuming (which would be a runtime error).
    private final class ResumeGate: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<URL?, Never>?
        private var resumed = false

        func start(_ continuation: CheckedContinuation<URL?, Never>) {
            lock.lock()
            self.continuation = continuation
            lock.unlock()
        }

        func resume(with value: URL?) {
            lock.lock()
            guard !resumed, let continuation else {
                lock.unlock()
                return
            }
            resumed = true
            lock.unlock()
            continuation.resume(returning: value)
        }
    }

    /// Imports multiple dropped items and shows a single aggregated alert.
    /// File reads and the folder walk run off the main actor; this only
    /// applies results and shows the summary.
    private func importMultiple(_ urls: [URL]) async {
        var messages: [String] = []
        for url in urls {
            // A newer drop (or view teardown) cancels this task; stop importing
            // rather than mutating state after the screen moved on.
            if Task.isCancelled { return }
            if FileSupport.isDirectory(at: url) {
                let result = await library.importFolder(at: url, to: currentSection, in: currentFolder)
                messages.append(result.summary)
            } else {
                do {
                    let imported = try await FileSupport.importFileAsync(at: url)
                    library.addDocument(
                        imported: imported,
                        to: currentSection,
                        in: currentFolder
                    )
                } catch {
                    messages.append("Failed to import \(url.lastPathComponent): \(error.localizedDescription)")
                }
            }
        }
        if !messages.isEmpty {
            importErrorMessage = messages.joined(separator: "\n\n")
            showingImportAlert = true
        }
    }
}

// MARK: - Rows

struct FolderRow: View {
    let folder: VaultFolder
    /// Precomputed by the parent list (one pass over all docs) — see audit §7.5.
    let count: Int

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "folder")
            .accessibilityHidden(true)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(folder.name ?? VaultTitles.untitled)
                    .lineLimit(2)
                if count > 0 {
                    Text("\(count) document\(count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct DocRow: View {
    let doc: VaultDoc

    private var kind: DocKind {
        DocKind.kind(mimeType: doc.mimeType, fileName: doc.fileName, hasFile: doc.fileData != nil)
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: kind.systemImage)
            .accessibilityHidden(true)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(doc.displayTitle)
                    .lineLimit(2)
                if let fileName = doc.fileName, !fileName.isEmpty {
                    Text("\(fileName) · \(Self.dateString(for: doc))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else if doc.addedDate != nil {
                    Text(Self.dateString(for: doc))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .accessibilityElement(children: .combine)
    }

    static func dateString(for doc: VaultDoc) -> String {
        guard let added = doc.addedDate else { return "" }
        return added.formatted(date: .abbreviated, time: .omitted)
    }
}

// MARK: - Folder management sheets

// MARK: - Folder Sheet Helpers

/// Shared validation logic for folder name input sheets.
extension String {
    /// Returns the trimmed string if it's valid (non-empty after trimming), nil otherwise.
    var trimmedFolderName: String? {
        let trimmed = self.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? nil : trimmed
    }
}

struct NewFolderView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    let section: VaultSection?
    let folder: VaultFolder?

    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Folder name", text: $name)
            }
            .navigationTitle("New Folder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        if let trimmed = name.trimmedFolderName {
                            library.addFolder(name: trimmed, in: section, parent: folder)
                            dismiss()
                        }
                    }
                    .disabled(name.trimmedFolderName == nil)
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(width: 380, height: 180)
            #endif
        }
    }
}

struct RenameFolderView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    let folder: VaultFolder
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Folder name", text: $name)
            }
            .navigationTitle("Rename Folder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if let trimmed = name.trimmedFolderName {
                            library.renameFolder(folder, to: trimmed)
                            dismiss()
                        }
                    }
                    .disabled(name.trimmedFolderName == nil)
                }
            }
            .onAppear {
                name = folder.name ?? ""
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(width: 380, height: 180)
            #endif
        }
    }
}

// MARK: - Sync status badge

struct SyncBadge: View {
    @Environment(Library.self) private var library

    var body: some View {
        Group {
            switch library.syncState {
            case .synced:
                Label("Synced", systemImage: "icloud.fill")
                    .foregroundStyle(.secondary)
            case .syncing:
                Label("Syncing…", systemImage: "icloud")
                    .foregroundStyle(.secondary)
            case .offline:
                Label("Offline", systemImage: "icloud.slash")
                    .foregroundStyle(.orange)
            case .notSignedIn:
                Label("iCloud Sign-In Needed", systemImage: "person.crop.circle.badge.exclamationmark")
                    .foregroundStyle(.red)
            }
        }
        .font(.caption)
        .help(
            "Synced: connected to iCloud. Offline: changes are saved on this device and sync later. "
            + "Sign in to iCloud in Settings to sync across devices."
        )
    }
}

// MARK: - Extracted Subcomponents for DocListView

/// Empty state view shown when no items exist or search has no results.
struct VaultListEmptyStateView: View {
    let searchText: String
    @Binding var showingNewFolder: Bool
    @Binding var importKind: ImportKind?
    
    var body: some View {
        VStack(spacing: 12) {
            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                Image(systemName: "tray")
                .accessibilityHidden(true)
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("Nothing here yet")
                HStack(spacing: 12) {
                    Button("New Folder") {
                        showingNewFolder = true
                    }
                    .accessibilityLabel("Create a new folder to organize documents")
                    Button("Add Documents") {
                        importKind = .files
                    }
                    .accessibilityLabel("Import files from your device or cloud storage")
                }
            } else {
                Image(systemName: "magnifyingglass")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text("No matches for \"\(searchText.trimmingCharacters(in: .whitespaces))\"")
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
    }
}

/// Drop target overlay shown when files are being dragged over the list.
struct VaultListDropTargetView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 3, dash: [8]))
            .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
            .overlay {
                Label("Drop to import", systemImage: "square.and.arrow.down")
                    .font(.title3.weight(.semibold))
            }
            .padding(12)
    }
}

/// Toolbar items for the vault list view.
struct VaultListToolbarView: View {
    @Binding var importKind: ImportKind?
    @Binding var showingNewFolder: Bool
    
    var body: some View {
        HStack {
            Menu {
                Button { importKind = .files } label: {
                    Label("Import Files…", systemImage: "folder")
                }
                Button { importKind = .photos } label: {
                    Label("Import Photos…", systemImage: "photo")
                }
                Button { importKind = .note } label: {
                    Label("New Note", systemImage: "note.text")
                }
                #if canImport(UIKit)
                if CameraSupport.isAvailable {
                    Button { importKind = .camera } label: {
                        Label("Take Photo", systemImage: "camera")
                    }
                    Button { importKind = .ocr } label: {
                        Label("Scan & OCR", systemImage: "text.viewfinder")
                    }
                }
                #endif
                Divider()
                Button { showingNewFolder = true } label: {
                    Label("New Folder…", systemImage: "folder.badge.plus")
                }
            } label: {
                Label("Add", systemImage: "plus")
            }
            .accessibilityIdentifier("addMenu")
            SyncBadge()
        }
    }
}

/// Shared display fallbacks. Kept in one place so every row/view degrades
/// identically when a Core Data attribute is nil (audit polish).
enum VaultTitles {
    static let untitled = "Untitled"
    static let untitledNote = "Untitled Note"
}
