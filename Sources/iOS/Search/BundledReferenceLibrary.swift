import Foundation
import NurseVaultCore

/// A bundled, read-only reference dataset (Drug Reference, Merck Manual,
/// DSM-5-TR, …) that participates in universal search.
///
/// Adding a new manual is mostly UI work (a tab view + pending-item case);
/// the *search plumbing* becomes data-driven through this protocol: conform
/// the library class and add the instance to RootView's reference list —
/// `UniversalSearchManager` iterates them without knowing any individual
/// dataset (audit §10, extensibility path).
@MainActor
protocol BundledReferenceLibrary: AnyObject {
    /// The search scope this library's hits belong to (§A-R1 scoping).
    var searchScope: SearchScope { get }

    /// True while the first background load is running.
    var isLoading: Bool { get }
    /// Starts loading if needed; a no-op once loaded or when unavailable.
    func loadIfNeeded()
    /// Name/title hits for `query`, already mapped to universal-search results.
    func nameSearchResults(for query: String) -> [SearchResult]
}

extension DrugLibrary: BundledReferenceLibrary {
    var searchScope: SearchScope { .drugs }
    func nameSearchResults(for query: String) -> [SearchResult] {
        nameHits(for: query).map { SearchResult.drug($0.entry) }
    }
}

extension MerckTopicLibrary: BundledReferenceLibrary {
    var searchScope: SearchScope { .merckManual }
    func nameSearchResults(for query: String) -> [SearchResult] {
        nameHits(for: query).map { SearchResult.topic($0.entry) }
    }
}

extension DsmTopicLibrary: BundledReferenceLibrary {
    var searchScope: SearchScope { .dsmManual }
    func nameSearchResults(for query: String) -> [SearchResult] {
        nameHits(for: query).map { SearchResult.dsmTopic($0.entry) }
    }
}

extension PdfBookLibrary: BundledReferenceLibrary {
    var searchScope: SearchScope { .books }
    func nameSearchResults(for query: String) -> [SearchResult] {
        nameHits(for: query).map { SearchResult.book($0.entry) }
    }
}