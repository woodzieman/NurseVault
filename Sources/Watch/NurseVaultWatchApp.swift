import SwiftUI
import NurseVaultCore

@main
struct NurseVaultWatchApp: App {
    @State private var library = Library()

    var body: some Scene {
        WindowGroup {
            WatchHomeView()
                .environment(library)
                // The Siri→UI route bus (workstream 3): watch intents enqueue
                // here; WatchHomeView consumes and presents.
                .environment(WatchRouter.shared)
                .onAppear {
                    // On watchOS, Core Data store is separate and always empty.
                    // We rely on the JSON summary written by the main app.
                    // Try loading it immediately; if not available yet, show
                    // a helpful message rather than an empty list.
                    Task { await library.reload() }
                }
        }
    }
}

// MARK: - Home: the sections

/// A non-document destination for the watch home screen.
enum WatchHomeDestination: Hashable {
    case search
    case drugReference
    case merckReference
    case dsmReference
    case labs
    case calculators
}

#if DEBUG
/// DEBUG-only deep-jump target for a reference entry's detail view (see
/// `WatchHomeView.maybeStartDebugJump`). Lets the detail screen be verified
/// headlessly on the watch simulator.
struct DebugDetailTarget {
    let reference: WatchReference
    let entry: WatchReferenceEntry
}
#endif

/// A consumed Siri/Shortcuts route (workstream 3): the detail view for the
/// requested destination, presented over home in a full-screen cover with a
/// dismiss affordance back. The drug case carries the loaded `WatchReference`
/// store so the detail view can resolve continuations and entry content.
private enum IntentRoute: Identifiable {
    case drug(WatchReference, WatchReferenceEntry)
    case calculator(WatchCalculatorSpec)

    var id: String {
        switch self {
        case .drug(_, let entry): return "drug-\(entry.id)"
        case .calculator(let spec): return "calculator-\(spec.id)"
        }
    }
}

struct WatchHomeView: View {
    @Environment(Library.self) private var library
    @Environment(WatchRouter.self) private var router

    /// The pending Siri/Shortcuts route, if one arrived (nil = show home).
    @State private var intentRoute: IntentRoute?
    /// True while a user-tapped Refresh reload is in flight, so the row
    /// shows progress instead of silently doing nothing.
    @State private var isRefreshing = false
    /// Navigation path for the home list; widget buttons push onto it
    /// via `consumeRouteIfNeeded` (App Group marker → router → path).
    @State private var path: [WatchHomeDestination] = []

