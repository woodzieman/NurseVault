import SwiftUI
import OSLog
import NurseVaultCore

public struct ClinicalCalculatorListView: View {
    @State private var catalog = ClinicalCalculatorCatalog.shared
    /// Siri/Shortcuts route bus (same instance App Intents enqueue onto).
    @Environment(AppRouter.self) private var router
    /// A calculator route that arrived while the manifest was still loading;
    /// opened when the catalog arrives (cold-launch case).
    @State private var pendingCalculatorRetry: String?
    /// Navigation path for the calculator list; also lets the DEBUG
    /// `-debugCalcOpen <name>` launch argument deep-open a specific
    /// calculator (see `applyDebugOpen`).
    @State private var navPath: [ClinicalCalculator] = []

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
                        NavigationLink(value: calculator) {
                            Text(calculator.title)
                        }
                    }
                }
            }
            .navigationTitle("Clinical Calculators")
            .navigationDestination(for: ClinicalCalculator.self) { calculator in
                ClinicalCalculatorDetailView(calculator: calculator)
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
            .onChange(of: catalog.calculators.count) { _, count in
                // Manifest finished loading: open the stashed route.
                guard count > 0, let retry = pendingCalculatorRetry else { return }
                pendingCalculatorRetry = nil
                openCalculator(specID: retry)
            }
        }
    }

    // MARK: - Siri route consumption

    /// Opens the calculator a Siri/Shortcuts intent named. The router's
    /// calculator side channel survives RootView's route consumption —
    /// only this view can map a spec id to a manifest row and push the
    /// stack (mapping lives in NurseVaultCore's `CalculatorManifestMapping`).
    private func consumeCalculatorRoute() {
        guard let specID = router.consumeCalculatorSpecID() else { return }
        if catalog.calculators.isEmpty {
            // Manifest still loading (cold launch): retry when it arrives.
            pendingCalculatorRetry = specID
            return
        }
        openCalculator(specID: specID)
    }

    private func openCalculator(specID: String) {
        let fileNames = catalog.calculators.map(\.fileName)
        guard let fileName = CalculatorManifestMapping.matchingFileName(forSpecID: specID, fileNames: fileNames),
              let calculator = catalog.calculators.first(where: { $0.fileName == fileName })
        else {
            // Native-only extras (e.g. ShockIndex) have no manifest row —
            // stay at the list root rather than dead-end.
            Self.log.debug("Siri calculator route: no manifest row for spec '\(specID)'")
            return
        }
        navPath.append(calculator)
    }

    #if DEBUG
    /// `-debugCalcOpen <text>`: open the first calculator whose title contains
    /// <text> — for headless verification on the simulator (no UI scripting).
    /// Inert in Release builds.
    private func applyDebugOpen() {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-debugCalcOpen"), index + 1 < args.count else { return }
        let needle = args[index + 1]
        if let match = catalog.calculators.first(where: { $0.title.localizedCaseInsensitiveContains(needle) }) {
            navPath.append(match)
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
    private var nativeSpec: WatchCalculatorSpec? {
        WatchCalculatorCatalog.all.first { $0.id == calculator.id }
    }

    var body: some View {
        if let spec = nativeSpec {
            NativeCalculatorDetailView(spec: spec)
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
}