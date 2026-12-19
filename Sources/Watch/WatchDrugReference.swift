import SwiftUI
import NurseVaultCore

/// The watch's reference-dataset screen, shared by Drug Reference, Merck
/// Manual, and DSM-5-TR. List rendering, search debounce, diagnostics, and
/// content-cache lifecycle live here once instead of in three copy-pasted
/// views (audit §9.1). Each dataset only supplies its name + hint strings.
struct WatchReferenceScreen: View {
    let name: WatchReference.Name
    /// Search-field placeholder shown above the list.
    let placeholder: String

    @State private var reference = WatchReference(.drugs)
    @State private var searchText = ""
    @State private var query = ""
    @State private var visibleCount = Self.pageSize

    /// Diagnostic state for testing resource access (DEBUG toolbar only).
    @State private var diagnosticResult: String? = nil
    @State private var showDiagnosticAlert = false

    #if os(watchOS)
    @Environment(\.scenePhase) private var scenePhase
    #endif

    static let pageSize = 25

    init(name: WatchReference.Name, placeholder: String) {
        self.name = name
        self.placeholder = placeholder
        // `_reference` initializes from the passed name so each dataset screen
        // owns its own store instance.
        _reference = State(initialValue: WatchReference(name))
    }

    private var all: [WatchReferenceEntry] {
        query.isEmpty ? reference.entries : reference.search(query)
    }

    var body: some View {
        WatchReferenceListView(
            reference: reference,
            placeholder: placeholder,
            browseHint: "Browse or search \(reference.entries.count) \(name.browseNoun)",
            searchText: $searchText,
            all: all,
            visibleCount: $visibleCount
        )
        .navigationTitle(name.label)
        .toolbar {
            #if DEBUG
            Button(action: { runDiagnostics() }) {
                Label("Diagnose", systemImage: "wrench.and.screwdriver")
            }
            #endif
        }
        .alert(diagnosticResult ?? "", isPresented: $showDiagnosticAlert) {
            Button("OK", role: .cancel) { diagnosticResult = nil }
        }
        .navigationDestination(for: WatchReferenceEntry.self) { entry in
            WatchReferenceDetailView(reference: reference, entry: entry)
        }
        .task { reference.loadIfNeeded() }
        .onChange(of: searchText) { _, newValue in
            // Short debounce keeps the crown/typing responsive without
            // re-filtering on every intermediate keystroke.
            let text = newValue
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(150))
                if !Task.isCancelled && searchText == text {
                    query = text
                    visibleCount = Self.pageSize
                }
            }
        }
        #if os(watchOS)
        // Release the cached content blob when the app leaves the foreground —
        // the real memory-pressure moment on watchOS (audit §7.1). The old
        // timer/notification eviction chain was never wired up and listened for
        // a UIKit notification watchOS never posts; it has been removed.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                reference.releaseContentData()
            }
        }
        #endif
    }

    /// Run diagnostics to test resource access and decompression (DEBUG only).
    private func runDiagnostics() {
        Task { @MainActor in
            var results: [String] = []

            // Test 1: Check if index file exists
            let indexPath = name.rawValue + ".index"
            if Bundle.main.url(forResource: indexPath, withExtension: nil) != nil {
                results.append("✓ Index file found")
            } else {
                results.append("✗ Index file NOT found")
            }

            // Test 2: Check if content file exists
            let contentPath = name.rawValue + ".content"
            if Bundle.main.url(forResource: contentPath, withExtension: nil) != nil {
                results.append("✓ Content file found")
            } else {
                results.append("✗ Content file NOT found")
            }

            // Test 3: Try to load first entry
            if !reference.entries.isEmpty {
                let firstEntry = reference.entries[0]
                let text = await reference.text(for: firstEntry)
                if let text, !text.isEmpty {
                    results.append("✓ Successfully loaded first entry (\(text.count) chars)")
                } else {
                    results.append("✗ Failed to load first entry: \(firstEntry.title)")
                    if let error = reference.loadError {
                        results.append("  Error: \(error)")
                    }
                }
            }

            diagnosticResult = "Diagnostics:\n" + results.joined(separator: "\n")
            showDiagnosticAlert = true
        }
    }
}

