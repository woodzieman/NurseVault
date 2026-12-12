import SwiftUI
import NurseVaultCore
import NurseVaultLLM
import OSLog

struct RootView: View {
    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "RootView")

    @Environment(Library.self) private var library
    @Environment(DrugLibrary.self) private var drugLibrary
    @Environment(MerckTopicLibrary.self) private var merckLibrary
    @Environment(DsmTopicLibrary.self) private var dsmLibrary
    @Environment(PdfBookLibrary.self) private var books
    @Environment(\.scenePhase) private var scenePhase

    @State private var selection: SidebarItem?
    @State private var searchManager: UniversalSearchManager? = nil
    /// Local storage for search text to handle the case when searchManager is not yet initialized.
    @State private var localSearchText = ""
    @State private var showingNewSection = false
    @State private var renameTarget: SectionEditTarget?
    @State private var deleteTarget: VaultSection?
    @State private var showingDeleteDialog = false
    @State private var showingResetAlert = false
    @State private var showingSettings = false
    /// Safari-style sidebar toggle: `.all` shows the menu column, `.detailOnly`
    /// hides it so the reference/documents get the full width (landscape
    /// iPhone and iPad).
    @State private var splitVisibility: NavigationSplitViewVisibility = .all
    /// Which column the collapsed (iPhone) split view shows. Driven by the
    /// search query so results appear without touching `selection`.
    @State private var compactColumn: NavigationSplitViewColumn = .sidebar
    /// The specific item chosen from universal search, opened by its target
    /// detail view (which clears it via `onEntryOpened`). Documents are
    /// resolved and pushed here, since the vault stack lives in RootView.
    @State private var pendingItem: PendingItem?
    /// The vault document stack. Value-based so a document chosen from
    /// universal search can be pushed programmatically.
    @State private var vaultPath: [VaultDocRef] = []

    /// The read-only reference tabs rendered in the detail column.
    enum ReferenceTab: CaseIterable, Hashable {
        case drugReference
        case clinicalCalculators
        case merckManual
        case dsmManual
        case books
        case labs
        case codeBlue
        case aiAssistant
    }

    /// Reference tabs the user has visited. Their views are built lazily on
    /// first visit and then *retained* (hidden) instead of torn down on tab
    /// switch, so each tab's `NavigationStack` and drill-down state survive
    /// (audit §8.1 — the old `switch` churn destroyed stacks on every change).
    @State private var visitedReferenceTabs: Set<ReferenceTab> = []
    /// The last document chosen from universal search. Fallback resolution
    /// for OS versions whose SDK can't map a URI back to a managed object.
    @State private var pendingDoc: VaultDoc?

    /// A specific item chosen from universal search, to be opened by its
    /// reference view when that view appears.
    enum PendingItem: Hashable {
        case drug(DrugEntry)
        case merck(MerckTopicEntry)
        case dsm(DsmTopicEntry)
        /// A bundled PDF reference book chosen from universal search.
        case book(PdfBookEntry)
        /// Persistent-ID URI of a vault document.
        case document(String)
    }

    enum SidebarItem: Hashable {
        case all
        case section(VaultSection)
        /// The read-only drug reference bundled with the app.
        case drugReference
        /// The read-only Merck Manual medical topics bundled with the app.
        case merckManual
        /// The read-only DSM-5-TR nursing reference bundled with the app.
        case dsmManual
        /// Bundled PDF reference books (sidebar entry appears only when the
        /// build actually ships a `Books/` resource).
        case books
        /// Bundled laboratory reference ranges (tables).
        case labs
        /// Results of the universal search.
        case searchResults
        /// Built-in resuscitation algorithms (ACLS + PALS).
        case codeBlue
        case clinicalCalculators
        /// Grounded AI assistant powered by the bundled MedGemma 2 model.
        case aiAssistant
    }

    /// Wrapper so a section can drive a sheet (`item:` requires Identifiable).
    struct SectionEditTarget: Identifiable {
        let id = UUID()
        let section: VaultSection
    }

    @State private var showingSaveFailure = false

    var body: some View {
        Group {
            if library.isReady {
                readyContent
            } else if let failure = library.storeLoadFailure {
                // The store could not be opened (even after the automatic
                // reset-and-retry). Show a recoverable error instead of an
                // empty vault that pretends to be ready (audit §5.1).
                ContentUnavailableView {
                    Label("Vault Unavailable", systemImage: "exclamationmark.triangle")
                } description: {
                    Text(failure.localizedDescription)
                        + Text("\nYour documents are safe on this device and in iCloud; this is a local open failure.")
                } actions: {
                    Button("Try Again") {
                        library.retryStoreLoad()
                    }
                }
            } else {
                loadingView
            }
        }
        .alert("Changes couldn’t be saved", isPresented: $showingSaveFailure) {
            Button("OK", role: .cancel) { }
        } message: {
            Text((library.lastSaveError?.localizedDescription ?? "An unknown error occurred.")
                + "\nYour changes are kept in memory and will be saved on the next successful save. Freeing up device space usually fixes this.")
        }
        .onChange(of: library.saveFailureCount) { _, count in
            // Alert once per failed save (audit §5.2).
            if count > 0 {
                showingSaveFailure = true
            }
        }
    }

    private var loadingView: some View {
        ProgressView("Loading Nurse Vault…")
            .scaleEffect(1.2)
            .padding()
    }

    #if DEBUG
    /// DEBUG deep-selection: launch with
    /// `-debugSelect <all|drugs|merck|dsm|books|labs>` to jump straight
    /// into a reference, `-debugSearch <text>` to fill the search field,
    /// `-debugSelectResult <text>` to also tap the first result, and
    /// `-hideSidebar` to pre-collapse the menu column —
    /// for headless layout verification on the simulator (no UI scripting).
    /// Inert in Release builds.
    private func maybeApplyDebugSelection() {
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-hideSidebar") {
            // Assign after the split view has appeared: a synchronous change in
            // onAppear gets overridden by the system's default visibility.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                splitVisibility = .detailOnly
            }
        }
        if let j = args.firstIndex(of: "-debugSearch"), j + 1 < args.count {
            // Delayed: the search manager is created in onAppear, and the
            // text must arrive after it exists to be picked up.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                localSearchText = args[j + 1]
            }
        }
        if args.contains("-debugTabChurn") {
            // Headless verification of the retained reference tabs (audit §8.1):
            // cycle through every tab twice and log the retained set, so a
            // rebuild-on-switch regression shows up as a non-growing set.
            let tabs: [(String, SidebarItem)] = [
                ("drugs", .drugReference),
                ("calc", .clinicalCalculators),
                ("merck", .merckManual),
                ("dsm", .dsmManual),
                ("labs", .labs),
                ("codeblue", .codeBlue)
            ]
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(500))
                for pass in 0..<2 {
                    for (name, item) in tabs {
                        selection = item
                        Self.log.debug("tab-churn pass \(pass): \(name) (built \(builtReferenceTabs.count) tabs)")
                        try? await Task.sleep(for: .milliseconds(700))
                    }
                }
                Self.log.debug("tab-churn done (built \(builtReferenceTabs.count) tabs, visited \(visitedReferenceTabs.count))")
            }
        }
        if let k = args.firstIndex(of: "-debugSelectResult"), k + 1 < args.count {
            // Search, then simulate tapping the first result once the
            // libraries have produced any — verifies the "open the specific
            // item" flow headlessly.
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                localSearchText = args[k + 1]
                for _ in 0..<60 {
                    if let first = searchManager?.results.first {
                        handleSearchResultSelection(first)
                        return
                    }
                    try? await Task.sleep(for: .milliseconds(500))
                }
            }
        }
            guard let i = args.firstIndex(of: "-debugSelect"), i + 1 < args.count else { return }
            switch args[i + 1] {
            case "all": selection = .all
            case "drugs": selection = .drugReference
            case "merck": selection = .merckManual
            case "dsm": selection = .dsmManual
            case "books": selection = .books
            case "labs": selection = .labs
            case "codeblue": selection = .codeBlue
            case "clinicalcalculators": selection = .clinicalCalculators
            default: break
            }
    }
    #endif

    private var readyContent: some View {
        NavigationSplitView(
            columnVisibility: $splitVisibility,
            preferredCompactColumn: $compactColumn
        ) {
            #if os(iOS)
            // The search field is pinned above the sidebar list. The system
            // `.searchable` field, in the new design, floats in a Liquid
            // Glass container at the *bottom* of the sidebar, where it covers
            // the rows (list text shows through the glass). A pinned field
            // also pairs with the results screen's own field, so typing
            // continues where the keyboard is once results take over.
            VStack(spacing: 10) {
                VaultSearchField(text: $localSearchText)
                sidebarList
            }
            #else
            sidebarList
                .searchable(text: $localSearchText)
            #endif
        } detail: {
            // Two-column split (Safari-style): the reference and vault views
            // own their navigation, so they fill the whole detail column.
            // The old third column was a dead "Select a Document" placeholder
            // that wasted half the screen in landscape.
            if let sm = searchManager, localSearchText.count >= 2 {
            NavigationStack {
                UniversalSearchResultsView(
                    searchText: $localSearchText,
                    results: sm.results,
                    isLoadingLibraries: sm.isLoadingLibraries
                ) { result in
                    handleSearchResultSelection(result)
                }
            }
            } else if activeReferenceTab == nil {
                NavigationStack(path: $vaultPath) {
                    VaultListView(container: currentContainer)
                }
                .navigationDestination(for: VaultDocRef.self) { ref in
                    let doc = library.doc(withPersistentURI: ref.uri)
                        ?? (pendingDoc?.objectID.uriRepresentation().absoluteString == ref.uri
                            ? pendingDoc : nil)
                    if let doc {
                        DocDetailView(doc: doc)
                    } else {
                        ContentUnavailableView(
                            "Document Not Found",
                            systemImage: "doc.questionmark",
                            description: Text("This document may have been deleted.")
                        )
                    }
                }
            } else {
                // Reference tabs are retained in this `ZStack`: every visited
                // tab stays built, with the unselected ones hidden, so their
                // stacks and state survive selection changes (audit §8.1).
                ZStack {
                    ForEach(builtReferenceTabs, id: \.self) { tab in
                        referenceView(for: tab)
                            .zIndex(tab == activeReferenceTab ? 1 : 0)
                            .opacity(tab == activeReferenceTab ? 1 : 0)
                            .allowsHitTesting(tab == activeReferenceTab)
                            .accessibilityHidden(tab != activeReferenceTab)
                    }
                }
            }
        }
        .sheet(isPresented: $showingSettings) {
            VaultSettingsView()
        }
        .sheet(isPresented: $showingNewSection) {
            NewSectionView()
        }
        .sheet(item: $renameTarget) { target in
            RenameSectionView(section: target.section)
        }
        .confirmationDialog(
            "Delete “\(deleteTarget?.name ?? "")”?",
            isPresented: $showingDeleteDialog,
            titleVisibility: .visible
        ) {
            Button("Delete Section and Documents", role: .destructive) {
                if let target = deleteTarget {
                    // Drop the selection first: it holds the section object
                    // about to be deleted, and touching a deleted managed
                    // object (e.g. for the list title) would fault.
                    if selection == .section(target) {
                        selection = .all
                    }
                    library.deleteSection(target)
                }
                deleteTarget = nil
                showingDeleteDialog = false
            }
            Button("Cancel", role: .cancel) {
                deleteTarget = nil
                showingDeleteDialog = false
            }
        } message: {
            Text("This also deletes everything stored in the section.")
        }
        .navigationSplitViewStyle(.balanced)
        #if os(macOS)
        .navigationSplitViewColumnWidth(min: 200, ideal: 240, max: 320)
        #endif
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                // Coalesced: returns to the foreground within `maxAge` of the
                // last full reload (a launch, a save, a sync import) are no-ops
                // instead of each re-fetching the vault and rewriting the App
                // Group summary (audit §5.2).
                Self.log.debug("Scene phase became active — reloading library if stale")
                Task { await library.reloadIfStale(maxAge: 60) }
            }
        }
        .onChange(of: library.storeWasReset) { _, reset in
            if reset {
                showingResetAlert = true
            }
        }
        .alert("Vault Storage Was Reset", isPresented: $showingResetAlert) {
            Button("OK") { }
        } message: {
            Text(
                "The 2.0 version added folders, and its new storage format can't open the previous vault. "
                + "Your vault was re-created, so documents from the earlier alpha build didn't carry over."
            )
        }
        .onAppear {
            #if DEBUG
            maybeApplyDebugSelection()
            #endif
            // Initialize search manager with the bundled reference libraries.
            // Adding a new manual means adding its library instance here (and
            // its tab/view wiring) — nothing else in the search path changes.
            if searchManager == nil {
                searchManager = UniversalSearchManager(
                    library: library,
                    references: [drugLibrary, merckLibrary, dsmLibrary, books]
                )
            }
        }
        .onChange(of: searchManager?.isLoadingLibraries ?? false) { _, isLoading in
            // When the last reference library finishes loading, re-run the
            // current query so its hits appear. `rerun()` replaces the old
            // triple clear-and-restore-text hack that blanked results
            // mid-flight and raced the text sync (audit §8.3).
            guard !isLoading, let searchManager, !localSearchText.isEmpty else { return }
            searchManager.rerun()
        }
        .onChange(of: localSearchText) { _, newText in
            // Sync local search text with search manager when available
            if let sm = searchManager {
                sm.searchText = newText
            }
            // From 2 characters on, prefer the detail column on iPhone so the
            // results render. `selection` is deliberately left alone: flipping
            // it to .searchResults used to yank the user to the results screen
            // after just two keystrokes, cutting off their typing.
            if newText.count >= 2 {
                compactColumn = .detail
            } else {
                compactColumn = selection == nil ? .sidebar : .detail
            }
        }
        .onChange(of: selection) { _, _ in
            // Choosing a section (or a search result) supersedes the query.
            Self.log.debug("Sidebar selection changed")
            localSearchText = ""
            if let tab = activeReferenceTab {
                visitedReferenceTabs.insert(tab)
            }
        }
        .onChange(of: pendingItem) { _, item in
            // Items whose navigation stack lives in RootView are pushed here.
            // (Documents are Core Data objects, so only a URI reference
            // travels; the destination resolves it.)
            guard let item else { return }
            switch item {
            case .document(let uri):
                pendingItem = nil
                vaultPath.append(VaultDocRef(uri: uri))
            default:
                break
            }
        }
        .onChange(of: searchManager?.searchText) { _, newText in
            // Sync back from search manager to local state (for clearing)
            guard let newText else { return }
            if localSearchText != newText {
                localSearchText = newText
            }
        }
    }

    /// The sidebar list of vault sections and bundled references.
    private var sidebarList: some View {
        // Section document counts computed once per render in a single pass —
        // the old per-row `docs(in:).count` ran a filter *and* a localized
        // sort for every visible row (audit §7.5).
        let sectionCounts = library.documentCountPerSection()
        return List(selection: $selection) {
            Label("All Documents", systemImage: "books.vertical")
                .tag(SidebarItem.all)

            Label("Drug Reference", systemImage: "cross.case")
                .badge(drugLibrary.entries.count)
                .tag(SidebarItem.drugReference)

            Label("Clinical Calculators", systemImage: "calculator.fill")
                .badge(ClinicalCalculatorCatalog.shared.calculators.count)
                .tag(SidebarItem.clinicalCalculators)

            Label("Merck Manual", systemImage: "book")
                .badge(merckLibrary.entries.count)
                .tag(SidebarItem.merckManual)

            Label("DSM-5-TR", systemImage: "book.fill")
                .badge(dsmLibrary.entries.count)
                .tag(SidebarItem.dsmManual)

            // Books stay invisible until the build ships them: the row appears
            // automatically once `Books/` data (or books_index.json) is bundled.
            if !books.entries.isEmpty {
                Label("Books", systemImage: "book.closed")
                    .badge(books.entries.count)
                    .tag(SidebarItem.books)
            }

            Label("Labs", systemImage: "testtube.2")
                .tag(SidebarItem.labs)

            Label("Code Blue", systemImage: "cross.vial")
                .tag(SidebarItem.codeBlue)

            Label("AI Assistant", systemImage: "brain.head.profile")
                .tag(SidebarItem.aiAssistant)

            ForEach(library.sections, id: \.self) { section in
                Label(section.name ?? "Untitled", systemImage: section.icon ?? "folder")
                    .badge(sectionCounts[section.objectID] ?? 0)
                    .tag(SidebarItem.section(section))
                    .contextMenu {
                        Button("Rename…") {
                            renameTarget = SectionEditTarget(section: section)
                        }
                        Divider()
                        Button("Delete", role: .destructive) {
                            deleteTarget = section
                            showingDeleteDialog = true
                        }
                    }
            }
            .onMove { library.moveSections(from: $0, to: $1) }
        }
        .navigationTitle("Nurse Vault")
        #if os(iOS)
        // Keep the menu a bounded slice of landscape width so the reference
        // column (and the Safari-style toggle) behave like Safari's.
        .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 320)
        #endif
        .toolbar {
            // Safari-style sidebar toggle: hide the menu for full-width content.
            #if os(iOS)
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    splitVisibility = splitVisibility == .detailOnly ? .all : .detailOnly
                } label: {
                    Image(systemName: "sidebar.leading")
                }
                .accessibilityLabel("Toggle menu")
            }
            #endif
            #if os(iOS)
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
            }
            #endif
            #if os(macOS)
            ToolbarItem(placement: .navigation) {
                Button {
                    splitVisibility = splitVisibility == .detailOnly ? .all : .detailOnly
                } label: {
                    Image(systemName: "sidebar.leading")
                }
                .keyboardShortcut("0", modifiers: .command)
            }
            #endif
            #if os(macOS)
            ToolbarItem(placement: .navigation) {
                Button {
                    showingSettings = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel("Settings")
                .keyboardShortcut(",", modifiers: .command)
            }
            #endif
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingNewSection = true
                } label: {
                    Label("New Section", systemImage: "folder.badge.plus")
                }
                #if os(macOS)
                .keyboardShortcut("N", modifiers: .command)
                #endif
            }
        }
    }

    private func handleSearchResultSelection(_ result: SearchResult) {
        // Open the *specific* item chosen, not just its category root.
        switch result {
        case .drug(let entry):
            selection = .drugReference
            pendingItem = .drug(entry)
        case .topic(let entry):
            selection = .merckManual
            pendingItem = .merck(entry)
        case .dsmTopic(let entry):
            selection = .dsmManual
            pendingItem = .dsm(entry)
        case .book(let entry):
            selection = .books
            pendingItem = .book(entry)
        case .document(let doc):
            if let section = doc.section {
                selection = .section(section)
            } else {
                selection = .all
            }
            // Keep the object itself: on OS versions whose SDK can't map a
            // URI back to a managed-object ID, it's the only way to resolve.
            pendingDoc = doc
            pendingItem = .document(doc.objectID.uriRepresentation().absoluteString)
        }
        // Dismiss search UI so the detail view switches to the selected content
        localSearchText = ""
    }

    /// The reference tab matching the current sidebar selection, if any.
    private var activeReferenceTab: ReferenceTab? {
        switch selection {
        case .drugReference:
            return .drugReference
        case .clinicalCalculators:
            return .clinicalCalculators
        case .merckManual:
            return .merckManual
        case .dsmManual:
            return .dsmManual
        case .books:
            return .books
        case .labs:
            return .labs
        case .codeBlue:
            return .codeBlue
        case .aiAssistant:
            return .aiAssistant
        case .all, .section(_), .searchResults, .none:
            return nil
        }
    }

    /// The reference tabs currently built: every visited tab plus the active
    /// one, in a fixed order so `ForEach` identities are stable across renders
    /// (a `Set` iterates in undefined order; `allCases` doesn't).
    private var builtReferenceTabs: [ReferenceTab] {
        var tabs = visitedReferenceTabs
        if let active = activeReferenceTab {
            tabs.insert(active)
        }
        return ReferenceTab.allCases.filter { tabs.contains($0) }
    }

    /// The retained view for one reference tab. A tab only receives its
    /// pending search entry while it is the selected one; retained (hidden)
    /// tabs receive `nil` so a stale entry can't be consumed off-screen.
    @ViewBuilder
    private func referenceView(for tab: ReferenceTab) -> some View {
        switch tab {
        case .drugReference:
            DrugReferenceView(
                initialEntry: tab == activeReferenceTab ? pendingDrug : nil,
                onEntryOpened: { pendingItem = nil }
            )
        case .merckManual:
            MerckManualView(
                initialEntry: tab == activeReferenceTab ? pendingTopic : nil,
                onEntryOpened: { pendingItem = nil }
            )
        case .dsmManual:
            DsmManualView(
                initialEntry: tab == activeReferenceTab ? pendingDsmTopic : nil,
                onEntryOpened: { pendingItem = nil }
            )
        case .books:
            PdfBookLibraryView(
                initialEntry: tab == activeReferenceTab ? pendingBook : nil,
                onEntryOpened: { pendingItem = nil }
            )
        case .labs:
            LabsView()
        case .codeBlue:
            CodeBlueView()
        case .clinicalCalculators:
            ClinicalCalculatorListView()
        case .aiAssistant:
            AIAssistantView()
        }
    }

    private var pendingDrug: DrugEntry? {
        guard case .drug(let entry) = pendingItem else { return nil }
        return entry
    }

    private var pendingTopic: MerckTopicEntry? {
        guard case .merck(let entry) = pendingItem else { return nil }
        return entry
    }

    private var pendingDsmTopic: DsmTopicEntry? {
        guard case .dsm(let entry) = pendingItem else { return nil }
        return entry
    }

    private var pendingBook: PdfBookEntry? {
        guard case .book(let entry) = pendingItem else { return nil }
        return entry
    }

    private var currentContainer: VaultContainer? {
        return containerFromSelection()
    }

    private func containerFromSelection() -> VaultContainer? {
        switch selection {
        case .none:
            return nil
        case .section(let section):
            return .section(section)
        default:
            return nil
        }
    }
}

