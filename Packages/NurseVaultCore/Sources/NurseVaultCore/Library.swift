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
    public private(set) var docs: [VaultDoc] = []
    public private(set) var syncState: SyncState = .syncing

    /// Set when an existing on-disk store was written with an older model
    /// (before folders existed) and had to be reset so the app can start.
    public private(set) var storeWasReset = false
    /// True once the Core Data store has finished loading and initial data is available.
    public private(set) var isReady = false
    /// Last error encountered when saving Core Data changes. Nil if the last save succeeded.
    public private(set) var lastSaveError: Error? = nil

    @ObservationIgnored private let container: NSPersistentCloudKitContainer
    @ObservationIgnored private let context: NSManagedObjectContext
    @ObservationIgnored private var pathMonitor: NWPathMonitor?
    @ObservationIgnored private var syncObserver: NSObjectProtocol?
    @ObservationIgnored private var cloudAvailable = false
    @ObservationIgnored private var isOnline = false
    @ObservationIgnored private var isStoreLoaded = false
    @ObservationIgnored var searchCache: [URL: SearchEntry] = [:]
    /// Tracks cache entry insertion order so `evictOldestSearchEntries`
    /// removes the *earliest inserted* entries (not arbitrary dictionary
    /// iteration order, which is undefined in Swift).
    @ObservationIgnored var searchCacheKeysOrder: [URL] = []
    @ObservationIgnored var searchInflight = Set<URL>()
    /// Timestamp of the last full index pass; skips redundant full passes
    /// within 3 seconds (rapid saves, imports, moves coalesce).
    @ObservationIgnored var lastIndexTimestamp: Date? = nil
    /// Protects concurrent access to `searchCache`, `searchCacheKeysOrder`,
    /// `searchInflight`, and `lastIndexTimestamp`.
    @ObservationIgnored var searchLock = NSLock()

    /// In-flight PDF-extraction tasks keyed by document cache ID, so a task can
    /// be cancelled if its document is removed before extraction finishes.
    @ObservationIgnored var inFlightExtractions: [URL: Task<Void, Never>] = [:]
    private var iso8601Formatter: ISO8601DateFormatter = { let f = ISO8601DateFormatter(); return f }()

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
                #if DEBUG
                NSLog("NurseVault: could not load the local store: \(error.localizedDescription)")
                #endif
            }
            Self.applyDataProtection(to: container.persistentStoreDescriptions.first?.url)
            Task { @MainActor in
                await self?.markStoreLoaded()
            }
        }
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
        #if os(iOS) || os(watchOS)
        guard let url else { return }
        for file in [url,
                     URL(fileURLWithPath: url.path + "-wal"),
                     URL(fileURLWithPath: url.path + "-shm"),
                     URL(fileURLWithPath: url.path + "-tmp")] where FileManager.default.fileExists(atPath: file.path) {
            do {
                try FileManager.default.setAttributes([FileAttributeKey.protectionKey: FileProtectionType.complete], ofItemAtPath: file.path)
                #if DEBUG
                let attrs = try FileManager.default.attributesOfItem(atPath: file.path)
                if (attrs[.protectionKey] as? String) != FileProtectionType.complete.rawValue {
                    NSLog("NurseVault: data protection not applied to \(file.lastPathComponent): \(String(describing: attrs[.protectionKey]))")
                }
                #endif
            } catch {
                // Log error persistently for debugging using OSLog
                let logger = Logger(subsystem: "com.josephwoods.nursevault", category: "Security")
                logger.error("Could not set data protection on \(file.lastPathComponent): \(error.localizedDescription)")
            }
        }
        #else
        _ = url // macOS has no Data Protection; files are covered by disk encryption.
        #endif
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
        startMonitoring()
        observeSyncEvents()
        refreshAccountStatus()
        await reload()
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

    /// `CKContainer.default()` throws when the app has no CloudKit container
    /// entitlement (e.g. an unsigned development build), so check first.
    nonisolated private static func hasCloudKitEntitlement() -> Bool {
        // Bundle.infoDictionary does not reliably expose entitlements.
        // The presence of the CloudKit entitlement can only be tested at runtime
        // by attempting to use CKContainer. Returning true lets refreshAccountStatus
        // try the account check and fail gracefully if the entitlement is missing.
        return true
    }

    private func refreshAccountStatus() {
        guard Self.hasCloudKitEntitlement() else {
            setCloudAvailable(false)
            return
        }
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

    // MARK: - Watch-friendly computed properties

    /// Sections available on the watch: Core Data if populated, otherwise from summary.
    public var watchSections: [WatchSection] {
        if !sections.isEmpty {
            // Core Data has data (running on iPhone/Mac) — wrap it.
            return sections.map { WatchSection(id: $0.objectID.uriRepresentation().absoluteString, name: $0.name, icon: $0.icon) }
        }
        // Core Data is empty (watchOS) — use summary.
        guard let summary = watchSummary else { return [] }
        return summary.sections.map { WatchSection(
            id: $0.name ?? "", 
            name: $0.name, 
            icon: $0.icon
        )}
    }

    private func watchDoc(from doc: VaultDoc) -> WatchDoc {
        WatchDoc(
            id: doc.objectID.uriRepresentation().absoluteString,
            title: doc.title,
            fileName: doc.fileName,
            mimeType: doc.mimeType,
            noteText: doc.extractedText ?? doc.noteText,
            addedDateISO: doc.addedDate.map { iso8601Formatter.string(from: $0) },
            sectionName: doc.section?.name,
            sectionIcon: doc.section?.icon
        )
    }

    /// Documents available on the watch: Core Data if populated, otherwise from summary.
    public var watchDocs: [WatchDoc] {
        if !docs.isEmpty {
            return docs.map(watchDoc(from:))
        }
        guard let summary = watchSummary else { return [] }
        return summary.documents.enumerated().map { idx, doc in
            WatchDoc(
                id: doc.title ?? doc.fileName ?? "doc-\(idx)",
                title: doc.title,
                fileName: doc.fileName,
                mimeType: doc.mimeType,
                noteText: doc.noteText,
                addedDateISO: doc.addedDateISO,
                sectionName: doc.sectionName,
                sectionIcon: doc.sectionIcon
            )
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

    /// Filtered documents matching the search text, from either source.
    public func watchDocs(matching query: String) -> [WatchDoc] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return watchDocs.filter { doc in
            (doc.title ?? "").localizedCaseInsensitiveContains(trimmed) ||
            (doc.fileName ?? "").localizedCaseInsensitiveContains(trimmed) ||
            (doc.noteText ?? "").localizedCaseInsensitiveContains(trimmed)
        }
    }

    /// Documents in a specific watch section.
    public func watchDocs(in watchSection: WatchSection) -> [WatchDoc] {
        guard !sections.isEmpty else {
            return watchDocs.filter { $0.sectionName == watchSection.name }
        }
        let target = sections.first { $0.name == watchSection.name }
        guard let section = target else { return [] }
        return docs(in: section).map(watchDoc(from:))
    }

    /// Refreshes the small summary the watch widget reads for its complication,
    /// plus the detailed watch summary with section/document metadata.
    private func writeSummary() {
        VaultSummary.write(
            .init(
                sectionCount: sections.count,
                documentCount: docs.count,
                updatedAt: Date()
            )
        )
        writeWatchSummaryInternal()
        #if os(watchOS)
        // The watch app is the only process on the watch, so it can ask
        // WidgetKit to re-run the widget's timeline right away instead of
        // letting the complication wait for its 30-minute refresh.
        // watchOS's WidgetCenter has no no-argument `reloadTimelines()`,
        // so the kind is passed explicitly (single source of truth in
        // `VaultWidget.complicationKind`). Other platforms have no Nurse
        // Vault widget, so this is a no-op there.
        WidgetCenter.shared.reloadTimelines(ofKind: VaultWidget.complicationKind)
        #endif
    }

    /// Writes the watch summary immediately, even outside the normal save/reload
    /// cycle. Used by the main app on launch to ensure the watch has data right away.
    public func writeWatchSummaryForced() {
        guard isStoreLoaded else { return }
        writeWatchSummaryInternal()
    }

    private func writeWatchSummaryInternal() {
        // Only include sections that are set to sync to watch.
        let syncedSections = sections.filter { $0.syncToWatch }
        let sectionEntries = syncedSections.map { WatchVaultSummary.SectionEntry(
            name: $0.name,
            icon: $0.icon
        )}
        // Only include docs from synced sections.
        let syncedSectionIDs = Set(syncedSections.map { $0.objectID })
        let docEntries = docs.filter { doc in
            guard let section = doc.section else { return false }
            return syncedSectionIDs.contains(section.objectID)
        }.map { doc -> WatchVaultSummary.DocEntry in
            WatchVaultSummary.DocEntry(
                title: doc.title,
                fileName: doc.fileName,
                mimeType: doc.mimeType,
                noteText: doc.noteText,
                addedDateISO: doc.addedDate.map { iso8601Formatter.string(from: $0) },
                sectionName: doc.section?.name,
                sectionIcon: doc.section?.icon
            )
        }
        WatchVaultSummary.write(
            .init(
                sections: sectionEntries,
                documents: docEntries,
                updatedAt: Date()
            )
        )
    }

    /// Saves pending Core Data changes to the store. Returns `true` on
    /// success, `false` when the save fails (disk full, corruption, etc).
    ///
    /// A failed save does **not** roll back the context — the pending changes
    /// remain so the user can retry (e.g., after freeing disk space).
    public func save() -> Bool {
        guard isStoreLoaded, context.hasChanges else { return true }
        do {
            try context.save()
            lastSaveError = nil
            return true
        } catch {
            #if DEBUG
            NSLog("NurseVault: save failed: \(error.localizedDescription)")
            #endif
            lastSaveError = error
            return false
        }
    }

    // MARK: - Code Blue content

    /// The built-in vault section that hosts the resuscitation content.
    private static let codeBlueSectionName = "Code Blue"
    private static let codeBlueSectionIcon = "cross.vial"

    /// Ensures the built-in Code Blue content — the ACLS and PALS resuscitation
    /// algorithms plus the drug dosing used during those algorithms — is present
    /// in the vault.
    ///
    /// Fresh installs create the empty "Code Blue" default section and seed the
    /// built-in documents through `ensureDefaultSections`. Installs that already
    /// have a vault get the built-in documents added to their existing Code Blue
    /// section when missing, so the new ACLS/PALS material ships without a vault
    /// reset.
    public func ensureCodeBlueContent() {
        guard isStoreLoaded else { return }
        guard let section = codeBlueSection() else { return }
        let existingTitles = Set(docs(in: section).map { $0.title ?? "" })
        for algorithm in [CodeBlueContent.adultACLS, CodeBlueContent.pediatricPALS] {
            if existingTitles.contains(algorithm.title) { continue }
            _ = addNote(title: algorithm.title, body: algorithm.documentBody, to: section)
        }
    }

    /// Finds the built-in Code Blue section.
    private func codeBlueSection() -> VaultSection? {
        if let existing = sections.first(where: { $0.name == Self.codeBlueSectionName }) {
            return existing
        }
        let request = NSFetchRequest<VaultSection>(entityName: "Section")
        request.predicate = NSPredicate(format: "name == %@", Self.codeBlueSectionName)
        return try? context.fetch(request).first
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
    /// `MerckManualView` (iPhone/Mac) and `WatchMerckLibrary` (watch) — exactly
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
        // `isAncestor` includes the folder itself, so this single check
        // refuses both "move into itself" and "move into its own subtree".
        if let parent, folder.isAncestor(of: parent) {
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

    /// The outcome of a folder import, for the UI to summarize.
    public struct FolderImportResult: Sendable {
        public var folderName: String
        public var importedCount: Int
        public var skippedNames: [String]
        public var skippedByTotalLimit: Int

        public var summary: String {
            let skippedDetails = skippedDetails
            guard importedCount > 0 else {
                return skippedNames.isEmpty
                    ? "“\(folderName)” didn’t contain any importable files."
                    : "Nothing could be imported from “\(folderName)”.\n\(skippedDetails)"
            }
            let imported = importedCount == 1 ? "1 document" : "\(importedCount) documents"
            let base = "Imported \(imported) into “\(folderName)”."
            guard skippedNames.isEmpty else { return base + "\n" + skippedDetails }
            guard skippedByTotalLimit > 0 else { return base }
            return base + " (folder total limit reached; \(skippedByTotalLimit) additional file\(skippedByTotalLimit == 1 ? " was" : "s were") skipped due to total import limit)"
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

    /// Imports a directory as a new folder, mirroring its subdirectories as
    /// nested vault folders. Files that are unreadable or over the size
    /// limit are skipped and reported, never fatal.
    public func importFolder(
        at url: URL,
        to section: VaultSection? = nil,
        in folder: VaultFolder? = nil
    ) -> FolderImportResult {
        let name = url.lastPathComponent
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

        let rootName = Self.uniqueName(name, among: &destinationNames)
        let root = VaultFolder(context: context)
        root.name = rootName
        root.section = folder?.section ?? section
        root.parent = folder

        var progress = ImportProgress()
        importDirectory(url, into: root, section: section, existingNames: destinationNames, progress: &progress)
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return .init(
            folderName: rootName,
            importedCount: progress.imported,
            skippedNames: progress.skipped,
            skippedByTotalLimit: progress.skippedByLimit
        )
    }

    /// The maximum total data size for a single folder import. Files beyond
    /// this limit are skipped (even if they are under 48 MB individually).
    private static let maxImportBytes = 1 * 1024 * 1024 * 1024  // 1 GB

    private struct ImportProgress {
        var imported: Int = 0
        var skipped: [String] = []
        var bytesUsed: Int64 = 0
        var skippedByLimit: Int = 0
    }

    /// Walks `url` into `vaultFolder`, creating nested folders and documents.
    /// Files that would push the total beyond `maxImportBytes` are skipped.
    private func importDirectory(
        _ url: URL,
        into vaultFolder: VaultFolder,
        section: VaultSection?,
        existingNames: Set<String>,
        progress: inout ImportProgress
    ) {
        var names = existingNames
        for entry in FileSupport.directoryEntries(at: url) {
            if FileSupport.isDirectory(at: entry) {
                let unique = Self.uniqueName(entry.lastPathComponent, among: &names)
                let subfolder = VaultFolder(context: context)
                subfolder.name = unique
                subfolder.section = vaultFolder.section ?? section
                subfolder.parent = vaultFolder
                names.insert(unique.lowercased())
                importDirectory(entry, into: subfolder, section: section, existingNames: [], progress: &progress)
            } else if progress.bytesUsed < Self.maxImportBytes {
                do {
                    let file = try FileSupport.importFile(at: entry)
                    let doc = VaultDoc(context: context)
                    doc.title = file.title
                    doc.fileName = file.fileName
                    doc.mimeType = file.mimeType
                    doc.fileData = file.data
                    doc.addedDate = Date()
                    doc.section = vaultFolder.section ?? section
                    doc.folder = vaultFolder
                    progress.imported += 1
                    progress.bytesUsed += Int64(file.data.count)
                } catch {
                    progress.skipped.append(entry.lastPathComponent)
                }
            } else {
                progress.skippedByLimit += 1
                progress.skipped.append(entry.lastPathComponent)
            }
        }
    }

    /// A name that doesn’t collide with the given sibling names
    /// (case-insensitive); appends “ (2)”, “ (3)”, and so on.
    /// The chosen name is recorded in `names` so later calls in the same
    /// run can’t reuse it.
    private static func uniqueName(_ base: String, among names: inout Set<String>) -> String {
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

    @discardableResult
    public func addNote(title: String, body: String, to section: VaultSection?, in folder: VaultFolder? = nil) -> VaultDoc {
        let doc = VaultDoc(context: context)
        doc.title = title
        doc.noteText = body
        doc.addedDate = Date()
        doc.section = folder?.section ?? section
        doc.folder = folder
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return doc
    }

    /// Deletes a document from the vault.
    ///
    /// This method is synchronous but spawns an async reload task so the
    /// UI updates quickly via the synchronous `docs.removeAll` and then
    /// receives the definitive list from the store.
    public func deleteDocument(_ doc: VaultDoc) {
        context.delete(doc)
        let saved = save()
        // Update in-memory arrays immediately for responsive UI.
        docs.removeAll { $0.objectID == doc.objectID }
        Task { await reload(suppressIfSaved: saved) }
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

    // MARK: - Books
    
    /// Documents flagged as books (totalPages > 0, set by `addBook`).
    /// These are excluded from the general document list and appear
    /// only in the Books section.
    public var books: [VaultDoc] {
        docs.filter { $0.isBook }
            .sorted { ($0.title ?? "").localizedCompare($1.title ?? "") == .orderedAscending }
    }
    
    /// Adds a document as a book with extracted text and page metadata.
    /// Returns the created document.
    @discardableResult
    public func addBook(
        imported: ImportedFile,
        extractedText: String? = nil
    ) -> VaultDoc {
        let doc = addDocument(
            imported: imported,
            extractedText: extractedText,
            to: nil,
            in: nil
        )
        // Determine page count from PDF data.
        let pageCount: Int
        #if canImport(PDFKit)
        if let pdf = PDFDocument(data: imported.data) {
            pageCount = pdf.pageCount
        } else {
            pageCount = 0
        }
        #else
        pageCount = 0
        #endif
        doc.markAsBook(totalPages: pageCount)
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
        return doc
    }
    
    /// Toggles a bookmark on a specific page of a book document.
    /// Updates the in-memory state and persists the change.
    public func toggleBookmark(_ doc: VaultDoc, page: Int) {
        doc.toggleBookmarkPage(page)
        let saved = save()
        Task { await reload(suppressIfSaved: saved) }
    }
    
    /// Saves reading progress for a book document.
    /// Updates the current page and last-read timestamp, persists the change.
    public func saveBookReadingProgress(_ doc: VaultDoc, page: Int) {
        doc.updateReadingProgress(to: page)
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
