import SwiftUI
import OSLog
import NurseVaultCore

/// One calculator-list destination. Manifest rows (the usual case) render
/// through `ClinicalCalculatorDetailView` (native spec when ported, HTML
/// fallback otherwise); native-only specs with no manifest row at all
/// (e.g. ShockIndex) render their spec directly — Siri's "open
/// ShockIndex" used to dead-end at the list root.
enum CalcDestination: Hashable {
    case manifest(ClinicalCalculator)
    case nativeOnly(WatchCalculatorSpec)
}

public struct ClinicalCalculatorListView: View {
    @State private var catalog = ClinicalCalculatorCatalog.shared
    /// Siri/Shortcuts route bus (same instance App Intents enqueue onto).
    @Environment(AppRouter.self) private var router
    /// Navigation path for the calculator list; also lets the DEBUG
    /// `-debugCalcOpen <name>` launch argument deep-open a specific
    /// calculator (see `applyDebugOpen`).
    @State private var navPath: [CalcDestination] = []

    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "ClinicalCalculators")

    public init() {}

    public var body: some View {
        NavigationStack(path: $navPath) {
            Group {
                if catalog.isLoading {
                    ProgressView()
                } else if let error = catalog.error {
                    VStack {
                        Text("Error loading calculators")
                            .font(.headline)
                        Text(error.localizedDescription)
                            .foregroundColor(.red)
                    }
                } else {
                    List(catalog.calculators) { calculator in
                        NavigationLink(value: CalcDestination.manifest(calculator)) {
                            Text(calculator.title)
                        }
                    }
                }
            }
            .navigationTitle("Clinical Calculators")
            .navigationDestination(for: CalcDestination.self) { destination in
                switch destination {
                case .manifest(let calculator):
                    ClinicalCalculatorDetailView(calculator: calculator)
                case .nativeOnly(let spec):
                    // NativeCalculatorDetailView sets its own title.
                    NativeCalculatorDetailView(spec: spec)
                        .task { await IntentDonations.donateCalculator(specID: spec.id) }
                }
            }
            .onAppear {
                catalog.load()
                // A Siri route may have been enqueued before this view
                // existed (cold launch straight into the intent).
                consumeCalculatorRoute()
                #if DEBUG
                applyDebugOpen()
                #endif
            }
            .onChange(of: router.routeID) { _, _ in
                consumeCalculatorRoute()
            }
        }
    }

    // MARK: - Siri route consumption

    /// Opens the calculator a Siri/Shortcuts intent named. The router's
    /// calculator side channel survives RootView's route consumption —
    /// only this view can map a spec id to a manifest row and push the
    /// stack (mapping lives in NurseVaultCore's `CalculatorManifestMapping`).
    ///
    /// No cold-launch retry is needed (audit 3rd-pass finding 5):
    /// `ClinicalCalculatorCatalog.load()` is synchronous and runs earlier
    /// in this view's `onAppear`, so the manifest is already resident when
    /// this fires. A failed load leaves the list empty and the route simply
    /// does not open — the same outcome as a tap on nothing.
    private func consumeCalculatorRoute() {
        guard let specID = router.consumeCalculatorSpecID() else { return }
        openCalculator(specID: specID)
    }

    private func openCalculator(specID: String) {
        let fileNames = catalog.calculators.map(\.fileName)
        if let fileName = CalculatorManifestMapping.matchingFileName(forSpecID: specID, fileNames: fileNames),
           let calculator = catalog.calculators.first(where: { $0.fileName == fileName }) {
            navPath.append(.manifest(calculator))
            return
        }
        // Native-only extras (e.g. ShockIndex) have no manifest row —
        // open the spec directly instead of dead-ending at the list root.
        if let spec = WatchCalculatorCatalog.all.first(where: { $0.id == specID }) {
            navPath.append(.nativeOnly(spec))
        } else {
            Self.log.debug("Siri calculator route: unknown spec '\(specID)'")
        }
    }

    #if DEBUG
    /// `-debugCalcOpen <text>`: open the first calculator whose title contains
    /// <text> — for headless verification on the simulator (no UI scripting).
    /// Inert in Release builds.
    private func applyDebugOpen() {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-debugCalcOpen"), index + 1 < args.count else { return }
        let needle = args[index + 1]
        // A native spec id opens that spec's manifest row (headless
        // verification of the native set — audit 4th-pass improvement 6);
        // otherwise fall back to a title-fragment match on any row.
        if let spec = WatchCalculatorCatalog.all.first(where: { $0.id.caseInsensitiveCompare(needle) == .orderedSame }) {
            openCalculator(specID: spec.id)
            return
        }
        if let match = catalog.calculators.first(where: { $0.title.localizedCaseInsensitiveContains(needle) }) {
            navPath.append(.manifest(match))
        } else {
            Self.log.debug("-debugCalcOpen: no calculator matching '\(needle)'")
        }
    }
    #endif
}

struct ClinicalCalculatorDetailView: View {
    let calculator: ClinicalCalculator

    /// Native Swift spec for this calculator, when one has been ported.
    /// Ported calculators render natively; unported ones fall back to the
    /// bundled HTML via WKWebView.
    ///
    /// Matching goes through `CalculatorManifestMapping` (case-insensitive
    /// stems + the explicit remaps), never raw id equality: manifest ids
    /// are file names *with extension* ("MELD.htm") while spec ids are bare
    /// stems ("MELD") — the old `$0.id == calculator.id` comparison could
    /// never match, so native-first routing silently never fired on iPhone
    /// (audit 3rd-pass finding 1 / plan Part B Phase 0).
    private var nativeSpec: WatchCalculatorSpec? {
        let specs = WatchCalculatorCatalog.all
        guard let specID = CalculatorManifestMapping.specID(
            forManifestFile: calculator.fileName,
            specIDs: specs.map(\.id)
        ) else { return nil }
        return specs.first { $0.id == specID }
    }

    var body: some View {
        // Group so the donation `.task` below can attach to the whole
        // if/else (ViewBuilder blocks don't accept chained modifiers).
        Group {
            if let spec = nativeSpec {
            NativeCalculatorDetailView(spec: spec)
                // Provenance: the manifest keeps each calculator's live Merck
                // Manual page; surfacing it on the native view keeps the
                // verify-against-source protocol one tap away (audit 4th-pass #7).
                .toolbar {
                    if let url = URL(string: calculator.merckPage), url.scheme == "https" {
                        ToolbarItem(placement: .automatic) {
                            Link(destination: url) {
                                Label("Merck Manual source", systemImage: "book")
                            }
                        }
                    }
                }
            } else {
                #if os(iOS)
                ClinicalCalculatorWebView(fileName: calculator.fileName)
                    .navigationTitle(calculator.title)
                    .navigationBarTitleDisplayMode(.inline)
                #else
                ClinicalCalculatorWebView(fileName: calculator.fileName)
                    .navigationTitle(calculator.title)
                #endif
            }
        }
        // Siri Suggestions: opened native calculators become Siri
        // Suggestions / Spotlight entries (donated once per launch,
        // throttled inside, keyed by spec id). Unported HTML-only rows
        // have no native intent to donate.
        .task {
            if let spec = nativeSpec {
                await IntentDonations.donateCalculator(specID: spec.id)
            }
        }
    }
}