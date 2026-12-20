import Foundation

// MARK: - Scene assessment ("I Need Help" tab)
//
// The deterministic triage engine behind the Assess the Scene wizard.
//
// DESIGN RULE (v5.14.0): the routing decision is made by this pure rule
// tree — never by the on-device LLM. Every answer maps through a fixed,
// unit-tested set of branches; the model is an *optional* walkthrough after
// triage (each result carries an `assistantPrompt` the UI can hand to the
// AI Assistant via `AppRouter`), which keeps model latency and hallucination
// risk out of the critical path. Where the assessment cannot tell, it
// defaults to the safest Code Blue pathway — per BLS, any doubt about
// responsiveness or breathing in an unresponsive patient means start CPR.

/// The patient's age group — the first branch of every pathway, because
/// algorithms and drug dosing differ by age.
public enum PatientAgeGroup: String, CaseIterable, Hashable, Sendable {
    case adult
    case child
    case newborn

    public var displayName: String {
        switch self {
        case .adult: return "Adult"
        case .child: return "Child or infant"
        case .newborn: return "Newborn (first 28 days)"
        }
    }

    /// Noun phrase used inside summaries and AI prompts.
    var nounPhrase: String {
        switch self {
        case .adult: return "adult patient"
        case .child: return "child/infant patient"
        case .newborn: return "newborn patient"
        }
    }
}

/// A yes/no answer with an explicit "not sure" option — the wizard never
/// forces a false binary, and "not sure" routes conservatively.
public enum YesNoCantTell: String, CaseIterable, Hashable, Sendable {
    case yes
    case no
    case cantTell

    public var displayName: String {
        switch self {
        case .yes: return "Yes"
        case .no: return "No"
        case .cantTell: return "Not sure"
        }
    }
}

/// The presenting problem for a patient who *is* responsive.
public enum PresentingComplaint: String, CaseIterable, Hashable, Sendable {
    case troubleBreathing
    case slowHeartRate
    case fastHeartRate
    case strokeSigns
    case seizure
    case infectionSigns
    case shockSigns
    case other

    public var displayName: String {
        switch self {
        case .troubleBreathing: return "Trouble breathing"
        case .slowHeartRate: return "Very slow heart rate (with a pulse)"
        case .fastHeartRate: return "Very fast heart rate (with a pulse)"
        case .strokeSigns: return "Stroke signs"
        case .seizure: return "Seizure"
        case .infectionSigns: return "Possible sepsis / severe infection"
        case .shockSigns: return "Shock signs"
        case .other: return "Something else / not sure"
        }
    }

    /// One-line helper shown under the choice label in the wizard.
    public var hint: String {
        switch self {
        case .troubleBreathing: return "Working hard to breathe, wheezing, gasping, or blue lips"
        case .slowHeartRate: return "Pulse under ~60 with symptoms"
        case .fastHeartRate: return "Racing pulse with symptoms"
        case .strokeSigns: return "Face droop, arm weakness, speech change — note the time last seen normal"
        case .seizure: return "Active over 5 minutes, repeating, or not waking between seizures"
        case .infectionSigns: return "Fever or low temperature, infection signs, confusion, clammy skin"
        case .shockSigns: return "Pale or mottled skin, weak fast pulse, very sleepy"
        case .other: return "Routes to emergency response plus an AI walkthrough"
        }
    }
}

/// The wizard's answers so far. Every field starts nil; `nextStep` decides
/// what to ask (or resolve) from what has been answered.
public struct SceneAssessmentAnswers: Hashable, Sendable {
    public var ageGroup: PatientAgeGroup?
    public var responsive: YesNoCantTell?
    /// Adult/child: "breathing normally?". Newborn: "crying or breathing well?".
    public var breathingNormally: YesNoCantTell?
    public var complaint: PresentingComplaint?

    public init(
        ageGroup: PatientAgeGroup? = nil,
        responsive: YesNoCantTell? = nil,
        breathingNormally: YesNoCantTell? = nil,
        complaint: PresentingComplaint? = nil
    ) {
        self.ageGroup = ageGroup
        self.responsive = responsive
        self.breathingNormally = breathingNormally
        self.complaint = complaint
    }

