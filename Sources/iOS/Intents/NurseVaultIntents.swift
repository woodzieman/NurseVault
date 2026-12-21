import AppIntents
import NurseVaultCore

// MARK: - Siri / Shortcuts integration
//
// Five app intents covering Nurse Vault's lookup-and-open core (plan:
// SIRI_AND_NATIVE_CALCULATORS_PLAN.md, Part A Phase 1 + the shortcuts
// gallery from Phase 2). Design notes:
//
// - Intents enqueue a `ReferenceRoute` on `AppRouter.shared` and set
//   `openAppWhenRun`; the UI consumes the route on appear / route change
//   (RootView, ClinicalCalculatorListView, AssistantChatView). Intents
//   never touch UI state directly — on a cold launch they can run before
//   any view exists, and the libraries they'd need are @MainActor env
//   objects they can't reach.
// - The drug entity is backed by a standalone bundle scan (`DrugNameIndex`)
//   so suggestions work even when the main-actor `DrugLibrary` hasn't
//   loaded (or never will, in a background Siri process).
// - Voice output stays navigational ("Opening the epinephrine card").
//   Clinical values are never spoken by Siri; every destination renders
//   its own verify-per-protocol disclaimer.

// MARK: - Drug entity

/// One drug card, addressable by its `DrugInfo` folder name.
struct DrugEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Drug"
    static let defaultQuery = DrugEntityQuery()

    var id: String { folderName }
    let folderName: String
    let drugName: String
    let brandNames: [String]

    var displayRepresentation: DisplayRepresentation {
        if brandNames.isEmpty {
            return DisplayRepresentation(title: "\(drugName)", image: .init(systemName: "pills"))
        }
        // Cap the brand list: some cards carry a dozen brands, and a
        // wall-of-text subtitle is unreadable in the Shortcuts picker /
        // Siri Suggestions (audit 4th-pass improvement 4).
        let shown = brandNames.prefix(3).joined(separator: ", ")
        let extra = brandNames.count - 3
        let subtitle = extra > 0 ? "\(shown) +\(extra) more" : shown
        return DisplayRepresentation(
            title: "\(drugName)",
            subtitle: "\(subtitle)",
            image: .init(systemName: "pills")
        )
    }
}

struct DrugEntityQuery: EntityQuery {
    private static func entity(for c: DrugQueryCandidate) -> DrugEntity {
        DrugEntity(folderName: c.folderName, drugName: c.drugName, brandNames: c.brandNames)
    }

    func entities(for identifiers: [String]) async throws -> [DrugEntity] {
        // Preserve the requested identifier order — Siri resolves saved
        // selections in the order given, not index order (audit 4th-pass #3).
        var byFolder: [String: DrugQueryCandidate] = [:]
        for candidate in await DrugNameIndex.shared.candidates() where byFolder[candidate.folderName] == nil {
            byFolder[candidate.folderName] = candidate
        }
        return identifiers.compactMap { byFolder[$0].map(Self.entity) }
    }

    func suggestedEntities() async throws -> [DrugEntity] {
        // The full index: Siri's recognition and the Shortcuts picker draw
        // from here; typed input is ranked in `entities(matching:)`.
        (await DrugNameIndex.shared.candidates()).map(Self.entity)
    }

    /// Typeahead: rank the full index against what the user typed.
    func entities(matching string: String) async throws -> [DrugEntity] {
        let candidates = await DrugNameIndex.shared.candidates()
        guard !string.trimmingCharacters(in: .whitespaces).isEmpty else {
            return Array(candidates.prefix(25)).map(Self.entity)
        }
        return DrugNameMatcher.rank(query: string, candidates: candidates).map(Self.entity)
    }

    func defaultResult() async -> DrugEntity? { nil }
}

// MARK: - Section & calculator entities

