import Foundation

// MARK: - Universal search scoping (Siri integration §A-R1)
//
// `SearchReferenceIntent` can restrict a universal search to one source
// ("search the *drug reference* for potassium"). Cases mirror the fan-out
// UniversalSearchManager actually queries — the bundled reference libraries
// (drugs / Merck / DSM / books) and the user's vault documents. `all` must
// preserve the pre-scope behavior exactly.
//
// Raw values are stable identifiers; the app-side AppEnum wrapper mirrors
// them (Core stays free of AppIntents — same pattern as
// `ReferenceRouteSection`).

public enum SearchScope: String, CaseIterable, Hashable, Sendable {
    /// Every source (default; identical to pre-scope behavior).
    case all
    /// Bundled drug monographs (DrugLibrary).
    case drugs
    /// Bundled Merck Manual topics (MerckTopicLibrary).
    case merckManual
    /// Bundled DSM-5-TR topics (DsmTopicLibrary).
    case dsmManual
    /// Bundled PDF reference books (PdfBookLibrary).
    case books
    /// The user's own vault documents (Core Data store).
    case documents

    /// Short title used in Siri/Shortcuts suggestions and the scoped-search
    /// chip in the results view.
    public var suggestionTitle: String {
        switch self {
        case .all: "All References"
        case .drugs: "Drug Reference"
        case .merckManual: "Merck Manual"
        case .dsmManual: "DSM-5-TR"
        case .books: "Books"
        case .documents: "Vault Documents"
        }
    }

    /// Whether hits from `source` belong in results scoped to `self`.
    /// `.all` allows everything; any other scope allows only itself.
    public func allows(_ source: SearchScope) -> Bool {
        self == .all || self == source
    }
}