    /// Applies one wizard choice.
    public mutating func apply(_ mutation: SceneAnswerMutation) {
        switch mutation {
        case .ageGroup(let value): ageGroup = value
        case .responsive(let value): responsive = value
        case .breathingNormally(let value): breathingNormally = value
        case .complaint(let value): complaint = value
        }
    }

    /// Human-readable recap of the answers — quoted in the result's rationale
    /// and in the AI-handoff prompt.
    public var summary: String {
        var parts: [String] = []
        if let ageGroup { parts.append(ageGroup.nounPhrase) }
        if let responsive { parts.append("responsive: \(responsive.displayName.lowercased())") }
        if let breathingNormally {
            parts.append("breathing normally: \(breathingNormally.displayName.lowercased())")
        }
        if let complaint { parts.append("problem: \(complaint.displayName.lowercased())") }
        return parts.isEmpty ? "no answers yet" : parts.joined(separator: ", ")
    }
}

/// The state change one wizard choice makes.
public enum SceneAnswerMutation: Hashable, Sendable {
    case ageGroup(PatientAgeGroup)
    case responsive(YesNoCantTell)
    case breathingNormally(YesNoCantTell)
    case complaint(PresentingComplaint)
}

/// One tappable choice in a wizard question.
public struct SceneChoice: Hashable, Sendable {
    public let label: String
    public let hint: String?
    public let mutation: SceneAnswerMutation

    public init(label: String, hint: String? = nil, mutation: SceneAnswerMutation) {
        self.label = label
        self.hint = hint
        self.mutation = mutation
    }
}

/// One question in the wizard.
public struct SceneQuestion: Identifiable, Hashable, Sendable {
    public let id: String
    public let prompt: String
    public let guidance: String?
    public let choices: [SceneChoice]

    public init(id: String, prompt: String, guidance: String? = nil, choices: [SceneChoice]) {
        self.id = id
        self.prompt = prompt
        self.guidance = guidance
        self.choices = choices
    }
}

/// How urgent the triage result is. Ordered: `.startNow` is the most severe.
/// The UI pairs each level with an icon and a text label (colorblind rule).
public enum SceneUrgency: Int, Comparable, Hashable, Sendable {
    /// Begin the algorithm/CPR immediately — do not wait for help to arrive.
    case startNow = 0
    /// Start supportive care and activate the emergency response now.
    case activateResponse = 1
    /// Continue observing; escalate at the first sign of deterioration.
    case monitor = 2

    public static func < (lhs: SceneUrgency, rhs: SceneUrgency) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    public var displayName: String {
        switch self {
        case .startNow: return "Start Now"
        case .activateResponse: return "Activate Emergency Response"
        case .monitor: return "Monitor — Keep Help Close"
        }
    }

    public var detail: String {
        switch self {
        case .startNow: return "Begin the algorithm immediately — do not wait for help to arrive."
        case .activateResponse: return "Start supportive care and call for help now."
        case .monitor: return "Keep observing; escalate at the first sign of deterioration."
        }
    }
}

/// The wizard's destination for a set of answers: a triage recommendation
/// with immediate actions, an optional deep link into the Code Blue corpus,
/// and a ready-made prompt for the optional AI walkthrough.
public struct SceneTriageResult: Hashable, Sendable {
    public let urgency: SceneUrgency
    public let headline: String
    public let why: String
    public let immediateActions: [String]
    /// `CodeBlueAlgorithm.id` to open, or nil when no built-in algorithm
    /// matches the scenario (the result then escalates instead).
    public let algorithmID: String?
    /// Pre-composed question for the on-device AI Assistant — the UI enqueues
    /// it through `AppRouter` when the user taps "Ask AI".
    public let assistantPrompt: String

    public init(
        urgency: SceneUrgency,
        headline: String,
        why: String,
        immediateActions: [String],
        algorithmID: String?,
        assistantPrompt: String
    ) {
        self.urgency = urgency
        self.headline = headline
        self.why = why
        self.immediateActions = immediateActions
        self.algorithmID = algorithmID
        self.assistantPrompt = assistantPrompt
    }
}

