import AppIntents
import NurseVaultCore

// MARK: - Watch app intents (plan §A-R3)
//
// Two destinations mirror what the watch can show: a drug card and a
// calculator. AskAssistant is intentionally absent (no on-device model on
// watch). Intents enqueue on the watch-local WatchRouter; WatchHomeView
// consumes and presents. Phrases match the iPhone's — device disambiguation
// is Siri's job ("...on my Watch").

/// "Open epinephrine in Nurse Vault" (on Watch) → the drug card.
struct WatchOpenDrugCardIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Drug Card"
    static let description = IntentDescription(
        "Opens a drug's monograph in Nurse Vault on your Watch."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Drug")
    var drug: WatchDrugEntity

    func perform() async throws -> some IntentResult {
        guard let entryID = Int(drug.id) else { return .result() }
        await WatchRouter.shared.enqueueDrug(entryID: entryID)
        return .result()
    }
}

// MARK: - Calculator entity (same Core catalog as iPhone — no drift)

/// A native calculator, addressed by catalog spec id.
struct WatchCalculatorEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Calculator"
    static let defaultQuery = WatchCalculatorEntityQuery()

    let id: String
    let title: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", image: .init(systemName: "calculator"))
    }
}

struct WatchCalculatorEntityQuery: EntityQuery {

    private static func entity(for spec: WatchCalculatorSpec) -> WatchCalculatorEntity {
        WatchCalculatorEntity(id: spec.id, title: spec.title)
    }

    func entities(for identifiers: [String]) async throws -> [WatchCalculatorEntity] {
        // Same Core resolution as the iPhone's query (order-preserving).
        WatchCalculatorCatalog.byIDs(identifiers).map(Self.entity)
    }

    func suggestedEntities() async throws -> [WatchCalculatorEntity] {
        WatchCalculatorCatalog.all.map(Self.entity)
    }

    func entities(matching string: String) async throws -> [WatchCalculatorEntity] {
        // Matching lives in Core (WatchCalculatorCatalog.search) so it is
        // unit-tested and identical to the iPhone's.
        WatchCalculatorCatalog.search(matching: string).map(Self.entity)
    }

    func defaultResult() async -> WatchCalculatorEntity? { nil }
}

/// "Open MELD in Nurse Vault" (on Watch) → the calculator.
struct WatchOpenCalculatorIntent: AppIntent {
    static let title: LocalizedStringResource = "Open Calculator"
    static let description = IntentDescription(
        "Opens a clinical calculator in Nurse Vault on your Watch."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Calculator")
    var calculator: WatchCalculatorEntity

    func perform() async throws -> some IntentResult {
        await WatchRouter.shared.enqueueCalculator(specID: calculator.id)
        return .result()
    }
}

// MARK: - Section entity + intent

/// Home destinations addressable by voice/Shortcuts (the two the
/// complication's future ControlWidget would also target; see the
/// watchOS-26 note in NurseVaultComplication.swift).
enum WatchReferenceSectionEntity: String, AppEnum {
    case drugReference
    case calculators

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Reference Section"
    static let caseDisplayRepresentations: [WatchReferenceSectionEntity: DisplayRepresentation] = [
        .drugReference: DisplayRepresentation(title: "Drug Reference", image: .init(systemName: "pills")),
        .calculators: DisplayRepresentation(title: "Calculators", image: .init(systemName: "calculator")),
    ]
}

/// "Open the drug reference in Nurse Vault" (on Watch) → the section.
struct WatchOpenReferenceSectionIntent: AppIntent {
    static let title: LocalizedStringResource = "Open a Reference"
    static let description = IntentDescription(
        "Opens the drug reference or the clinical calculators in Nurse Vault on your Watch."
    )
    static let openAppWhenRun = true

    @Parameter(title: "Section")
    var section: WatchReferenceSectionEntity

    func perform() async throws -> some IntentResult {
        await WatchRouter.shared.enqueueSection(id: section.rawValue)
        return .result()
    }
}

// MARK: - Voice gallery (watch)

/// One or two phrases each (curated beats exhaustive); the app name is in
/// every variant so recognition can't collide with other apps.
struct WatchShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: WatchOpenDrugCardIntent(),
            phrases: [
                "Open \(\.$drug) in \(.applicationName)",
                "Look up \(\.$drug) in \(.applicationName)",
            ],
            shortTitle: "Open Drug Card",
            systemImageName: "pills"
        )
        AppShortcut(
            intent: WatchOpenCalculatorIntent(),
            phrases: [
                "Open \(\.$calculator) in \(.applicationName)",
            ],
            shortTitle: "Open Calculator",
            systemImageName: "calculator"
        )
        AppShortcut(
            intent: WatchOpenReferenceSectionIntent(),
            phrases: [
                "Open \(\.$section) in \(.applicationName)",
            ],
            shortTitle: "Open a Reference",
            systemImageName: "books.vertical"
        )
    }
}