extension WatchReference.Name {
    /// Noun used in the browse hint ("Browse or search 2,556 drugs").
    var browseNoun: String {
        switch self {
        case .drugs: return "drugs"
        case .merck: return "topics"
        case .dsm: return "disorders"
        }
    }
}

/// Shared paged list for a `WatchReference` dataset: search field, ~25 rows
/// (growable via "Show more"), title + preview per row.
struct WatchReferenceListView: View {
    let reference: WatchReference
    let placeholder: String
    let browseHint: String
    @Binding var searchText: String
    let all: [WatchReferenceEntry]
    @Binding var visibleCount: Int

    /// Local mirror of `reference.shouldShowMissingAlert` for the `.alert`
    /// presentation (the model flag is reset when the alert is dismissed).
    @State private var showLoadAlert = false

    private var isSearching: Bool {
        !searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        List {
            Section {
                TextField(placeholder, text: $searchText)
                    .autocorrectionDisabled()
            }

            // Show error state if loading failed
            if let error = reference.loadError {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(
                            "Reference data unavailable",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                        Text(error)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Button(action: {
                            reference.loadIfNeeded()
                        }) {
                            Label("Retry", systemImage: "arrow.clockwise")
                                .font(.caption)
                        }
                    }
                }
            } else if reference.isMissing {
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Label(
                            "Reference data not available",
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        Text("Please reinstall the app or contact support.")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            } else if all.isEmpty {
                Section {
                    if isSearching {
                        Text("No matches for “\(searchText)”.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if reference.isLoading {
                        ProgressView()
                    } else {
                        Text(browseHint)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Section {
                    ForEach(all.prefix(visibleCount)) { entry in
                        NavigationLink(value: entry) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.title)
                                    .font(.footnote)
                                if !entry.preview.isEmpty {
                                    Text(entry.preview)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                            }
                        }
                    }
                    if all.count > visibleCount {
                        Button {
                            visibleCount += WatchReferenceScreen.pageSize
                        } label: {
                            Text("Show \(min(WatchReferenceScreen.pageSize, all.count - visibleCount)) more")
                                .font(.caption)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .alert("Reference data unavailable", isPresented: $showLoadAlert) {
            Button("OK", role: .cancel) {
                reference.shouldShowMissingAlert = false
            }
        } message: {
            Text(reference.loadError ?? "Please reinstall the app to restore the reference.")
        }
        .onChange(of: reference.shouldShowMissingAlert) { _, shown in
            showLoadAlert = shown
        }
    }
}

/// The full text of one reference entry: seek + read + inflate of that entry
/// only, rendered scrollable on the watch. The whole entry shows in one long
/// scroll — no pagination, no page footer, no truncation: a single `Text`
/// scrolls natively, and the content is loaded in full anyway.
struct WatchReferenceDetailView: View {
    let reference: WatchReference
    let entry: WatchReferenceEntry

    @State private var text: String?
    @State private var isLoading = true
    @State private var loadError: String? = nil

    /// Track if we've attempted to load content yet (for retry logic)
    @State private var hasAttemptedLoad = false

    /// The whole entry minus its metadata header, rendered as one long scroll.
    /// No page cap: `text` already holds the full entry, so there is nothing
    /// to page.
    private var bodyText: String {
        guard let t = text else { return "" }
        return Self.bodyStripper.strippingHeaders(from: t)
    }

    /// Header lines differ per dataset (drug/Merck vs DSM-5-TR); the shared
    /// stripper covers both (audit §9.3).
    private static let bodyStripper = ArticleHeaderStripper(
        headerPrefixes: ["===", "Section:", "Source:", "Retrieved:", "ICD-10-CM:", "DSM-5-TR CONTENT:"]
    )

    /// Finds the linked "(continued)" entry if it exists.
    private var continuedEntry: WatchReferenceEntry? {
        guard !entry.title.hasSuffix(" (continued)") else { return nil }
        let continuedTitle = entry.title + " (continued)"
        return reference.entries.first(where: { $0.title == continuedTitle })
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                if !entry.extra.isEmpty {
                    Text(entry.extra)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Show error state
                if let error = loadError {
                    VStack(alignment: .center, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.orange)
                        Text("Failed to load content")
                            .font(.headline)
                        Text(error)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button(action: {
                            hasAttemptedLoad = false
                            loadContent()
                        }) {
                            Label("Retry", systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding()
                } else if text != nil, !bodyText.isEmpty {
                    Text(bodyText)
                        .font(.footnote)

                    // Link to continued entry if it exists (for split drug monographs)
                    if let continued = continuedEntry {
                        NavigationLink(destination: WatchReferenceDetailView(reference: reference, entry: continued)) {
                            Label("View continued", systemImage: "arrow.right")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .padding(.top, 4)
                    }
                } else if isLoading {
                    ProgressView("Loading…")
                        .padding()
                } else if !hasAttemptedLoad {
                    // Reference not loaded yet - wait for it
                    VStack(alignment: .center, spacing: 8) {
                        Image(systemName: "hourglass")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Preparing…")
                            .font(.headline)
                        Text("Loading reference data")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding()
                } else {
                    // Unknown error state
                    VStack(alignment: .center, spacing: 8) {
                        Image(systemName: "exclamationmark.circle")
                        .accessibilityHidden(true)
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Content unavailable")
                            .font(.headline)
                        Button(action: { loadContent() }) {
                            Label("Try again", systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding()
                }
            }
            .padding()
        }
        .navigationTitle(entry.title)
        .task(id: entry) {
            // Reset state for the new entry when the task re-fires
            hasAttemptedLoad = false
            isLoading = false
            loadError = nil
            text = nil

            // Wait for reference to be loaded before attempting content load
            var attempts = 0
            while (reference.isLoading || reference.isMissing) && attempts < 10 {
                try? await Task.sleep(for: .milliseconds(200))
                if Task.isCancelled { return }
                attempts += 1
            }

            loadContent()
        }
    }

    private func loadContent() {
        hasAttemptedLoad = true
        isLoading = true
        loadError = nil
        text = nil

        #if DEBUG
        NSLog("NurseVault (watch): Loading detail for '\(entry.title)' at offset \(entry.contentStart)-\(entry.contentEnd)")
        #endif

        Task { @MainActor in
            // Check if reference is ready
            if reference.isMissing {
                loadError = "Reference data not available. Please reinstall the app."
                isLoading = false
                return
            }

            if let error = reference.loadError {
                loadError = error
                isLoading = false
                return
            }

            // The old "deadline" check compared the clock *after* an unbounded
            // await, so it never timed anything out and flagged slow-but-
            // successful loads as errors (audit §5.5). Entry reads are local
            // file + inflate bounded by `AppLimits.maxEntryDecompressedBytes`,
            // so a plain await with honest success/error handling is correct.
            let loaded = await reference.text(for: entry)

            if let t = loaded {
                text = t
                #if DEBUG
                NSLog("NurseVault (watch): Loaded \(t.count) chars for '\(entry.title)'")
                #endif
            } else {
                loadError = reference.loadError ?? "Failed to load content. Please try again or reinstall the app."
                #if DEBUG
                NSLog("NurseVault (watch): FAILED to load text for '\(entry.title)' - \(loadError ?? "unknown error")")
                #endif
            }
            isLoading = false
        }
    }
}

/// The watch's Drug Reference: the **full** bundled prescribing data, paged
/// ~25 rows at a time with a short preview per row. Selecting a drug reads
/// just that drug's text from the on-watch content blob (see `WatchReference`).
struct WatchDrugReferenceView: View {
    var body: some View {
        WatchReferenceScreen(name: .drugs, placeholder: "Drug name, brand, or class")
    }
}