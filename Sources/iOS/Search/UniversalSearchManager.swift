import SwiftUI
import NurseVaultCore

@MainActor
@Observable
class UniversalSearchManager {
    private var searchTask: Task<Void, Never>?

    var searchText = "" {
        didSet {
            searchTask?.cancel()
            let query = searchText
            searchTask = Task { @MainActor in
                // Debounce 400ms to allow typing
                try? await Task.sleep(nanoseconds: 400_000_000)
                guard !Task.isCancelled else { return }
                performSearch(query: query)
            }
        }
    }

    /// Active search scope (§A-R1). `.all` = every source (pre-scope
    /// behavior); a scoped value restricts results to one reference or the
    /// vault documents. Siri's SearchReferenceIntent sets it through
    /// `apply(query:scope:)`.
    var scope: SearchScope = .all {
        didSet {
            guard scope != oldValue, !applyingRoute else { return }
            rerun()
        }
    }
    /// True while apply(query:scope:) assigns both channels (one search run).
    private var applyingRoute = false

    var results: [SearchResult] = []
    var isSearching = false
    /// True while any bundled reference library is still loading its first pass.
    var isLoadingLibraries: Bool { references.contains { $0.isLoading } }

    private let library: Library
    /// Every bundled reference that contributes name hits to search. Adding a
    /// manual means adding one instance here — no per-dataset code in this
    /// manager (extensibility path, audit §10).
    private let references: [any BundledReferenceLibrary]

    init(library: Library, references: [any BundledReferenceLibrary]) {
        self.library = library
        self.references = references
        // Ensure libraries are loaded as soon as search manager is created.
        for reference in references {
            reference.loadIfNeeded()
        }
    }

    /// Re-runs the current query without touching `searchText`. Used when a
    /// reference library finishes loading and results should include it —
    /// replaces the old clear-and-restore-text hack (audit §8.3).
    func rerun() {
        searchTask?.cancel()
        performSearch(query: searchText)
    }

    /// Sets query + scope and runs exactly one search — the Siri
    /// scoped-search route path (setting the channels separately would
    /// fire two searches, the first with stale text).
    func apply(query: String, scope: SearchScope) {
        applyingRoute = true
        self.scope = scope
        self.searchText = query
        applyingRoute = false
        searchTask?.cancel()
        performSearch(query: query)
    }

    private func performSearch(query rawQuery: String) {
        let query = rawQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            results = []
            return
        }

        isSearching = true

        // Name/title hits from every registered reference library the
        // active scope allows (§A-R1); `.all` keeps the old behavior.
        var hits: [SearchResult] = []
        for reference in references where scope.allows(reference.searchScope) {
            hits.append(contentsOf: reference.nameSearchResults(for: query))
        }

        // User vault documents (title/content/extracted text). `docs(matching:)`
        // uses the cached, diacritic-folded index instead of re-scanning raw
        // content on the main actor per keystroke.
        let docHits = scope.allows(.documents)
            ? library.docs(matching: query).map { SearchResult.document($0) }
            : []

        results = hits + docHits
        isSearching = false
    }
}