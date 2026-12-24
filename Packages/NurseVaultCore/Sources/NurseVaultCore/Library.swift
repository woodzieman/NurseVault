import Foundation
import CoreData
import CloudKit
import Network
import Observation
import OSLog
#if canImport(PDFKit)
import PDFKit
#endif
#if os(watchOS)
import WidgetKit
#endif

/// The shared library of sections and documents.
///
/// Data is stored locally (Core Data) and automatically synced to the user's
/// **private** CloudKit database, so it travels over the internet between the
/// user's devices and is never visible to anyone else. Everything remains
/// usable offline; pending changes sync when a connection is available.
@MainActor
@Observable
public final class Library {

    public enum SyncState: Equatable, Sendable {
        case notSignedIn
        case offline
        case syncing
        case synced
    }

    public private(set) var sections: [VaultSection] = []
    public private(set) var folders: [VaultFolder] = []
    /// In-memory document snapshot, kept in sync with the store by the
    /// mutation helpers (see `addNote` / `deleteDocument`).
    public private(set) var docs: [VaultDoc] = []
    /// The reload still in flight, if any; superseded by the next mutation.
    @ObservationIgnored private var reloadTask: Task<Void, Never>?
    /// Set when a mutation arrived before the store finished loading; flushed
    /// by `markStoreLoaded` so early notes are not dropped on the floor.
    @ObservationIgnored private var pendingSaveAfterLoad = false
    public private(set) var syncState: SyncState = .syncing

    /// Set when an existing on-disk store was written with an older model
    /// (before folders existed) and had to be reset so the app can start.
    public private(set) var storeWasReset = false
    /// True once the Core Data store has finished loading and initial data is available.
    public private(set) var isReady = false
    /// Last error encountered when saving Core Data changes. Nil if the last save succeeded.
    public private(set) var lastSaveError: Error? = nil
    /// Increments on every failed save so UI can alert once per failure even
    /// when consecutive saves fail (an `Optional<Error>` identity check would
    /// only fire on the first transition; audit §5.2).
    public private(set) var saveFailureCount = 0
    /// Set when the persistent store could not be loaded at all (even after
    /// the reset-and-retry fallback). The vault then stays `isReady == false`
    /// and the UI shows a recoverable error instead of pretending to be an
    /// empty vault (audit §5.1).
    public private(set) var storeLoadFailure: Error? = nil

    @ObservationIgnored private let container: NSPersistentCloudKitContainer
    @ObservationIgnored let context: NSManagedObjectContext
    @ObservationIgnored private var pathMonitor: NWPathMonitor?
    @ObservationIgnored private var syncObserver: NSObjectProtocol?
    @ObservationIgnored private var cloudAvailable = false
    @ObservationIgnored private var isOnline = false
    /// Serializes folder imports so two overlapping drops can't both snapshot
    /// the same sibling-folder names before either creates its root (audit §5.7).
    @ObservationIgnored var isFolderImportInFlight = false
    @ObservationIgnored var isStoreLoaded = false
    @ObservationIgnored var searchCache: [URL: SearchEntry] = [:]
    /// Tracks cache entry insertion order so `evictOldestSearchEntries`
    /// removes the *earliest inserted* entries (not arbitrary dictionary
    /// iteration order, which is undefined in Swift).
    @ObservationIgnored var searchCacheKeysOrder: [URL] = []
    @ObservationIgnored var searchInflight = Set<URL>()
    /// Timestamp of the last full index pass; skips redundant full passes
    /// within 3 seconds (rapid saves, imports, moves coalesce).
    @ObservationIgnored var lastIndexTimestamp: Date? = nil
    /// Completion time of the last full `reload()`; lets lifecycle-driven
    /// refreshes coalesce (see `reloadIfStale`).
    @ObservationIgnored var lastFullReloadDate: Date? = nil