/// Siri-facing wrapper for Core's `ReferenceRouteSection` (Core stays free
/// of AppIntents; raw values match 1:1).
enum ReferenceSectionEntity: String, AppEnum {
    case drugReference
    case clinicalCalculators
    case merckManual
    case dsmManual
    case books
    case labs
    case codeBlue
    case aiAssistant
    case needHelp

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Reference Section"
    // Icons mirror the in-app sidebar (RootView) so Spotlight/Siri and the
    // app read as one product (audit 4th-pass improvement 2).
    static let caseDisplayRepresentations: [ReferenceSectionEntity: DisplayRepresentation] = [
        .drugReference: DisplayRepresentation(title: "Drug Reference", image: .init(systemName: "cross.case")),
        .clinicalCalculators: DisplayRepresentation(title: "Clinical Calculators", image: .init(systemName: "calculator.fill")),
        .merckManual: DisplayRepresentation(title: "Merck Manual", image: .init(systemName: "book")),
        .dsmManual: DisplayRepresentation(title: "DSM-5-TR", image: .init(systemName: "book.fill")),
        .books: DisplayRepresentation(title: "Books", image: .init(systemName: "book.closed")),
        .labs: DisplayRepresentation(title: "Lab Values", image: .init(systemName: "testtube.2")),
        .codeBlue: DisplayRepresentation(title: "Code Blue", image: .init(systemName: "cross.vial")),
        .aiAssistant: DisplayRepresentation(title: "AI Assistant", image: .init(systemName: "brain.head.profile")),
        .needHelp: DisplayRepresentation(title: "I Need Help", image: .init(systemName: "cross.circle")),
    ]

    var section: ReferenceRouteSection {
        // Raw values mirror ReferenceRouteSection exactly. Debug builds fail
        // loudly on drift (entity case without a route case); release keeps
        // the safe fallback so a stray route can never crash the app.
        guard let mapped = ReferenceRouteSection(rawValue: rawValue) else {
            assertionFailure("ReferenceSectionEntity.\(rawValue) has no ReferenceRouteSection counterpart")
            return .drugReference
        }
        return mapped
    }
}

// Compile-time drift guard (audit 3rd-pass finding 6): every
// ReferenceRouteSection case must have an entity counterpart. Adding a route
// case without one here fails to compile — the display-representation
// dictionary above and the switch below must be extended together with
// ReferenceRouteSection.allCases.
private func referenceSectionSyncGuard(_ section: ReferenceRouteSection) -> ReferenceSectionEntity {
    switch section {
    case .drugReference: .drugReference
    case .clinicalCalculators: .clinicalCalculators
    case .merckManual: .merckManual
    case .dsmManual: .dsmManual
    case .books: .books
    case .labs: .labs
    case .codeBlue: .codeBlue
    case .aiAssistant: .aiAssistant
    case .needHelp: .needHelp
    }
}

/// A native calculator from `WatchCalculatorCatalog` (36 today; grows as
/// the HTML calculators are ported — plan Part B).
struct CalculatorEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Calculator"
    static let defaultQuery = CalculatorEntityQuery()

    /// `WatchCalculatorSpec.id`.
    let id: String
    let title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", image: .init(systemName: "calculator"))
    }
}

struct CalculatorEntityQuery: EntityQuery {
    private static let specs = WatchCalculatorCatalog.all

    private static func entity(for spec: WatchCalculatorSpec) -> CalculatorEntity {
        CalculatorEntity(id: spec.id, title: spec.title)
    }

    func entities(for identifiers: [String]) async throws -> [CalculatorEntity] {
        // Order-preserving, deduping resolution lives in Core (tested).
        WatchCalculatorCatalog.byIDs(identifiers).map(Self.entity)
    }

    func suggestedEntities() async throws -> [CalculatorEntity] {
        Self.specs.map(Self.entity)
    }

    /// Typeahead for the Shortcuts picker / Siri (audit 4th-pass improvement 2).
    /// Matching lives in Core (WatchCalculatorCatalog.search) so it stays
    /// unit-tested and grows with the catalog; the entity query is a shell.
    func entities(matching string: String) async throws -> [CalculatorEntity] {
        WatchCalculatorCatalog.search(matching: string).map(Self.entity)
    }

    func defaultResult() async -> CalculatorEntity? { nil }
}

// MARK: - Search scope entity

/// Siri-facing wrapper for Core's `SearchScope` (raw values mirror 1:1;
/// Core stays free of AppIntents — same pattern as ReferenceSectionEntity).
enum SearchScopeEntity: String, AppEnum {
    case all
    case drugs
    case merckManual
    case dsmManual
    case books
    case documents

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Search Scope"
    static let caseDisplayRepresentations: [SearchScopeEntity: DisplayRepresentation] = [
        .all: DisplayRepresentation(title: "All References"),
        .drugs: DisplayRepresentation(title: "Drug Reference"),
        .merckManual: DisplayRepresentation(title: "Merck Manual"),
        .dsmManual: DisplayRepresentation(title: "DSM-5-TR"),
        .books: DisplayRepresentation(title: "Books"),
        .documents: DisplayRepresentation(title: "Vault Documents"),
    ]