/// What the wizard shows next for the current answers.
public enum SceneStep: Hashable, Sendable {
    case question(SceneQuestion)
    case result(SceneTriageResult)
}

/// The deterministic scene-assessment engine. `nextStep` is a pure function
/// of the answers — no I/O, no model — so every branch is unit-testable and
/// the wizard UI stays a thin renderer.
public enum SceneAssessment {

    /// The next question, or the triage result. Never nil for a well-formed
    /// walk (the answer space is finite and every leaf resolves).
    public static func nextStep(answers: SceneAssessmentAnswers) -> SceneStep? {
        guard let ageGroup = answers.ageGroup else { return .question(ageGroupQuestion) }

        if ageGroup == .newborn {
            // The newborn branch collapses to the NRP hinge: breathing.
            guard let breathing = answers.breathingNormally else {
                return .question(newbornBreathingQuestion)
            }
            switch breathing {
            case .yes: return .result(newbornStableResult(answers))
            case .no, .cantTell: return .result(newbornResuscitationResult(answers))
            }
        }

        guard let responsive = answers.responsive else { return .question(responsiveQuestion) }
        switch responsive {
        case .cantTell:
            // BLS conservative default: cannot establish responsiveness →
            // treat as cardiac arrest. Doubt defaults to the code pathway.
            return .result(cardiacArrestResult(answers, ageGroup: ageGroup))
        case .no:
            guard let breathing = answers.breathingNormally else {
                return .question(breathingQuestion)
            }
            switch breathing {
            case .yes: return .result(unresponsiveBreathingResult(answers, ageGroup: ageGroup))
            case .no, .cantTell: return .result(cardiacArrestResult(answers, ageGroup: ageGroup))
            }
        case .yes:
            guard let complaint = answers.complaint else { return .question(complaintQuestion) }
            return .result(complaintResult(answers, ageGroup: ageGroup, complaint: complaint))
        }
    }

    // MARK: Questions

    private static let ageGroupQuestion = SceneQuestion(
        id: "age-group",
        prompt: "Who are you helping?",
        guidance: "Pick the closest age group — the algorithm and the drug doses depend on it.",
        choices: [
            SceneChoice(label: "Adult", mutation: .ageGroup(.adult)),
            SceneChoice(label: "Child or infant", mutation: .ageGroup(.child)),
            SceneChoice(label: "Newborn (first 28 days)", mutation: .ageGroup(.newborn))
        ]
    )

    private static let responsiveQuestion = SceneQuestion(
        id: "responsive",
        prompt: "Is the patient responsive — awake, talking, or moving when you speak to them and touch them?",
        guidance: "If you truly cannot tell, choose \"Not sure\" — the assessment then defaults to the safest pathway (cardiac arrest).",
        choices: [
            SceneChoice(label: "Yes — awake and aware", mutation: .responsive(.yes)),
            SceneChoice(label: "No — not responsive", mutation: .responsive(.no)),
            SceneChoice(label: "Not sure", mutation: .responsive(.cantTell))
        ]
    )

    private static let breathingQuestion = SceneQuestion(
        id: "breathing",
        prompt: "Are they breathing normally?",
        guidance: "Look, listen, and feel for no more than 10 seconds. Agonal gasps are NOT normal breathing.",
        choices: [
            SceneChoice(label: "Yes — breathing normally", mutation: .breathingNormally(.yes)),
            SceneChoice(label: "No — not breathing or only gasping", mutation: .breathingNormally(.no)),
            SceneChoice(label: "Not sure", mutation: .breathingNormally(.cantTell))
        ]
    )

    private static let newbornBreathingQuestion = SceneQuestion(
        id: "newborn-breathing",
        prompt: "Is the newborn crying or breathing well?",
        guidance: "A healthy newborn should cry or breathe vigorously after drying and stimulation.",
        choices: [
            SceneChoice(label: "Yes — crying or breathing well", mutation: .breathingNormally(.yes)),
            SceneChoice(label: "No — not breathing, gasping, or not sure", mutation: .breathingNormally(.no))
        ]
    )

