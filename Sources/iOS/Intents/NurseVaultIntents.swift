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
            return DisplayRepresentation(title: "\(drugName)")
        }
        return DisplayRepresentation(
            title: "\(drugName)",
            subtitle: "\(brandNames.joined(separator: ", "))"
        )
    }
}

struct DrugEntityQuery: EntityQuery {
    private static func entity(for c: DrugQueryCandidate) -> DrugEntity {
        DrugEntity(folderName: c.folderName, drugName: c.drugName, brandNames: c.brandNames)
    }

    func entities(for identifiers: [String]) async throws -> [DrugEntity] {
        let wanted = Set(identifiers)
        return await DrugNameIndex.shared.candidates()
            .filter { wanted.contains($0.folderName) }
            .map(Self.entity)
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

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Reference Section"
    static let caseDisplayRepresentations: [ReferenceSectionEntity: DisplayRepresentation] = [
        .drugReference: DisplayRepresentation(title: "Drug Reference"),
        .clinicalCalculators: DisplayRepresentation(title: "Clinical Calculators"),
        .merckManual: DisplayRepresentation(title: "Merck Manual"),
        .dsmManual: DisplayRepresentation(title: "DSM-5-TR"),
        .books: DisplayRepresentation(title: "Books"),
        .labs: DisplayRepresentation(title: "Lab Values"),
        .codeBlue: DisplayRepresentation(title: "Code Blue"),
        .aiAssistant: DisplayRepresentation(title: "AI Assistant"),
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
        DisplayRepresentation(title: "\(title)")
    }
}

struct CalculatorEntityQuery: EntityQuery {
    private static let specs = WatchCalculatorCatalog.all

    private static func entity(for spec: WatchCalculatorSpec) -> CalculatorEntity {
        CalculatorEntity(id: spec.id, title: spec.title)
    }

    func entities(for identifiers: [String]) async throws -> [CalculatorEntity] {
        Self.specs.filter { identifiers.contains($0.id) }.map(Self.entity)
    }

    func suggestedEntities() async throws -> [CalculatorEntity] {
        Self.specs.map(Self.entity)
    }

    func defaultResult() async -> CalculatorEntity? { nil }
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
        "Runs a universal search across the bundled drug, Merck Manual, DSM-5-TR, lab, and book references."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Query")
    var query: String

    func perform() async throws -> some IntentResult {
        await AppRouter.shared.enqueue(.search(query: query))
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
        await AppRouter.shared.enqueue(.assistant(question: question))
        return .result()
    }
}