// MARK: - Section management

struct NewSectionView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var icon = "folder"

    private let iconChoices = [
        "folder", "cross.vial", "testtube.2", "pills", "syringe",
        "stethoscope", "heart.text.square", "bandage", "book",
        "clock", "bolt", "questionmark.circle"
    ]

    var body: some View {
        NavigationStack {
            Form {
                TextField("Section name", text: $name)
                Picker("Icon", selection: $icon) {
                    ForEach(iconChoices, id: \.self) { symbol in
                        Image(systemName: symbol).tag(symbol)
                    }
                }
                Button("Create Section") {
                    let trimmed = name.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    library.addSection(name: trimmed, icon: icon)
                    dismiss()
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .navigationTitle("New Section")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(width: 400, height: 260)
            #endif
        }
    }
}

// MARK: - Section management sheets

struct RenameSectionView: View {
    @Environment(Library.self) private var library
    @Environment(\.dismiss) private var dismiss

    let section: VaultSection
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Section name", text: $name)
            }
            .navigationTitle("Rename Section")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        library.renameSection(section, to: trimmed)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .onAppear {
                name = section.name ?? ""
            }
            #if os(macOS)
            .formStyle(.grouped)
            .frame(width: 400, height: 180)
            #endif
        }
    }
}

// MARK: - AI Assistant (MedGemma 2)