    var body: some View {
        homeContent
            .onChange(of: router.routeID) { _, _ in consumeRouteIfNeeded() }
            .fullScreenCover(item: $intentRoute) { route in
                NavigationStack {
                    switch route {
                    case .drug(let reference, let entry):
                        WatchReferenceDetailView(reference: reference, entry: entry)
                    case .calculator(let spec):
                        WatchCalculatorDetailView(spec: spec)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            intentRoute = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                        }
                        .accessibilityLabel("Close")
                    }
                }
            }
    }

    @ViewBuilder
    private var homeContent: some View {
        #if DEBUG
        if let target = debugTarget {
            NavigationStack {
                WatchReferenceDetailView(reference: target.reference, entry: target.entry)
            }
        } else {
            normalHome
                .onAppear {
                    maybeStartDebugJump()
                    maybeStartTestRoute()
                    consumeRouteIfNeeded()
                }
        }
        #else
        normalHome
            .onAppear(perform: consumeRouteIfNeeded)
        #endif
    }

    /// Consume any pending Siri/Shortcuts route. Called on appear (a route can
    /// be enqueued during cold launch, before this view exists) and on every
    /// `routeID` change (warm launch). The router clears each payload on
    /// consume, so repeated calls are harmless.
    private func consumeRouteIfNeeded() {
        if let entryID = router.consumeDrugEntryID() {
            Task { @MainActor in
                // The proven DEBUG-jump load-index-and-wait pattern: the index
                // is bundled, so this is local and fast; the 15 s cap is a
                // safety net, not a wait users feel.
                let store = WatchReference(.drugs)
                store.loadIfNeeded()
                for _ in 0..<75 {
                    if !store.isLoading { break }
                    try? await Task.sleep(for: .milliseconds(200))
                }
                guard let entry = store.entries.first(where: { $0.id == entryID }) else {
                    #if DEBUG
                    NSLog("NurseVault (watch): drug route id \(entryID) not in index (\(store.entries.count) entries)")
                    #endif
                    return
                }
                intentRoute = .drug(store, entry)
            }
        }
        if let specID = router.consumeCalculatorSpecID() {
            guard let spec = WatchCalculatorCatalog.all.first(where: { $0.id == specID }) else {
                #if DEBUG
                NSLog("NurseVault (watch): calculator route '\(specID)' not in catalog")
                #endif
                return
            }
            intentRoute = .calculator(spec)
        }
        // Section intent (voice/Shortcuts): push the matching home
        // destination onto the navigation path.
        if let sectionID = router.consumeSectionID() {
            switch sectionID {
            case "drugReference": path.append(.drugReference)
            case "calculators": path.append(.calculators)
            default:
                #if DEBUG
                NSLog("NurseVault (watch): unknown widget section '\(sectionID)'")
                #endif
            }
        }
    }

    /// The normal watch home: sync status + reference destinations.
    private var normalHome: some View {
        NavigationStack(path: $path) {
            List {
                // Sync status indicator
                Section {
                    HStack {
                        Image(systemName: library.syncState == .synced ? "icloud.checkmark" :
                              library.syncState == .offline ? "icloud.slash" :
                              "icloud")
                            .accessibilityHidden(true)
                            .foregroundStyle(library.syncState == .synced ? .green :
                                           library.syncState == .offline ? .orange : .blue)
                        Text(syncStatusText)
                    }
                }

                Button(action: {
                    guard !isRefreshing else { return }
                    Task {
                        isRefreshing = true
                        defer { isRefreshing = false }
                        await library.reload()
                    }
                }) {
                    HStack(spacing: 6) {
                        if isRefreshing {
                            ProgressView()
                                .controlSize(.mini)
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text(isRefreshing ? "Refreshing…" : "Refresh")
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(isRefreshing)
                .accessibilityLabel(isRefreshing ? "Refreshing" : "Refresh")

                NavigationLink(value: WatchHomeDestination.search) {
                    Label("Search", systemImage: "magnifyingglass")
                }

                NavigationLink(value: WatchHomeDestination.drugReference) {
                    Label("Drug Reference", systemImage: "pills")
                }

                NavigationLink(value: WatchHomeDestination.merckReference) {
                    Label("Merck Manual", systemImage: "book")
                }

                NavigationLink(value: WatchHomeDestination.dsmReference) {
                    Label("DSM-5-TR", systemImage: "book.fill")
                }

                NavigationLink(value: WatchHomeDestination.labs) {
                    Label("Lab Reference", systemImage: "testtube.2")
                }

                NavigationLink(value: WatchHomeDestination.calculators) {
                    Label("Calculators", systemImage: "sum")
                }

                if !library.watchSections.isEmpty {
                    ForEach(library.watchSections) { watchSection in
                        NavigationLink(value: watchSection) {
                            Label(watchSection.name ?? "Untitled", systemImage: watchSection.icon ?? "folder")
                        }
                    }
                } else {
                    Section {
                        Text("No sections yet. Add documents on your iPhone or Mac.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Nurse Vault")
            .navigationDestination(for: WatchSection.self) { watchSection in
                WatchDocListView(watchSection: watchSection)
            }
            .navigationDestination(for: WatchHomeDestination.self) { destination in
                switch destination {
                case .search:
                    WatchSearchView()
                case .drugReference:
                    WatchDrugReferenceView()
                case .merckReference:
                    WatchMerckReferenceView()
                case .dsmReference:
                    WatchDsmReferenceView()
                case .labs:
                    WatchLabsView()
                case .calculators:
                    WatchCalculatorListView()
                        // Nested destination: specs are Hashable by id, so the
                        // detail pushes within the calculators stack.
                        .navigationDestination(for: WatchCalculatorSpec.self) { spec in
                            WatchCalculatorDetailView(spec: spec)
                        }
                }
            }
        }
    }

    #if DEBUG
    @State private var debugTarget: DebugDetailTarget?

    /// DEBUG deep-jump: launch the watch app with
    /// `-debugDetail <dataset> [title]` (dataset = drugs/merck/dsm) to open
    /// that entry's detail view directly, enabling headless screenshot
    /// verification via `simctl io <device> screenshot` (the watch simulator
    /// has no public UI-scripting API).
    /// DEBUG-only intent-route rehearsal: launch with
    /// `-watchTestRoute drug:<entryID>` / `calculator:<specID>` /
    /// `section:<id>` to enqueue exactly what the matching App Intent
    /// enqueues, so WatchUITests can verify route consumption (cover
    /// open + dismiss, section push) without driving Siri. Production
    /// builds never see this path.
    private func maybeStartTestRoute() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-watchTestRoute"), i + 1 < args.count else { return }
        let parts = args[i + 1].split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else {
            NSLog("NurseVault (watch debug): unknown -watchTestRoute '\(args[i + 1])'")
            return
        }
        switch parts[0] {
        case "drug":
            if let entryID = Int(parts[1]) {
                router.enqueueDrug(entryID: entryID)
            } else {
                NSLog("NurseVault (watch debug): bad drug id in -watchTestRoute '\(parts[1])'")
            }
        case "calculator":
            router.enqueueCalculator(specID: parts[1])
        case "section":
            router.enqueueSection(id: parts[1])
        default:
            NSLog("NurseVault (watch debug): unknown -watchTestRoute '\(args[i + 1])'")
        }
    }

    private func maybeStartDebugJump() {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-debugDetail"), i + 1 < args.count else { return }
        let dataset = args[i + 1]
        let title = i + 2 < args.count ? args[(i + 2)...].joined(separator: " ") : ""
        guard let name = WatchReference.Name(rawValue: dataset) else {
            NSLog("NurseVault (watch debug): unknown dataset '\(dataset)'")
            return
        }
        let reference = WatchReference(name)
        Task {
            reference.loadIfNeeded()
            // Wait for the index to load (up to ~15 s).
            for _ in 0..<75 {
                if !reference.isLoading { break }
                try? await Task.sleep(for: .milliseconds(200))
            }
            let match = reference.entries.first {
                title.isEmpty
                    || $0.title.localizedCaseInsensitiveContains(title)
                    || title.localizedCaseInsensitiveContains($0.title)
            }
            if let target = match {
                debugTarget = DebugDetailTarget(reference: reference, entry: target)
            }
            NSLog("NurseVault (watch debug): jump '\(dataset)' '\(title)' -> '\(match?.title ?? "NO MATCH")' (\(reference.entries.count) entries; error: \(reference.loadError ?? "none"))")
        }
    }
    #endif

    private var syncStatusText: String {
        switch library.syncState {
        case .synced:
            return "Synced"
        case .offline:
            return "Offline - using cached data"
        case .notSignedIn:
            return "Not signed in to iCloud"
        case .syncing:
            return "Syncing..."
        }
    }
}

// MARK: - Documents in a section

struct WatchDocListView: View {
    @Environment(Library.self) private var library
    let watchSection: WatchSection

    @State private var searchText = ""

    private var visibleDocs: [WatchDoc] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return library.watchDocs(in: watchSection)
        }
        return library.watchDocs(matching: trimmed).filter { $0.sectionName == watchSection.name }
    }

    var body: some View {
        List {
            Section {
                TextField("Search \(watchSection.name ?? "this section")", text: $searchText)
                    .autocorrectionDisabled()
            }
            Section {
                ForEach(visibleDocs) { doc in
                    NavigationLink(value: doc) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(doc.title ?? doc.fileName ?? "Untitled")
                            if let dateStr = doc.addedDateISO {
                                Text(dateStr)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(watchSection.name ?? "Documents")
        .navigationDestination(for: WatchDoc.self) { doc in
            WatchDocDetailView(doc: doc)
        }
        .overlay {
            if visibleDocs.isEmpty {
                ContentUnavailableView(
                    searchText.isEmpty ? "No Documents" : "No Matches",
                    systemImage: searchText.isEmpty ? "doc.text.magnifyingglass" : "magnifyingglass",
                    description: Text(
                        searchText.isEmpty
                            ? "Add documents to \(watchSection.name ?? "this section") on your iPhone or Mac."
                            : "Nothing matches “\(searchText)” in this section."
                    )
                )
            }
        }
    }
}

// MARK: - Search across all sections

struct WatchSearchView: View {
    @Environment(Library.self) private var library

    @State private var searchText = ""

    private var visibleDocs: [WatchDoc] {
        let trimmed = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return library.watchDocs(matching: trimmed)
    }

    var body: some View {
        List {
            Section {
                TextField("Search all documents", text: $searchText)
                    .autocorrectionDisabled()
            }
            ForEach(visibleDocs) { doc in
                NavigationLink(value: doc) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(doc.title ?? doc.fileName ?? "Untitled")
                        Text(doc.sectionNameForDisplay)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Search")
        .navigationDestination(for: WatchDoc.self) { doc in
            WatchDocDetailView(doc: doc)
        }
        .overlay {
            if visibleDocs.isEmpty && !searchText.isEmpty {
                let noneSynced = library.watchDocs.isEmpty
                ContentUnavailableView(
                    noneSynced ? "No Documents Yet" : "No Matches",
                    systemImage: noneSynced ? "icloud.slash" : "magnifyingglass",
                    description: Text(
                        noneSynced
                            ? "Nothing is synced to this watch yet. Add documents on your iPhone, then let it sync."
                            : "Nothing matches “\(searchText)”. Try different keywords."
                    )
                )
            }
        }
    }
}

// MARK: - Document detail (from summary metadata)

struct WatchDocDetailView: View {
    let doc: WatchDoc

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                // Show notes if present (watch summary includes note text)
                if let note = doc.noteText, !note.isEmpty {
                    Text(note)
                        .font(.body)
                } else if let mimeType = doc.mimeType, mimeType.hasPrefix("text/") {
                    // For text files, we can't show content without the actual file data
                    VStack(spacing: 4) {
                        Image(systemName: "doc.text")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Text File")
                            .font(.headline)
                        Text(doc.fileName ?? "unknown")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("View on your iPhone or Mac to see the full content.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                } else if let mimeType = doc.mimeType, mimeType.hasPrefix("image/") {
                    VStack(spacing: 4) {
                        Image(systemName: "photo")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Image File")
                            .font(.headline)
                        Text(doc.fileName ?? "unknown")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("View on your iPhone or Mac to see the image.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                } else if let mimeType = doc.mimeType, mimeType == "application/pdf" {
                    VStack(spacing: 4) {
                        Image(systemName: "doc.richtext")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("PDF File")
                            .font(.headline)
                        Text(doc.fileName ?? "unknown")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("View on your iPhone or Mac to read the PDF.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                } else {
                    // For other file types
                    VStack(spacing: 4) {
                        Image(systemName: "doc")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Document")
                            .font(.headline)
                        Text(doc.fileName ?? "unknown")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("View on your iPhone or Mac to open this file.")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }

                // Metadata
                VStack(alignment: .leading, spacing: 4) {
                    if let title = doc.title, !title.isEmpty {
                        Text("Title: \(title)")
                            .font(.caption)
                    }
                    if let fileName = doc.fileName, !fileName.isEmpty {
                        Text("File: \(fileName)")
                            .font(.caption)
                    }
                    if let sectionName = doc.sectionName,
                       !sectionName.isEmpty,
                       sectionName != "Uncategorized" {
                        Text("Section: \(sectionName)")
                            .font(.caption)
                    }
                    if let dateStr = doc.addedDateISO, !dateStr.isEmpty {
                        Text("Added: \(dateStr)")
                            .font(.caption)
                    }
                }
                .foregroundStyle(.secondary)
            }
            .padding()
        }
        .navigationTitle(doc.title ?? doc.fileName ?? "Untitled")
    }
}
