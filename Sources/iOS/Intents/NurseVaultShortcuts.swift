import AppIntents

/// The Siri/Shortcuts gallery: phrases that register Nurse Vault's app
/// intents for voice invocation (plan Part A, Phase 2 item). Parameter
/// interpolation (`\(\.$parameter)`) is the documented App Shortcuts
/// mechanism; keeping the app name in every phrase avoids collisions with
/// other medical references on the device.
struct NurseVaultShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
                intent: OpenDrugCardIntent(),
                phrases: [
                    "Open \(\.$drug) in \(.applicationName)",
                    "Look up \(\.$drug) in \(.applicationName)",
                    "Find \(\.$drug) in \(.applicationName)",
                    "Show \(\.$drug) in \(.applicationName)",
                ],
            shortTitle: "Open Drug Card",
            systemImageName: "pills"
        )
        AppShortcut(
                intent: SearchReferenceIntent(),
                // Free-text String parameters can't be interpolated into
                // phrases (the metadata processor only allows AppEnum /
                // AppEntity there) — Siri prompts for the query after launch.
                phrases: [
                    "Search \(.applicationName)",
                    "Search the references in \(.applicationName)",
                    "Look up references in \(.applicationName)",
                    // Scope-interpolated (§A-R1): the AppEnum parameter is
                    // interpolatable, the free-text query is not — Siri
                    // prompts for the query once the scope is recognized.
                    "Search \(\.$scope) in \(.applicationName)",
                ],
            shortTitle: "Search References",
            systemImageName: "magnifyingglass"
        )
        AppShortcut(
                intent: OpenReferenceSectionIntent(),
                phrases: [
                    "Open \(\.$section) in \(.applicationName)",
                    "Go to \(\.$section) in \(.applicationName)",
                ],
            shortTitle: "Open a Reference",
            systemImageName: "books.vertical"
        )
        AppShortcut(
                intent: OpenCalculatorIntent(),
                phrases: [
                    "Open \(\.$calculator) in \(.applicationName)",
                    "Open the \(\.$calculator) calculator in \(.applicationName)",
                ],
            shortTitle: "Open Calculator",
            systemImageName: "calculator"
        )
        AppShortcut(
                intent: AskAssistantIntent(),
                // Same constraint as search: the question is free text, so
                // the phrase stays static and Siri prompts for it.
                phrases: [
                    "Ask \(.applicationName) a question",
                    "Chat with the AI Assistant in \(.applicationName)",
                    "Ask the AI Assistant in \(.applicationName)",
                ],
            shortTitle: "Ask AI Assistant",
            systemImageName: "sparkles.message"
        )
    }
}
