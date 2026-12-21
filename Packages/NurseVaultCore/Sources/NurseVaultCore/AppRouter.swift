import Foundation
import Observation
import OSLog

// MARK: - Siri / Shortcuts routing
//
// App Intents (Sources/iOS/Intents/) run in the app's process but can't
// reach the @MainActor environment objects the UI is wired to (DrugLibrary,
// UniversalSearchManager, …), and on a cold launch they can run before any
// view exists. The bridge is therefore one-way and value-typed: an intent
// enqueues a `ReferenceRoute` here, and the views consume it on appear /
// route change. Payloads are identity strings (folder names, spec ids)
// resolved against the libraries at consumption time.
//
// SAFETY: routes only navigate the app. No route carries or renders
// clinical content itself — every destination shows its own disclaimers.

/// A bundled reference section an intent can open directly. Raw values are
/// stable identifiers; the app-side `AppEnum` wrapper mirrors them (Core
/// stays free of AppIntents).
public enum ReferenceRouteSection: String, CaseIterable, Hashable, Sendable {
    case drugReference
    case clinicalCalculators
    case merckManual
    case dsmManual
    case books
    case labs
    case codeBlue
    case aiAssistant
    case needHelp

    /// Short title used in Siri/Shortcuts suggestions.
    public var suggestionTitle: String {
        switch self {
        case .drugReference: "Drug Reference"
        case .clinicalCalculators: "Clinical Calculators"
        case .merckManual: "Merck Manual"
        case .dsmManual: "DSM-5-TR"
        case .books: "Books"
        case .labs: "Lab Values"
        case .codeBlue: "Code Blue"
        case .aiAssistant: "AI Assistant"
        case .needHelp: "I Need Help"
        }
    }
}

/// A navigation request enqueued by an App Intent and consumed by the UI.
/// Payloads are identity strings; entry objects (e.g. `DrugEntry`) are
/// resolved against the @MainActor libraries at consumption time.
public enum ReferenceRoute: Hashable, Sendable, CustomDebugStringConvertible {
    /// One-line description for debug logs (audit 4th-pass improvement 5).
    public var debugDescription: String {
        switch self {
        case .drug(let folderName): "drug '\(folderName)'"
        case .search(let query, let scope): "search '\(query)' [\(scope.rawValue)]"
        case .section(let section): "section '\(section.rawValue)'"
        case .calculator(let specID): "calculator '\(specID)'"
        case .assistant: "assistant question"
        }
    }

    /// Open a drug monograph. Payload: the `DrugInfo` folder name
    /// (== `DrugEntry.id`), resolved against DrugLibrary when consumed.
    case drug(folderName: String)
    /// Run a universal search for this query, optionally scoped to one
    /// source (§A-R1). `scope` is a Core type; the app-side AppEnum wrapper
    /// mirrors raw values. `.all` preserves pre-scope behavior.
    case search(query: String, scope: SearchScope)
    /// Open a reference section.
    case section(ReferenceRouteSection)
    /// Open a native calculator. Payload: `WatchCalculatorSpec.id`.
    /// ClinicalCalculatorListView consumes this (not RootView) because
    /// only it can map the spec to a manifest row and push its own stack.
    case calculator(specID: String)
    /// Hand a question to the library-wide AI Assistant chat.
    case assistant(question: String)
}

/// One-way route bus between App Intents and the UI. `@MainActor` because
/// every consumer is a view; intents hop with `await`.
@MainActor
@Observable
public final class AppRouter {
    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "AppRouter")

    /// The instance intents enqueue onto. The app injects the same object
    /// into the view environment (`NurseVaultApp`), so there is exactly
    /// one bus per process.
    public static let shared = AppRouter()

    /// Incremented on every enqueue so views can observe "a route arrived"
    /// with `.onChange(of: router.routeID)` even when the pending route was
    /// consumed and cleared between renders.
    public private(set) var routeID = 0
    /// The latest unconsumed route. RootView applies and clears it.
    public private(set) var pendingRoute: ReferenceRoute?
    /// Set alongside `.calculator`; consumed (and cleared) by
    /// ClinicalCalculatorListView rather than RootView.
    public private(set) var pendingCalculatorSpecID: String?
    /// Set alongside `.assistant`; consumed by the library-wide chat view.
    public private(set) var pendingAssistantQuestion: String?

    public init() {}

    /// Records a route from an intent. If several arrive before consumption,
    /// the last one wins (single-user actions back to back).
    public func enqueue(_ route: ReferenceRoute) {
        // Privacy: route payloads can be drug names / search queries —
        // PHI-adjacent — so everything logs as private.
        Self.log.debug("enqueue \(route.debugDescription, privacy: .private)")
        routeID += 1
        pendingRoute = route
        // Last-one-wins, symmetrically (audit 4th-pass finding 9, completed
        // here): clear BOTH deep-link side channels first, then set only
        // the one this route owns. Previously a calculator route did not
        // clear a pending assistant question (and vice versa), so a stale
        // question could auto-send on a later visit to the AI Assistant
        // tab — or a stale calculator could open on a later tab visit.
        pendingCalculatorSpecID = nil
        pendingAssistantQuestion = nil
        switch route {
        case .calculator(let specID):
            pendingCalculatorSpecID = specID
        case .assistant(let question):
            pendingAssistantQuestion = question
        case .drug, .search, .section:
            break
        }
    }

    /// RootView applies this and clears it. The calculator/assistant side
    /// channels are deliberately untouched — their own views consume those.
    public func consumeRoute() -> ReferenceRoute? {
        let route = pendingRoute
        if let route { Self.log.debug("consume route \(route.debugDescription, privacy: .private)") }
        defer { pendingRoute = nil }
        return route
    }

    public func consumeCalculatorSpecID() -> String? {
        let specID = pendingCalculatorSpecID
        if let specID { Self.log.debug("consume calculator spec '\(specID, privacy: .private)'") }
        defer { pendingCalculatorSpecID = nil }
        return specID
    }

    public func consumeAssistantQuestion() -> String? {
        let question = pendingAssistantQuestion
        // Never log the question text — it can contain clinical detail.
        if question != nil { Self.log.debug("consume assistant question") }
        defer { pendingAssistantQuestion = nil }
        return question
    }
}
