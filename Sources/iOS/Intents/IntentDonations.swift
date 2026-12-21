import AppIntents
import NurseVaultCore

// MARK: - Siri Suggestions donations (plan Part A)
//
// When the user opens a drug card or a calculator, we donate the matching
// shortcut invocation so iOS can surface it later in Siri Suggestions /
// Spotlight ("epinephrine" → the card, without naming the app). Tapping a
// suggestion re-runs the donated intent, which routes exactly like a voice
// command.
//
// NOTE: the SDK generation in use replaced the old `IntentDonation`
// protocol API with `IntentDonationManager.donate(intent:)` (iOS 16+);
// donations now carry a full intent instance instead of a donation struct.
//
// Donations are fire-and-forget: a failure must never affect the UI. The
// per-process sets keep each entity donated at most once per launch
// (audit 4th-pass improvements 16/18).

@MainActor
enum IntentDonations {
    private static var donatedDrugs: Set<String> = []
    private static var donatedCalculators: Set<String> = []

    /// Donates `OpenDrugCardIntent` for the given card, once per folder per launch.
    static func donateDrug(folderName: String) async {
        guard donatedDrugs.insert(folderName).inserted else { return }
        // The donated intent needs its full entity; the scan is cached, so
        // this is a dictionary hit in practice.
        let candidates = await DrugNameIndex.shared.candidates()
        guard let candidate = candidates.first(where: { $0.folderName == folderName }) else { return }
        let entity = DrugEntity(
            folderName: candidate.folderName,
            drugName: candidate.drugName,
            brandNames: candidate.brandNames
        )
        // Intents are system-constructed (their @Parameter wrapper init is
        // not user-callable); AppIntent requires a no-arg init(), so build
        // the instance and assign the entity through the wrapper's setter.
        let intent = OpenDrugCardIntent()
        intent.drug = entity
        _ = try? await IntentDonationManager.shared.donate(intent: intent)
    }

    /// Donates `OpenCalculatorIntent` for the given spec, once per spec id
    /// per launch. Keyed by spec id, not title: manifest row titles differ
    /// from spec titles for remapped specs ("Mean Vascular Pressure…" vs
    /// "Mean Arterial Pressure", the two Watson rows vs one spec), so a
    /// title lookup silently never donated those calculators.
    static func donateCalculator(specID: String) async {
        guard donatedCalculators.insert(specID).inserted else { return }
        guard let spec = WatchCalculatorCatalog.all.first(where: { $0.id == specID }) else { return }
        let entity = CalculatorEntity(id: spec.id, title: spec.title)
        let intent = OpenCalculatorIntent()
        intent.calculator = entity
        _ = try? await IntentDonationManager.shared.donate(intent: intent)
    }
}