    var scope: SearchScope {
        // Raw values mirror SearchScope exactly. Debug builds fail loudly
        // on drift; release keeps the safe fallback (pattern: the section
        // entity above).
        guard let mapped = SearchScope(rawValue: rawValue) else {
            assertionFailure("SearchScopeEntity.\(rawValue) has no SearchScope counterpart")
            return .all
        }
        return mapped
    }
}

/// Compile-time drift guard: every SearchScope case must have an entity
/// counterpart (same discipline as referenceSectionSyncGuard).
private func searchScopeSyncGuard(_ scope: SearchScope) -> SearchScopeEntity {
    switch scope {
    case .all: .all
    case .drugs: .drugs
    case .merckManual: .merckManual
    case .dsmManual: .dsmManual
    case .books: .books
    case .documents: .documents
    }
}

// MARK: - Intents

/// "Open epinephrine in Nurse Vault" → the drug card.
struct OpenDrugCardIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Drug Card"
    static let description = IntentDescription(
        "Opens a drug's monograph in Nurse Vault's bundled drug reference."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Drug")
    var drug: DrugEntity

    func perform() async throws -> some IntentResult {
        await AppRouter.shared.enqueue(.drug(folderName: drug.id))
        return .result()
    }
}

/// "Search Nurse Vault for potassium" → universal search results.
struct SearchReferenceIntent: AppIntent {
    static let title: LocalizedStringResource = "Search Nurse Vault"
    static let description = IntentDescription(
        "Runs a universal search across the bundled drug, Merck Manual, DSM-5-TR, and book references and your vault documents."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Query")
    var query: String

    /// Optional scope (§A-R1): nil/.all preserves pre-scope behavior; a
    /// scoped value restricts results to one source. Optional so a plain
    /// "search X in Nurse Vault" never gets a scope prompt.
    @Parameter(title: "Scope")
    var scope: SearchScopeEntity?

    func perform() async throws -> some IntentResult {
        // Siri normally re-prompts for empty free text; the guard keeps a
        // stray empty/whitespace value from navigating with no query
        // (audit 4th-pass improvement 14).
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .result() }
        await AppRouter.shared.enqueue(.search(query: trimmed, scope: scope?.scope ?? .all))
        return .result()
    }
}

/// "Open Code Blue in Nurse Vault" → a reference section.
struct OpenReferenceSectionIntent: AppIntent {
    static let title: LocalizedStringResource = "Open a Reference"
    static let description = IntentDescription(
        "Opens a Nurse Vault reference section: drug reference, calculators, Merck Manual, DSM-5-TR, books, labs, Code Blue, or the AI Assistant."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Section")
    var section: ReferenceSectionEntity

    func perform() async throws -> some IntentResult {
        await AppRouter.shared.enqueue(.section(section.section))
        return .result()
    }
}

/// "Open MELD in Nurse Vault" → a native calculator.
struct OpenCalculatorIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Calculator"
    static let description = IntentDescription(
        "Opens a clinical calculator from Nurse Vault's native calculator set."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Calculator")
    var calculator: CalculatorEntity

    func perform() async throws -> some IntentResult {
        await AppRouter.shared.enqueue(.calculator(specID: calculator.id))
        return .result()
    }
}

/// "Ask Nurse Vault what the reversal agent for warfarin is" → the
/// library-wide AI Assistant, question pre-filled and sent.
struct AskAssistantIntent: AppIntent {
    static let title: LocalizedStringResource = "Ask the AI Assistant"
    static let description = IntentDescription(
        "Sends a question to Nurse Vault's on-device AI Assistant."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Question")
    var question: String

    func perform() async throws -> some IntentResult {
        // Same empty-guard rationale as SearchReferenceIntent: never
        // navigate + prefill an empty question (audit 4th-pass #13).
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .result() }
        await AppRouter.shared.enqueue(.assistant(question: trimmed))
        return .result()
    }
}