/// Full-screen grounded Q&A assistant. Unlike `AskAboutDrugSheet` (scoped to a
/// single monograph), this tab answers questions across the *entire* bundled
/// reference library: 2,556 drug monographs, Merck Manual topics, DSM-5-TR
/// entries, lab reference ranges, and PDF books (when a build ships them).
/// The model is fetched once on demand from this
/// repo's GitHub Releases (SHA-256 verified) unless a build bundles it inline.
struct AIAssistantView: View {
    @Environment(DrugLibrary.self) private var drugs
    @Environment(MerckTopicLibrary.self) private var merckLibrary
    @Environment(DsmTopicLibrary.self) private var dsmLibrary
    @Environment(PdfBookLibrary.self) private var books
    @ObservationIgnored private let controller = AssistantController.shared

    @State private var items: [AssistantChatItem] = []
    @State private var input = ""
    @State private var isBusy = false
    @State private var errorMessage: String?

    var body: some View {
        VStack(spacing: 0) {
            switch controller.modelState {
            case .notDownloaded, .loading, .failed:
                modelSetupPanel
            case .loaded:
                chatPanel
            }
        }
        .navigationTitle("AI Assistant")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
        .task(id: controller.modelState) {
            // Auto-load on first appearance when a model file is available
            // (bundled copy or a previous verified download).
            if case .notDownloaded = controller.modelState, ModelDownloader.resolvedModelURL() != nil {
                _ = try? await controller.ensureModelLoaded()
            }
        }
    }

