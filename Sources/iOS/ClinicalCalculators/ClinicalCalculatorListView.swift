import SwiftUI
import OSLog
import NurseVaultCore

/// The clinical calculator list, rendered entirely from the native
/// catalog (Part B Phase 3 cutover): every one of the 172 calculators
/// is a pure-Swift `WatchCalculatorSpec`, so there is no HTML/WebView
/// fallback left. `manifest.json` survives only for Merck Manual
/// provenance links (see `ClinicalCalculatorCatalog`).
public struct ClinicalCalculatorListView: View {
    @State private var provenance = ClinicalCalculatorCatalog.shared
    /// Siri/Shortcuts route bus (same instance App Intents enqueue onto).
    @Environment(AppRouter.self) private var router
    @State private var navPath: [WatchCalculatorSpec] = []

    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "ClinicalCalculators")

    public init() {}

    private var sortedSpecs: [WatchCalculatorSpec] {
        WatchCalculatorCatalog.all.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }

    public var body: some View {
        NavigationStack(path: $navPath) {
            List(sortedSpecs) { spec in
                NavigationLink(value: spec) {
                    Text(spec.title)
                }
            }
            .navigationTitle("Clinical Calculators")
            .navigationDestination(for: WatchCalculatorSpec.self) { spec in
                NativeCalculatorDetailView(spec: spec)
                    .task { await IntentDonations.donateCalculator(specID: spec.id) }
                    .toolbar {
                        if let url = provenance.merckPage(forSpecID: spec.id), url.scheme == "https" {
                            ToolbarItem(placement: .automatic) {
                                Link(destination: url) {
                                    Label("Merck Manual source", systemImage: "book")
                                }
                            }
                        }
                    }
            }
            .onAppear {
                provenance.load()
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

    private func consumeCalculatorRoute() {
        guard let specID = router.consumeCalculatorSpecID() else { return }
        openCalculator(specID: specID)
    }

    private func openCalculator(specID: String) {
        if let spec = WatchCalculatorCatalog.all.first(where: { $0.id == specID }) {
            navPath.append(spec)
        } else {
            Self.log.debug("Siri calculator route: unknown spec '\(specID)'")
        }
    }

    #if DEBUG
    /// `-debugCalcOpen <name>`: open the first calculator whose id or
    /// title contains <name> — for headless verification on the
    /// simulator. Inert in Release builds.
    private func applyDebugOpen() {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-debugCalcOpen"), index + 1 < args.count else { return }
        let needle = args[index + 1]
        if let spec = WatchCalculatorCatalog.all.first(where: {
            $0.id.caseInsensitiveCompare(needle) == .orderedSame
                || $0.title.localizedCaseInsensitiveContains(needle)
        }) {
            openCalculator(specID: spec.id)
        } else {
            Self.log.debug("-debugCalcOpen: no calculator matching '\(needle)'")
        }
    }
    #endif
}