    private static let complaintQuestion = SceneQuestion(
        id: "complaint",
        prompt: "What is the main problem right now?",
        guidance: "Pick the closest match. \"Something else\" routes to emergency response plus an AI walkthrough — never to a dead end.",
        choices: PresentingComplaint.allCases.map { complaint in
            SceneChoice(
                label: complaint.displayName,
                hint: complaint.hint,
                mutation: .complaint(complaint)
            )
        }
    )

    // MARK: Results

    private static func cardiacArrestResult(
        _ answers: SceneAssessmentAnswers,
        ageGroup: PatientAgeGroup
    ) -> SceneTriageResult {
        let algorithmID: String
        switch ageGroup {
        case .adult: algorithmID = "acls-adult"
        case .child: algorithmID = "pals-pediatric"
        case .newborn: algorithmID = "nrp-neonatal" // unreachable: newborn exits earlier
        }
        let headline = "Cardiac Arrest — \(ageGroup == .adult ? "Adult" : "Child or Infant")"
        return makeResult(
            answers,
            urgency: .startNow,
            headline: headline,
            why: "Reported: \(answers.summary). An unresponsive patient who is not breathing normally — or any doubt about either — is treated as cardiac arrest. Start now; do not wait for help to arrive.",
            immediateActions: [
                "Start high-quality CPR now: push hard and fast (100–120/min), allow full chest recoil, and minimize interruptions.",
                "Send for the AED/defibrillator and the code cart, and activate the emergency response so help is on the way.",
                "Attach the defibrillator and follow its rhythm prompts — clear the patient for every shock.",
                "Give epinephrine and rhythm-specific drugs per the algorithm; open it below for exact doses."
            ],
            algorithmID: algorithmID
        )
    }