    /// In-flight PDF-extraction tasks keyed by document cache ID, so a task can
    /// be cancelled if its document is removed before extraction finishes.
    @ObservationIgnored var inFlightExtractions: [URL: Task<Void, Never>] = [:]
    var iso8601Formatter: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); return f }()

    /// Watch-friendly summary data, loaded from the App Group file.
    /// Used on watchOS when the Core Data store is empty.
    public var watchSummary: WatchVaultSummary.Snapshot? = nil

    public init() {
        let model = VaultModel.makeModel()
        let container = NSPersistentCloudKitContainer(name: "NurseVault", managedObjectModel: model)
        let description = container.persistentStoreDescriptions.first
        description?.url = Self.storeURL()

        self.container = container
        self.context = container.viewContext
        self.context.name = "NurseVault.main"

        loadStore(container: container, attempt: 0)
    }

    /// Loads the persistent store, with a one-time reset fallback.
    ///
    /// The 2.0 model added the Folder entity and new relationships. A store
    /// written by the v0.1 model cannot be opened, so instead of failing
    /// forever (empty app, silent data loss) the store file is deleted once
    /// and loading retried. This app is a private vault with no public
    /// builds, so a one-time re-creation is the least-bad option; the flag
    /// surfaces in the UI so the user knows their old content did not carry
    /// over.
    private func loadStore(container: NSPersistentCloudKitContainer, attempt: Int) {
        container.loadPersistentStores { [weak self] _, error in
            if let error, attempt == 0, Self.deleteStoreFileIfNeeded(container) {
                #if DEBUG
                NSLog("NurseVault: old store is incompatible with the current model; resetting (\(error.localizedDescription))")
                #endif
                Task { @MainActor in
                    self?.storeWasReset = true
                    self?.loadStore(container: container, attempt: 1)
                }
                return
            }
            if let error {
                // Terminal failure (the reset-and-retry above already ran once).
                // Do NOT mark the store loaded: an empty vault that claims to be
                // ready hides data loss and invites writes into a broken context.
                // The UI surfaces `storeLoadFailure` with a retry path instead.
                #if DEBUG
                NSLog("NurseVault: could not load the local store: \(error.localizedDescription)")
                #endif
                Task { @MainActor in
                    self?.storeLoadFailure = error
                }
                return
            }
            Self.applyDataProtection(to: container.persistentStoreDescriptions.first?.url)
            Task { @MainActor in
                await self?.markStoreLoaded()
            }
        }
    }

    /// Retries opening the persistent store after `storeLoadFailure` —
    /// the user-facing "Try Again" path. Deliberately does **not** re-run the
    /// destructive delete-and-reset fallback (that already ran once at launch);
    /// a manual retry only attempts to open the existing store again.
    public func retryStoreLoad() {
        guard storeLoadFailure != nil else { return }
        storeLoadFailure = nil
        loadStore(container: container, attempt: 1)
    }

    /// Removes the on-disk store (and its SQLite sidecars and external blob
    /// file) if present.
    nonisolated private static func deleteStoreFileIfNeeded(_ container: NSPersistentCloudKitContainer) -> Bool {
        guard let url = container.persistentStoreDescriptions.first?.url,
              FileManager.default.fileExists(atPath: url.path) else { return false }
        var removed = false
        if (try? FileManager.default.removeItem(at: url)) != nil {
            removed = true
        }
        // The WAL/SHM sidecars and the external blob file (`<store>-tmp`,
        // where document files live) must go too, or a half-deleted store can
        // still fail to open on retry.
        for suffix in ["-wal", "-shm", "-tmp"] {
            let sidecar = URL(fileURLWithPath: url.path + suffix)
            if FileManager.default.fileExists(atPath: sidecar.path) {
                try? FileManager.default.removeItem(at: sidecar)
            }
        }
        return removed
    }

    /// Pins the Core Data store and its SQLite sidecars to the strongest
    /// Data Protection class (`NSFileProtectionComplete`): unreadable until
    /// the device is fully unlocked.
    ///
    /// App data is protected at rest by default, but only with the weaker
    /// "complete-when-locked" class — still readable while the device sits
    /// locked. The vault holds user-entered clinical notes, so every store
    /// file gets the strongest class explicitly. The WAL/SHM sidecars are
    /// recreated on each open, so this runs after *every* successful load,
    /// not just at first launch.
    nonisolated private static func applyDataProtection(to url: URL?) {
        guard let url else { return }
        for file in [url,
                     URL(fileURLWithPath: url.path + "-wal"),
                     URL(fileURLWithPath: url.path + "-shm"),
                     URL(fileURLWithPath: url.path + "-tmp")] where FileManager.default.fileExists(atPath: file.path) {
            // Shared with the summary-file write path so every vault file gets
            // the same protection class through one helper (audit §6.1).
            applyCompleteFileProtection(to: file)
        }
    }

    private func markStoreLoaded() async {
        guard !isStoreLoaded else { return }
        
        // Check if migration is needed based on schema version
        if VaultModel.needsMigration() {
            #if DEBUG
            let lastVersion = VaultModel.lastKnownSchemaVersion()
            NSLog("NurseVault: Schema migration needed from version \(lastVersion) to \(VaultModel.currentSchemaVersion)")
            #endif
            // For now, perform the existing destructive reset if incompatible
            // In future, implement proper lightweight migration here
        }
        
        isStoreLoaded = true
        // Flush mutations that arrived while the store was loading (finding 6).
        if pendingSaveAfterLoad {
            pendingSaveAfterLoad = false
            _ = save()
        }
        startMonitoring()
        observeSyncEvents()
        refreshAccountStatus()
        await reload()
        // Empty placeholder shells (placeholder title, no file bytes, no
        // text) have nothing to retitle from and nothing worth keeping:
        // prune them before the title repair, which would otherwise stamp
        // them with a date and make them look like real scans.
        pruneEmptyPlaceholderDocuments()
        // Backfill titles for rows saved before FileSupport guarded against
        // empty filename stems (the "Untitled" pile-up in All Documents).
        // Idempotent: only placeholder/blank titles are rewritten.
        repairUntitledDocumentTitles()
        #if !os(watchOS)
        if sections.isEmpty {
            ensureDefaultSections()
        }
        // The built-in Code Blue content (ACLS + PALS algorithms and the drug
        // dosing used during those algorithms) is seeded above for fresh installs
        // and added to an existing Code Blue section by this step.
        ensureCodeBlueContent()
        #endif
        // One-time migration (all platforms): remove the legacy Merck vault import.
        // Merck is a bundled read-only reference (like the Drug Reference), never in
        // the vault. Runs on the watch too, so the watch self-heals locally even if
        // the CloudKit deletion of those docs has not propagated yet.
        applyMerckVaultMigration()
        
        // Save current schema version after successful load and migration
        VaultModel.saveCurrentSchemaVersion()
        
        isReady = true
    }

    /// Deletes every empty placeholder doc (see `VaultDoc.isEmptyPlaceholder`)
    /// in a single save and returns how many were removed. Docs with any
    /// content — file bytes or text — are never touched. On a failed save
    /// the context is rolled back, so a failed prune leaves the store
    /// exactly as it was instead of half-deleted.
    @discardableResult
    public func pruneEmptyPlaceholderDocuments() -> Int {
        let request: NSFetchRequest<VaultDoc> = NSFetchRequest(entityName: "Doc")
        guard let all = try? context.fetch(request) else { return 0 }
        let shells = all.filter(\.isEmptyPlaceholder)
        guard !shells.isEmpty else { return 0 }
        let ids = Set(shells.map(\.objectID))
        for shell in shells { context.delete(shell) }
        guard save() else {
            context.rollback()
            return 0
        }
        docs.removeAll { ids.contains($0.objectID) }
        return shells.count
    }

    /// Rewrites blank / placeholder doc titles from the best available
    /// evidence (filename stem, then note/extracted text, then date) and
    /// saves once. Returns how many docs were retitled. Docs with a real
    /// title are untouched.
    @discardableResult
    public func repairUntitledDocumentTitles() -> Int {
        let request: NSFetchRequest<VaultDoc> = NSFetchRequest(entityName: "Doc")
        guard let all = try? context.fetch(request) else { return 0 }
        var repaired = 0
        for doc in all where VaultDoc.isPlaceholderTitle(doc.title) {
            let replacement = doc.displayTitle
            guard replacement != doc.title else { continue }
            doc.title = replacement
            repaired += 1
        }
        if repaired > 0 { _ = save() }
        return repaired
    }

    // MARK: - Store location

    nonisolated private static func storeURL() -> URL {
        VaultStoreLocation.storeURL
    }

    // MARK: - Sync status

    private func startMonitoring() {
        let monitor = NWPathMonitor()
        let queue = DispatchQueue(label: "NurseVault.path-monitor")
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            Task { @MainActor in
                self?.setOnline(online)
            }
        }
        monitor.start(queue: queue)
        pathMonitor = monitor
        setOnline(monitor.currentPath.status == .satisfied)
    }

    /// Queries the CloudKit account state.
    ///
    /// `CKContainer.default()` can throw when the running build has no
    /// CloudKit container entitlement (e.g. an unsigned development build);
    /// the `accountStatus` callback reports that as `.noAccount`, so no
    /// separate entitlement pre-check is needed.
    private func refreshAccountStatus() {
        CKContainer.default().accountStatus { [weak self] status, _ in
            let available = status == .available
            Task { @MainActor in
                self?.setCloudAvailable(available)
            }
        }
    }

    /// Reloads local data when a sync with the server finishes, so edits made
    /// on the user's other devices appear while the app is open.
    private func observeSyncEvents() {
        let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
        let observer = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: nil
        ) { [weak self] note in
            guard let event = note.userInfo?[key] as? NSPersistentCloudKitContainer.Event else { return }
            Task { @MainActor in
                self?.handleSyncEvent(event)
            }
        }
        syncObserver = observer
    }

    private func handleSyncEvent(_ event: NSPersistentCloudKitContainer.Event) {
        guard event.endDate != nil else { return }
        switch event.type {
        case .import:
            if event.succeeded {
                Task { await reload() }
                setCloudAvailable(true)
            }
        case .export:
            setCloudAvailable(event.succeeded)
        case .setup:
            break
        @unknown default:
            break
        }
    }

    private func setOnline(_ online: Bool) {
        isOnline = online
        updateSyncState()
    }

    private func setCloudAvailable(_ available: Bool) {
        cloudAvailable = available
        updateSyncState()
    }

    private func updateSyncState() {
        if !cloudAvailable {
            syncState = .notSignedIn
        } else if !isOnline {
            syncState = .offline
        } else {
            syncState = .synced
        }
    }

    // MARK: - Loading

    /// Fetches sections, folders, and documents on a background context so
    /// `reload()` doesn't block the main thread while the store is opened or the
    /// vault is large. Results are plain fetched objects handed back to this
    /// @MainActor call; they are read-only reference data, so reading their
    /// attributes from the main actor once materialized is safe.
    private static func fetchReloadSnapshot(container: NSPersistentCloudKitContainer) async -> (sections: [VaultSection], folders: [VaultFolder], docs: [VaultDoc]) {
        return await withCheckedContinuation { continuation in
            // `newBackgroundContext()` returns a private-queue context configured
            // for this container's store; we never name its coordinator type.
            let background = container.newBackgroundContext()
            background.perform {
                // Build the requests inside the background block so nothing
                // non-Sendable is captured across the actor boundary.
                let sectionFetch = NSFetchRequest<VaultSection>(entityName: "Section")
                sectionFetch.sortDescriptors = [
                    NSSortDescriptor(key: "sortOrder", ascending: true),
                    NSSortDescriptor(key: "name", ascending: true)
                ]
                let folderFetch = NSFetchRequest<VaultFolder>(entityName: "Folder")
                let docFetch = NSFetchRequest<VaultDoc>(entityName: "Doc")
                let snapshot = (
                    sections: (try? background.fetch(sectionFetch)) ?? [],
                    folders: (try? background.fetch(folderFetch)) ?? [],
                    docs: (try? background.fetch(docFetch)) ?? []
                )
                continuation.resume(returning: snapshot)
            }
        }
    }

    /// Reloads local data when a sync with the server finishes, so edits made
    /// on the user's other devices appear while the app is open.
    ///
    /// - Parameter `suppressIfSaved`: when `true`, skips updating in-memory
    ///   arrays if the caller just saved (the arrays are already correct from
    ///   the synchronous mutation). This prevents a saved deletion from being
    ///   undone when `reload` refetches from Core Data.
    /// Re-reads sections/docs from the store off the main thread.
    ///
    /// `suppressIfSaved` skips the in-memory refresh when the caller just
    /// wrote to Core Data and already mutated `docs`/`sections` synchronously
    /// (see `addNote`), avoiding a fetch that would resurrect deleted rows.
    public func reload(suppressIfSaved: Bool = false) async {
        guard isStoreLoaded else { return }
        // Fetch off the main thread so opening the store or scanning a large
        // vault can't freeze the UI (see §7.1).
        let snapshot = await Self.fetchReloadSnapshot(container: container)
        // If the caller just saved, the in-memory arrays are already correct
        // (synchronous mutations + saved to Core Data). Refreshing from the
        // store would re-add a deleted doc or miss a newly added one, so skip.
        if !suppressIfSaved {
            sections = snapshot.sections
            folders = snapshot.folders
            docs = snapshot.docs
        }
        await maintainSearchIndex()
        writeSummary()
        lastFullReloadDate = Date()
        // On watchOS the Core Data store is always empty (separate store URL).
        // Fall back to the watch-friendly summary written by the main app.
        #if os(watchOS)
        if sections.isEmpty {
            if let summary = WatchVaultSummary.load() {
                self.watchSummary = summary
            } else {
                #if DEBUG
                NSLog("NurseVault (watch): No summary file found. Main app may not have written it yet.")
                #endif
            }
        }
        #endif
    }

    /// Reloads local data only when the last full `reload()` finished more
    /// than `maxAge` seconds ago, so routine lifecycle events (returning to
    /// the foreground) coalesce instead of each triggering a full vault
    /// re-fetch plus an App Group summary rewrite (audit §5.2). CloudKit
    /// sync-import events deliberately bypass this and call `reload()`
    /// directly — they are the reason reloads exist.
    public func reloadIfStale(maxAge: TimeInterval = 60) async {
        guard let last = lastFullReloadDate,
              Date().timeIntervalSince(last) < maxAge else {
            await reload()
            return
        }
    }

    /// Fetches a document by its persistent-ID URI. Used to open a document
    /// chosen from the universal search, where only the ID survives the hop
    /// into the vault stack. Returns nil on OS versions whose SDK can't
    /// resolve the URI (callers fall back to the in-memory object).
    public func doc(withPersistentURI uri: String) -> VaultDoc? {
        guard #available(iOS 18.0, macOS 15.0, tvOS 18.0, watchOS 11.0, *) else { return nil }
        guard let objectID = context.persistentStoreCoordinator?.managedObjectID(for: uri) else {
            return nil
        }
        let request = NSFetchRequest<VaultDoc>(entityName: "Doc")
        request.predicate = NSPredicate(format: "objectID == %@", objectID)
        request.fetchLimit = 1
        return try? context.fetch(request).first
    }

    /// Saves pending Core Data changes to the store. Returns `true` on
    /// success, `false` when the save fails (disk full, corruption, etc).
    ///
    /// Contract: returns `true` both when a save was written and when there
    /// was nothing to write (or the store is not loaded yet); `false` only when
    /// `context.save()` threw. Callers that must distinguish should check
    /// `lastSaveError`.
    ///
    /// A failed save does **not** roll back the context — the pending changes
    /// remain so the user can retry (e.g., after freeing disk space).
    public func save() -> Bool {
        guard isStoreLoaded else {
            // The store is still loading: queue the flush instead of dropping
            // the mutation. Audit finding 6: this path used to return success
            // without saving, so notes created in the first seconds after
            // launch never reached the store and vanished on relaunch.
            pendingSaveAfterLoad = true
            #if DEBUG
            NSLog("NurseVault: save() deferred — store not loaded yet")
            #endif
            return true
        }
        guard context.hasChanges else { return true }
        do {
            try context.save()
            lastSaveError = nil
            return true
        } catch {
            #if DEBUG
            NSLog("NurseVault: save failed: \(error.localizedDescription)")
            #endif
            lastSaveError = error
            saveFailureCount += 1
            return false
        }
    }

    // MARK: - Sections

    /// Seeds the default sections on first use: Code Blue, Lab Values, Drugs, Other.
    public func ensureDefaultSections() {
        guard isStoreLoaded else { return }
        guard sections.isEmpty else { return }
        let defaults: [(name: String, icon: String)] = [
            ("Code Blue", "cross.vial"),
            ("Lab Values", "testtube.2"),
            ("Drugs", "pills"),
            ("Other", "folder")
        ]
        for (index, preset) in defaults.enumerated() {
            let section = VaultSection(context: context)
            section.name = preset.name
            section.icon = preset.icon
            section.sortOrder = NSNumber(value: index)
        }
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    /// Merck Manual is a **bundled, read-only reference** — presented through
    /// `MerckManualView` (iOS/macOS) and the watch's shared `WatchReferenceScreen`
    /// (`.merck` dataset) — exactly
    /// like the Drug Reference. By design it is **never** stored in the Core
    /// Data vault, so it is never pushed to iCloud and never imported onto the
    /// watch.
    ///
    /// An earlier build shipped a one-time migration that imported the ~2,834
    /// Merck topics into the vault as documents. Because `syncToWatch` defaults
    /// on, that set syncs to CloudKit and then to the watch, where materializing
    /// thousands of large documents overwhelms the watch app and leaves it
    /// unresponsive after a sync. This one-time migration reverses that on every
    /// platform: it deletes the legacy "Merck Manual" section and its documents
    /// so the vault (and the watch) hold only the user's own content. It reads
    /// only the light section name per document — never `noteText`/`fileData` —
    /// so it stays cheap even on the watch.
    private static let legacyMerckRemovedKey = "nursevault.legacyMerckVaultRemoved.v1"

    private func applyMerckVaultMigration() {
        guard !UserDefaults.standard.bool(forKey: Self.legacyMerckRemovedKey) else { return }

        let sectionFetch = NSFetchRequest<VaultSection>(entityName: "Section")
        sectionFetch.predicate = NSPredicate(format: "name == %@", "Merck Manual")
        guard let legacySection = try? context.fetch(sectionFetch).first else {
            UserDefaults.standard.set(true, forKey: Self.legacyMerckRemovedKey)
            return
        }

        let docFetch = NSFetchRequest<VaultDoc>(entityName: "Doc")
        docFetch.predicate = NSPredicate { _, dict in
            guard let dict,
                  let section = dict["section"] as? NSManagedObject,
                  let name = section.value(forKey: "name") as? String else { return false }
            return name == "Merck Manual"
        }
        let docs = (try? context.fetch(docFetch)) ?? []
        for doc in docs { context.delete(doc) }
        context.delete(legacySection)
        _ = save()
        #if DEBUG
        NSLog("NurseVault: Merck vault migration removed \(docs.count) legacy doc(s); Merck is now bundled-only.")
        #endif
        UserDefaults.standard.set(true, forKey: Self.legacyMerckRemovedKey)
    }

    @discardableResult
    public func addSection(name: String, icon: String = "folder") -> VaultSection {
        let section = VaultSection(context: context)
        section.name = name
        section.icon = icon
        let highest = sections.map { ($0.sortOrder?.int64Value) ?? 0 }.max() ?? -1
        section.sortOrder = NSNumber(value: highest + 1)
        _ = save()
        Task { await reload() }
        return section
    }

    public func renameSection(_ section: VaultSection, to name: String) {
        section.name = name
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    public func renameFolder(_ folder: VaultFolder, to name: String) {
        folder.name = name
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    public func deleteSection(_ section: VaultSection) {
        context.delete(section)
        let saved = save()
        sections.removeAll { $0 === section }
        Task { await reload(suppressIfSaved: saved) }
    }

    @discardableResult
    public func addFolder(name: String, in section: VaultSection? = nil, parent: VaultFolder? = nil) -> VaultFolder {
        let folder = VaultFolder(context: context)
        folder.name = name
        folder.section = parent?.section ?? section
        folder.parent = parent
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return folder
    }

    public func deleteFolder(_ folder: VaultFolder) {
        context.delete(folder)
        let saved = save()
        folders.removeAll { $0 === folder }
        Task { await reload(suppressIfSaved: saved) }
    }

    /// Moves a folder under a new parent (or to the top level with `nil`).
    ///
    /// A folder's `section` always names the top-level section it belongs
    /// to, so moving under a parent inherits that parent's section. Moving a
    /// folder into itself or one of its own descendants is refused — that
    /// would create a cycle and orphan the subtree.
    public func moveFolder(_ folder: VaultFolder, to parent: VaultFolder? = nil) {
        // `canSetParent` walks the proposed parent's ancestry (including the
        // parent itself), refusing both "move into itself" and "move into its
        // own subtree" — the single validation path for cycles (audit §9.4).
        if let parent, !folder.canSetParent(parent) {
            return
        }
        folder.parent = parent
        folder.section = parent?.section
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    /// Reorders sections after a drag (indices refer to the current `sections` array).
    public func moveSections(from source: IndexSet, to destination: Int) {
        var ordered = sections
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, section) in ordered.enumerated() {
            section.sortOrder = NSNumber(value: index)
        }
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    // MARK: - Documents

    /// Creates a note and stores it in the vault.
    ///
    /// Contract: the returned doc is immediately present in `docs` (the UI
    /// updates without waiting for a reload), and is persisted unless
    /// `save()` reports failure — in which case `lastSaveError` explains why
    /// and the doc stays in memory for a retry. A nil `section` (All
    /// Documents) is stored as nil and surfaces through the nil-section
    /// queries.
    @discardableResult
    public func addNote(title: String, body: String, to section: VaultSection?, in folder: VaultFolder? = nil) -> VaultDoc {
        let doc = VaultDoc(context: context)
        doc.title = title
        doc.noteText = body
        doc.addedDate = Date()
        doc.section = folder?.section ?? section
        doc.folder = folder
        let saved = save()
        if !saved {
            #if DEBUG
            NSLog("NurseVault: addNote save failed: \(lastSaveError?.localizedDescription ?? "unknown")")
            #endif
        }
        // Mirror deleteDocument: update the in-memory array now so the UI
        // reflects creation immediately (this append is what makes the new
        // row visible).
        docs.append(doc)
        // Always suppress the refresh here: an unsuppressed fetch rebuilds
        // `docs` from the store, which does not contain the note yet when the
        // save was deferred (store still loading) or failed — wiping the
        // append. The deferred flush in `markStoreLoaded` (followed by its
        // own reload) reconciles `docs` once the note is actually persisted.
        scheduleReload(suppressIfSaved: true)
        return doc
    }

    /// Coalesces reload work: a new note or folder import supersedes any
    /// reload still in flight, so bursts of mutations cannot stack parallel
    /// fetches (each of which re-reads the whole store).
    func scheduleReload(suppressIfSaved: Bool = false) {
        reloadTask?.cancel()
        reloadTask = Task { await reload(suppressIfSaved: suppressIfSaved) }
    }

    /// Deletes a document from the vault.
    ///
    /// This method is synchronous but spawns an async reload task so the
    /// UI updates quickly via the synchronous `docs.removeAll` and then
    /// receives the definitive list from the store.
    @discardableResult
    public func deleteDocument(_ doc: VaultDoc) -> Bool {
        context.delete(doc)
        guard save() else {
            // A failed save leaves the row in the store; keep it in
            // memory too, so the row does not vanish and then resurrect
            // on the next reload (the "deletion didn't stick" report).
            context.rollback()
            return false
        }
        // Update in-memory arrays immediately for responsive UI.
        docs.removeAll { $0.objectID == doc.objectID }
        scheduleReload(suppressIfSaved: true)
        return true
    }

    /// Deletes several documents in one save. Returns `false` (with the
    /// context rolled back, store and memory untouched) if the save fails.
    @discardableResult
    public func deleteDocuments(_ targets: [VaultDoc]) -> Bool {
        var seen = Set<NSManagedObjectID>()
        let unique = targets.filter { seen.insert($0.objectID).inserted }
        guard !unique.isEmpty else { return true }
        let ids = Set(unique.map { $0.objectID })
        for doc in unique { context.delete(doc) }
        guard save() else {
            context.rollback()
            return false
        }
        docs.removeAll { ids.contains($0.objectID) }
        scheduleReload(suppressIfSaved: true)
        return true
    }

    /// Pass `section: nil` to remove the document from any section.
    ///
    /// When `folder` is non-nil it wins over `section`: the document's
    /// section is derived from the folder, keeping the "a document inside a
    /// folder belongs to the folder's section" invariant.
    public func updateDocument(
        _ doc: VaultDoc,
        title: String? = nil,
        noteText: String? = nil,
        section: VaultSection? = nil,
        folder: VaultFolder? = nil
    ) {
        if let title, !title.isEmpty { doc.title = title }
        doc.noteText = noteText
        doc.section = folder?.section ?? section
        doc.folder = folder
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }

    /// Documents directly in one section, or everything when `section` is
    /// nil. Documents inside folders of the section count toward the section
    /// (a document's `section` always names the top-level section it
    /// belongs to, no matter how deep its folder is).
    public func docs(in section: VaultSection?) -> [VaultDoc] {
        let result: [VaultDoc] = section == nil
            ? docs
            : docs.filter { $0.section === section }
        return result.sorted {
            ($0.title ?? "").localizedCompare($1.title ?? "") == .orderedAscending
        }
    }

    /// Documents directly in one folder, or everything when `folder` is nil.
    public func docs(in folder: VaultFolder?) -> [VaultDoc] {
        let result: [VaultDoc] = folder == nil
            ? docs
            : docs.filter { $0.folder === folder }
        return result.sorted {
            ($0.title ?? "").localizedCompare($1.title ?? "") == .orderedAscending
        }
    }

    /// Document counts per section, computed in a single pass over `docs`
    /// keyed by objectID. Sidebar badges should use this instead of calling
    /// `docs(in:)` per row — that ran a filter *and* a localized sort for
    /// every visible row on every render (audit §7.5).
    public func documentCountPerSection() -> [NSManagedObjectID: Int] {
        var counts: [NSManagedObjectID: Int] = [:]
        for doc in docs {
            if let sectionID = doc.section?.objectID {
                counts[sectionID, default: 0] += 1
            }
        }
        return counts
    }

    /// Document counts per folder, computed in a single pass (see above).
    public func documentCountPerFolder() -> [NSManagedObjectID: Int] {
        var counts: [NSManagedObjectID: Int] = [:]
        for doc in docs {
            if let folderID = doc.folder?.objectID {
                counts[folderID, default: 0] += 1
            }
        }
        return counts
    }

    /// Folders directly inside one section (top level of the section's
    /// hierarchy), or the top-level folders of the whole vault when `nil`.
    public func folders(in section: VaultSection?) -> [VaultFolder] {
        let result: [VaultFolder] = section == nil
            ? folders.filter { $0.parent == nil }
            : folders.filter { $0.section === section && $0.parent == nil }
        return result.sorted {
            ($0.name ?? "").localizedCompare($1.name ?? "") == .orderedAscending
        }
    }

    /// Folders directly inside one folder, or everything when `nil`.
    public func subfolders(of folder: VaultFolder?) -> [VaultFolder] {
        let result: [VaultFolder] = folder == nil
            ? folders
            : folders.filter { $0.parent === folder }
        return result.sorted {
            ($0.name ?? "").localizedCompare($1.name ?? "") == .orderedAscending
        }
    }

    /// Every folder in the subtree rooted at `root`, including `root`
    /// itself.
    public func subtreeFolders(of root: VaultFolder) -> [VaultFolder] {
        var result: [VaultFolder] = [root]
        var queue = [root]
        while !queue.isEmpty {
            let current = queue.removeFirst()
            for child in subfolders(of: current) {
                result.append(child)
                queue.append(child)
            }
        }
        return result
    }

    /// Every document in the subtree rooted at `folder` (the folder itself
    /// and all of its descendants), sorted by title.
    public func allDocs(in folder: VaultFolder) -> [VaultDoc] {
        let ids = Set(subtreeFolders(of: folder).map(\.objectID))
        return docs.filter { $0.folder.map { ids.contains($0.objectID) } ?? false }
            .sorted {
                ($0.title ?? "").localizedCompare($1.title ?? "") == .orderedAscending
            }
    }
}