    // MARK: Model setup

    private var modelSetupPanel: some View {
        VStack(spacing: 16) {
            switch controller.modelState {
            case .notDownloaded:
                modelDownloadSection
            case .loading:
                ContentUnavailableView(
                    "Loading AI Model…",
                    systemImage: "brain.head.profile",
                    description: Text("Preparing the ~3.3 GB model for private, on-device answers.")
                )
            case .loaded:
                EmptyView()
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

            disclaimer
        }
        .padding()
    }

    /// Shown when no model file is available: offers the one-time, verified
    /// download and reflects its progress. `controller.downloader` is
    /// @Observable, so this panel updates as bytes arrive.
    @ViewBuilder
    private var modelDownloadSection: some View {
        VStack(spacing: 12) {
            ContentUnavailableView(
                "AI Model Not Downloaded",
                systemImage: "arrow.down.circle",
                description: Text("Fetch the on-device model once (~3.3 GB). Answers stay private — inference runs entirely on this device.")
            )
            switch controller.downloader.state {
            case .idle:
                Button("Download Model (~3.3 GB)") { controller.startModelDownload() }
                    .buttonStyle(.borderedProminent)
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

    // MARK: Chat

    private var chatPanel: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 12) {
                        if items.isEmpty {
                            ContentUnavailableView(
                                "Ask about any drug, condition, or lab value",
                                systemImage: "sparkles",
                                description: Text("Questions are answered only from the bundled nursing references, with sources shown.")
                            )
                        }
                        ForEach(items) { item in
                            messageRow(item).id(item.id)
                        }
                    }
                    .padding()
                }
                .onChange(of: items.count) { _, _ in
                    if let last = items.last { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }

            if let errorMessage {
                Text(errorMessage).font(.caption).foregroundStyle(.red).padding(.horizontal)
            }

            Divider()
            HStack {
                TextField("e.g. max dose of digoxin in renal impairment?", text: $input, axis: .vertical)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit(send)
                Button("Ask") { send() }
                    .disabled(isBusy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding()
            disclaimer
        }
    }

    private var disclaimer: some View {
        Text("Experimental on-device AI. Answers are grounded in the bundled references; when nothing matches, the model answers from general knowledge and says so. Verify doses and guidance against the full reference and facility protocol.")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal)
            .padding(.bottom, 6)
    }

    @ViewBuilder
    private func messageRow(_ item: AssistantChatItem) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(item.role == .user ? "You" : "Assistant")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            if item.role == .assistant && item.text.isEmpty && item.isThinking {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Thinking…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            } else {
                Text(item.text)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(10)
                    .background(item.role == .user ? Color.accentColor.opacity(0.15) : Color.gray.opacity(0.12),
                                in: RoundedRectangle(cornerRadius: 10))
            }
            if item.role == .assistant {
                if item.isUngrounded {
                    Label("Answered from general knowledge — not the app's references. Verify independently.",
                          systemImage: "exclamationmark.bubble")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                }
                if let tps = item.tokensPerSecond, tps > 0 {
                    Text(String(format: "⚡ %.1f tok/s · %d tokens", tps, item.tokenCount ?? 0))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
            if let excerpts = item.excerpts, !excerpts.isEmpty {
                sourcesDisclosure(excerpts)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func sourcesDisclosure(_ excerpts: [RetrievedExcerpt]) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(excerpts.enumerated()), id: \.offset) { index, excerpt in
                    VStack(alignment: .leading, spacing: 2) {
                        Text("[\(RetrievedExcerpt.label(for: index))] \(excerpt.documentTitle)"
                             + (excerpt.sectionTitle.map { " — \($0)" } ?? ""))
                            .font(.caption.bold())
                        Text(excerpt.text)
                            .font(.caption)
                            .textSelection(.enabled)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 4)
        } label: {
            Label("Sources (\(excerpts.count))", systemImage: "text.book.closed")
                .font(.caption)
        }
    }

    // MARK: Actions

    private func send() {
        let question = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isBusy else { return }
        input = ""
        errorMessage = nil
        items.append(AssistantChatItem(role: .user, text: question))

        isBusy = true
        Task {
            defer { isBusy = false }
            do {
                // 1. Retrieve + assemble the prompt across the *entire*
                //    library (not just one monograph). When nothing relevant
                //    is found, the result is an ungrounded prompt: the model
                //    answers from general knowledge and states that it did so.
                let provider = LibraryWideProvider(library: drugs, merck: merckLibrary, dsm: dsmLibrary, books: books)
                var service = GroundingService(provider: provider)
                service.disableThinking = controller.disableThinkingForCurrentModel
                let prompt = await service.groundedPrompt(for: question)

                // 2. Attach sources (when any) up front so they render while
                //    streaming; the thinking indicator shows until first token.
                items.append(AssistantChatItem(
                    role: .assistant, text: "", excerpts: prompt.excerpts,
                    isThinking: true, isUngrounded: prompt.isUngrounded))
                let assistantIndex = items.count - 1

                // 3. Stream the answer.
                var streamed = ""
                var sinceFlush = 0
                var firstToken = true
                for try await event in await controller.engine.generate(
                    messages: [
                        ChatMessage(role: "system", content: prompt.systemPrompt),
                        ChatMessage(role: "user", content: prompt.userPrompt)
                    ],
                    maxTokens: GroundingSampling.maxTokens,
                    temperature: GroundingSampling.temperature
                ) {
                    switch event {
                    case .token(let piece):
                        if firstToken {
                            updateAssistant(at: assistantIndex, thinking: false)
                            firstToken = false
                        }
                        streamed += piece
                        sinceFlush += 1
                        if sinceFlush >= 6 {
                            updateAssistant(at: assistantIndex, text: streamed)
                            sinceFlush = 0
                        }
                    case .metrics(let metrics):
                        updateAssistant(
                            at: assistantIndex,
                            tokPerSec: metrics.decodeTokPerSec,
                            tokenCount: metrics.generatedTokens)
                    }
                }
                updateAssistant(at: assistantIndex, text: streamed)
            } catch {
                errorMessage = "Generation failed: \(error.localizedDescription)"
            }
        }
    }

    private func updateAssistant(
        at index: Int,
        text: String? = nil,
        thinking: Bool? = nil,
        tokPerSec: Double? = nil,
        tokenCount: Int? = nil
    ) {
        guard items.indices.contains(index) else { return }
        if let text { items[index].text = text }
        if let thinking { items[index].isThinking = thinking }
        if let tokPerSec { items[index].tokensPerSecond = tokPerSec }
        if let tokenCount { items[index].tokenCount = tokenCount }
    }
}

// MARK: - Library-wide provider

/// Bridges every bundled reference source into the grounding layer: drug
/// monographs, Merck topics, DSM-5-TR entries, lab reference ranges, and PDF
/// books become candidate documents, and `SectionRanker` picks the best
/// sections across all of them.
/// This is the provider for the library-wide AI Assistant tab (as opposed to
/// `DrugMonographProvider`, which is scoped to one drug).
@MainActor
final class LibraryWideProvider: ReferenceProviding {
    private let drugLibrary: DrugLibrary
    private let merckLibrary: MerckTopicLibrary?
    private let dsmLibrary: DsmTopicLibrary?
    private let bookLibrary: PdfBookLibrary?

    init(
        library: DrugLibrary,
        merck: MerckTopicLibrary? = nil,
        dsm: DsmTopicLibrary? = nil,
        books: PdfBookLibrary? = nil
    ) {
        self.drugLibrary = library
        self.merckLibrary = merck
        self.dsmLibrary = dsm
        self.bookLibrary = books
    }

    func candidateDocuments(for query: String, limit: Int) async -> [ReferenceDocument] {
        // Search every source in parallel, then merge.
        async let drugDocs = searchDrugs(query: query, limit: limit)
        async let merckDocs = searchMerck(query: query, limit: limit / 2)
        async let dsmDocs = searchDSM(query: query, limit: limit / 2)
        async let bookDocs = searchBooks(query: query, limit: limit / 2)
        // Labs are in-memory code, not files — no I/O to overlap, so this
        // runs synchronously alongside the async library searches.
        let labDocs = searchLabs(query: query, limit: limit / 2)

        let (drugs, merck, dsm, bookList) = await (drugDocs, merckDocs, dsmDocs, bookDocs)

        // Round-robin interleave so no source starves the others. The old
        // drugs-first + `prefix(limit)` cut silently dropped *every* Merck/DSM
        // candidate whenever six drug hits existed (audit 2026-12-09 F2) —
        // the pool is deliberately larger than `limit` now: SectionRanker is
        // the relevance oracle and picks the final excerpts from all of it.
        let sources = [drugs, merck, dsm, bookList, labDocs]
        var pool: [ReferenceDocument] = []
        var next = [Int](repeating: 0, count: sources.count)
        let poolLimit = limit * 2
        while pool.count < poolLimit {
            var addedThisRound = false
            for index in sources.indices where next[index] < sources[index].count {
                pool.append(sources[index][next[index]])
                next[index] += 1
                addedThisRound = true
                if pool.count >= poolLimit { break }
            }
            if !addedThisRound { break }
        }
        return pool
    }

    private func searchDrugs(query: String, limit: Int) async -> [ReferenceDocument] {
        // Fast path: token-level name index (audit A-2) — no file I/O.
        // "digoxin toxicity protocol" now surfaces the digoxin monograph
        // instead of falling through to the full-corpus scan.
        let named = drugLibrary.rankedNameHits(for: query, limit: limit)
        if !named.isEmpty {
            return await buildDrugDocuments(from: named, limit: limit)
        }
        let contentHits = await drugLibrary.contentHits(for: query)
        return await buildDrugDocuments(from: contentHits, limit: limit)
    }

    private func buildDrugDocuments(from hits: [DrugSearchHit], limit: Int) async -> [ReferenceDocument] {
        var documents: [ReferenceDocument] = []
        for hit in hits.prefix(limit) {
            guard hit.entry.hasInfo,
                  let parsed = await drugLibrary.detailedContent(for: hit.entry) else { continue }

            var sections: [ReferenceSection] = []
            if !parsed.summary.isEmpty {
                let text = parsed.summary.map { "\($0.key): \($0.value)" }.joined(separator: "\n")
                sections.append(ReferenceSection(title: "Nursing Quick-Reference Summary", text: text))
            }
            for section in parsed.sections {
                sections.append(ReferenceSection(title: section.title, text: section.content))
            }
            guard !sections.isEmpty else { continue }

            documents.append(ReferenceDocument(
                id: hit.entry.folderName,
                title: hit.entry.drugName,
                alternateNames: [hit.entry.folderName] + hit.entry.brandNames,
                sections: sections
            ))
        }
        return documents
    }

    private func searchMerck(query: String, limit: Int) async -> [ReferenceDocument] {
        guard let merck = merckLibrary else { return [] }
        let hits = await merck.contentHits(for: query)
        var documents: [ReferenceDocument] = []
        for hit in hits.prefix(limit) {
            guard let text = await merck.fullText(for: hit.entry) else { continue }
            // Merck topics are single-section files; treat the full text as one section.
            let sections = [ReferenceSection(title: hit.entry.displayName, text: text)]
            documents.append(ReferenceDocument(
                id: hit.entry.id,
                title: hit.entry.displayName,
                alternateNames: [hit.entry.title, hit.entry.specialty],
                sections: sections
            ))
        }
        return documents
    }

    private func searchDSM(query: String, limit: Int) async -> [ReferenceDocument] {
        guard let dsm = dsmLibrary else { return [] }
        let hits = await dsm.contentHits(for: query)
        var documents: [ReferenceDocument] = []
        for hit in hits.prefix(limit) {
            guard let text = await dsm.fullText(for: hit.entry) else { continue }
            let sections = [ReferenceSection(title: hit.entry.displayName, text: text)]
            documents.append(ReferenceDocument(
                id: hit.entry.id,
                title: hit.entry.displayName,
                alternateNames: [hit.entry.title, hit.entry.code],
                sections: sections
            ))
        }
        return documents
    }

    private func searchLabs(query: String, limit: Int) -> [ReferenceDocument] {
        // In-memory tables — no I/O, no scan (audit F12/C-14). The lexical
        // pre-filter keeps only the tables whose *name surface* (test names,
        // TDM drug names, panel abbreviations) has a hook in the question, so
        // non-lab questions contribute nothing to the pool and lab questions
        // arrive pre-targeted: "normal range for potassium" → the electrolytes
        // row, "vancomycin trough level" → the TDM table. See LabGrounding.
        LabGrounding.documents(from: LabReferences.all, matching: query, limit: max(2, limit))
    }

    private func searchBooks(query: String, limit: Int) async -> [ReferenceDocument] {
        guard let bookLibrary else { return [] }
        // The book provider is page-aware: it returns one document per book
        // whose *matching pages* became ranked sections (see
        // `PdfBookReferenceProvider`). Title-only matches contribute nothing —
        // an honest ungrounded fallback beats title-page padding.
        let provider = PdfBookReferenceProvider(library: bookLibrary)
        return await provider.candidateDocuments(for: query, limit: max(2, limit))
    }
}
