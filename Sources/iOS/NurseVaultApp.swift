import SwiftUI
import NurseVaultCore

@main
struct NurseVaultApp: App {
    #if os(iOS)
    /// Delivers background-URLSession events when the OS relaunches the app
    /// after a model download finished following termination (pause/resume
    /// corrective action — see LIFECYCLE_FMEA.md F-PR-1).
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif

    @State private var library = Library()
    @State private var drugLibrary = DrugLibrary()
    @State private var merckLibrary = MerckTopicLibrary()
    @State private var dsmLibrary = DsmTopicLibrary()
    /// Bundled PDF reference books. Empty (and the Books UI stays hidden)
    /// until a build ships the `Books/` resource — see Sources/iOS/Books/.
    @State private var bookLibrary = PdfBookLibrary()
    /// Versioned professional-use agreement manager. Gates first launch and
    /// re-prompts when the agreement version changes (HAI-DEF §3.1 flow-down).
    ///
    /// MUST be @StateObject, not @State: AgreementManager is a classic
    /// ObservableObject (@Published status), and @State does not observe
    /// ObservableObject classes — only @Observable types. With @State the
    /// App body never invalidates when recordAcceptance() updates status,
    /// so the gate condition below never re-evaluates and the user is stuck
    /// on AgreementView after tapping "I Agree" (fixed 2026-12-08).
    @StateObject private var agreementManager = AgreementManager()
    /// Drives the re-acceptance sheet; set on launch if a newer agreement
    /// version exists than the one last accepted.
    @State private var showingReAcceptance = false

    var body: some Scene {
        WindowGroup {
            Group {
                if agreementManager.requiresAcceptance() {
                    // First launch: blocking professional-use gate.
                    AgreementView()
                } else {
                    RootView()
                        // Re-acceptance prompt when terms changed since last
                        // acceptance. Non-blocking sheet; re-prompts next launch
                        // if dismissed without accepting.
                        .sheet(isPresented: $showingReAcceptance) {
                            AgreementReAcceptanceView()
                        }
                }
            }
            .environmentObject(agreementManager)
            .environment(library)
            .environment(drugLibrary)
            .environment(merckLibrary)
            .environment(dsmLibrary)
            .environment(bookLibrary)
            // Siri/Shortcuts route bus: the same instance App Intents
            // enqueue onto (AppRouter.shared), so a voice request can
            // navigate the UI that is already on screen.
            .environment(AppRouter.shared)
            .onAppear {
                // Ensure default sections exist and write the watch summary
                // immediately so the watch app has data as soon as possible.
                library.ensureDefaultSections()
                library.writeWatchSummaryForced()
                drugLibrary.loadIfNeeded()
                merckLibrary.loadIfNeeded()
                dsmLibrary.loadIfNeeded()
                bookLibrary.loadIfNeeded()
                // Queue the re-acceptance prompt if needed (after the gate check).
                showingReAcceptance = agreementManager.checkForNewVersion()
            }
        }
        #if os(macOS)
        .defaultSize(width: 1100, height: 720)
        #endif
    }
}