    private static func unresponsiveBreathingResult(
        _ answers: SceneAssessmentAnswers,
        ageGroup: PatientAgeGroup
    ) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Unresponsive — But Breathing",
            why: "Reported: \(answers.summary). An unresponsive patient who is breathing still needs urgent evaluation — protect the airway and get help now; be ready to start CPR if breathing stops.",
            immediateActions: [
                "Protect the airway; place in the recovery position if there is no concern for spinal injury.",
                "Stay with the patient and watch breathing continuously.",
                "Activate rapid response or the facility emergency number now.",
                "Check blood glucose quickly if it can be done without delaying help."
            ],
            algorithmID: nil
        )
    }

    private static func newbornStableResult(_ answers: SceneAssessmentAnswers) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .monitor,
            headline: "Newborn — Breathing Well (Routine Care)",
            why: "Reported: \(answers.summary). A crying, breathing well newborn needs routine care — keep the neonatal resuscitation setup ready per facility policy.",
            immediateActions: [
                "Dry the newborn thoroughly, stimulate if needed, and keep skin-to-skin with the mother if possible.",
                "Observe breathing, tone, and color continuously — warming prevents most newborn deterioration.",
                "Keep the neonatal resuscitation equipment charged and ready per facility policy."
            ],
            algorithmID: "peds-quick-reference"
        )
    }

    private static func newbornResuscitationResult(_ answers: SceneAssessmentAnswers) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .startNow,
            headline: "Newborn — Resuscitation (NRP)",
            why: "Reported: \(answers.summary). A newborn who is not breathing, gasping, or uncertain defaults to the neonatal resuscitation pathway — in newborn arrest, ventilation is the priority.",
            immediateActions: [
                "Start positive-pressure ventilation with 100% oxygen — ventilation matters more than compressions in newborn arrest.",
                "Dry, stimulate, and position the airway; clear an obstruction only if visible.",
                "Monitor heart rate; if HR < 60 after ~30 seconds of effective ventilation, start compressions (3:1) with 100% oxygen.",
                "Call for neonatal resuscitation help per facility policy and open the NRP algorithm below."
            ],
            algorithmID: "nrp-neonatal"
        )
    }

    private static func complaintResult(
        _ answers: SceneAssessmentAnswers,
        ageGroup: PatientAgeGroup,
        complaint: PresentingComplaint
    ) -> SceneTriageResult {
        switch (complaint, ageGroup) {
        case (.troubleBreathing, .adult):
            return respiratoryResult(answers, algorithmID: "respiratory-distress", ageName: "Adult")
        case (.troubleBreathing, .child):
            return respiratoryResult(answers, algorithmID: "peds-respiratory-distress", ageName: "Child or Infant")
        case (.slowHeartRate, .adult):
            return bradycardiaResult(answers, algorithmID: "bradycardia")
        case (.slowHeartRate, .child):
            return bradycardiaResult(answers, algorithmID: "peds-bradycardia")
        case (.fastHeartRate, .adult):
            return tachycardiaResult(answers, algorithmID: "tachycardia")
        case (.fastHeartRate, .child):
            return tachycardiaResult(answers, algorithmID: "peds-tachycardia")
        case (.strokeSigns, .adult):
            return strokeResult(answers, algorithmID: "acute-stroke")
        case (.seizure, .child):
            return seizureResult(answers, algorithmID: "peds-status-epilepticus")
        case (.infectionSigns, .adult):
            return sepsisResult(answers, algorithmID: "sepsis")
        case (.shockSigns, .child):
            return shockResult(answers, algorithmID: "peds-shock")
        default:
            // No built-in algorithm matches (e.g. adult seizure, pediatric
            // stroke/sepsis, adult shock) or the user picked "something
            // else": escalate — never a dead end.
            return escalateResult(answers, complaint: complaint)
        }
    }

    private static func respiratoryResult(
        _ answers: SceneAssessmentAnswers,
        algorithmID: String,
        ageName: String
    ) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Respiratory Distress — \(ageName)",
            why: "Reported: \(answers.summary). Breathing difficulty in an awake patient follows the respiratory-distress algorithm while help is summoned — distress can deteriorate into arrest.",
            immediateActions: [
                "Sit the patient upright if tolerated and apply oxygen per facility policy.",
                "Activate rapid response or call for help — do not leave the patient alone.",
                "Watch work of breathing, color, and mental status; fatigue means imminent failure.",
                "Open the algorithm below for assessment steps and treatment."
            ],
            algorithmID: algorithmID
        )
    }

    private static func bradycardiaResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Bradycardia with a Pulse",
            why: "Reported: \(answers.summary). A slow pulse with symptoms can progress to arrest — monitor, support perfusion, and get help now.",
            immediateActions: [
                "Stay with the patient; attach the monitor and check pulse and blood pressure.",
                "Assess perfusion: mental status, skin color, chest pain, and breathing.",
                "Call for help per facility policy — symptomatic bradycardia may need atropine or pacing.",
                "Open the algorithm below for dosing and escalation criteria."
            ],
            algorithmID: algorithmID
        )
    }

    private static func tachycardiaResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Tachycardia with a Pulse",
            why: "Reported: \(answers.summary). A very fast pulse with symptoms can destabilize quickly — instability (chest pain, confusion, low blood pressure) means urgent cardioversion.",
            immediateActions: [
                "Stay with the patient; attach the monitor and confirm the rhythm on a tracing if possible.",
                "Check rate and regularity, blood pressure, and signs of instability.",
                "Call for help per facility policy.",
                "Open the algorithm below for vagal maneuvers, adenosine, and escalation."
            ],
            algorithmID: algorithmID
        )
    }

    private static func strokeResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Possible Stroke — Adult",
            why: "Reported: \(answers.summary). Stroke treatment is time-brain: the clock starts at \"last seen normal\" and every hour of delay costs outcomes.",
            immediateActions: [
                "Note the time the patient was last seen normal — this drives every treatment decision.",
                "Activate the stroke response / rapid response immediately; do not delay for tests.",
                "Keep the patient nothing by mouth (NPO) and check blood glucose if quickly available.",
                "Open the stroke algorithm below for activation and transfer steps."
            ],
            algorithmID: algorithmID
        )
    }

    private static func seizureResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Seizure — Status Epilepticus Watch",
            why: "Reported: \(answers.summary). A seizure lasting 5 minutes or longer — or repeating without recovery — is status epilepticus and needs benzodiazepines per the algorithm, plus help now.",
            immediateActions: [
                "Time the seizure and protect the patient from injury; ease hard objects away.",
                "A seizure over 5 minutes, or repeated seizures without waking between, means activate help now.",
                "Position on the side, apply oxygen per policy; do not restrain or put anything in the mouth.",
                "Open the pediatric status-epilepticus algorithm below for benzodiazepine dosing."
            ],
            algorithmID: algorithmID
        )
    }

    private static func sepsisResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Possible Sepsis — Adult",
            why: "Reported: \(answers.summary). Sepsis outcomes track directly with time to antibiotics and fluids — activate the pathway early rather than waiting for a picture to complete.",
            immediateActions: [
                "Activate the sepsis pathway per facility policy — early antibiotics and fluids change outcomes.",
                "Obtain IV access and be ready with lactate, cultures, and fluid orders per protocol.",
                "Monitor vitals frequently; worsening perfusion means shock — escalate immediately.",
                "Open the sepsis algorithm below for the screening and treatment bundle."
            ],
            algorithmID: algorithmID
        )
    }

    private static func shockResult(_ answers: SceneAssessmentAnswers, algorithmID: String) -> SceneTriageResult {
        makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Shock — Pediatric",
            why: "Reported: \(answers.summary). Pediatric shock compensates then crashes — pale/mottled skin and a weak fast pulse mean fluid resuscitation and help are needed now.",
            immediateActions: [
                "Lay the patient flat (elevate legs if tolerated) and keep them warm.",
                "Apply high-flow oxygen; get IV/IO access ready — two IVs if possible.",
                "Activate rapid response / emergency response now.",
                "Open the shock algorithm below for the weight-based fluid-bolus dosing."
            ],
            algorithmID: algorithmID
        )
    }

    private static func escalateResult(
        _ answers: SceneAssessmentAnswers,
        complaint: PresentingComplaint
    ) -> SceneTriageResult {
        var why = "Reported: \(answers.summary). "
        switch complaint {
        case .strokeSigns:
            why += "There is no built-in pediatric stroke algorithm — activate the emergency response, follow facility protocol, and use the AI walkthrough below."
        case .seizure:
            why += "There is no built-in adult seizure algorithm — activate rapid response, follow facility protocol, and use the AI walkthrough below."
        case .infectionSigns:
            why += "There is no built-in pediatric sepsis algorithm — activate rapid response; if the child shows shock signs (pale/mottled, weak pulse), the pediatric shock tile applies, and the AI walkthrough below can help."
        case .shockSigns:
            why += "There is no built-in adult shock algorithm — activate the emergency response, follow facility protocol, and use the AI walkthrough below."
        case .troubleBreathing, .slowHeartRate, .fastHeartRate, .other:
            why += "This situation does not match a built-in algorithm — escalate and get help rather than waiting alone."
        }
        return makeResult(
            answers,
            urgency: .activateResponse,
            headline: "Unclear Emergency — Activate Response",
            why: why,
            immediateActions: [
                "Stay with the patient and keep them safe — do not leave them alone.",
                "Activate rapid response or the facility emergency number per policy.",
                "Use the AI walkthrough button below: describe what you see and the model helps you think it through.",
                "If the patient deteriorates at any point, rerun the assessment — it defaults to the cardiac-arrest pathway when in doubt."
            ],
            algorithmID: nil
        )
    }

    /// Builds a result with the shared AI-handoff prompt template.
    private static func makeResult(
        _ answers: SceneAssessmentAnswers,
        urgency: SceneUrgency,
        headline: String,
        why: String,
        immediateActions: [String],
        algorithmID: String?
    ) -> SceneTriageResult {
        SceneTriageResult(
            urgency: urgency,
            headline: headline,
            why: why,
            immediateActions: immediateActions,
            algorithmID: algorithmID,
            assistantPrompt: "Scene assessment (Nurse Vault): \(answers.summary). Triage routed this to: \(headline). Walk me through what to do next, step by step, including drug doses, and flag anything I might be missing."
        )
    }
}
