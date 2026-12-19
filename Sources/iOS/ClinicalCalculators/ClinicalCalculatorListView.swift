import SwiftUI
import OSLog
import NurseVaultCore

public struct ClinicalCalculatorListView: View {
    @State private var catalog = ClinicalCalculatorCatalog.shared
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
                #if DEBUG
                applyDebugOpen()
                #endif
            }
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