import Foundation

// MARK: - "I Need Help" content
//
// The data behind the dedicated emergency-support tab: a grid of one-tap
// emergency tiles (each deep-links into the built-in Code Blue algorithm
// corpus) plus short checklists for the non-code emergencies a nurse faces
// on a unit. Pure data — like `CodeBlueContent`, deliberately free of SwiftUI
// so the watch and any future surface can reuse it.

/// A short, standard checklist for a non-code emergency (needlestick
/// exposure, fire response, behavioral emergency).
public struct EmergencyChecklist: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let steps: [String]
    /// Closing caveat — these checklists are general guidance and never
    /// replace facility protocol.
    public let note: String?

    public init(
        id: String,
        title: String,
        summary: String,
        steps: [String],
        note: String? = nil
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.steps = steps
        self.note = note
    }
}

/// Visual tint bucket for a tile. Core stays free of SwiftUI; the app maps
/// each bucket to a `Color`. Per the design system's colorblind rule, tint
/// is always paired with an icon and a text label — never the only signal.
public enum NeedHelpTileTint: String, CaseIterable, Hashable, Sendable {
    case red
    case orange
    case blue
    case purple
    case teal
    case green
}

/// One tile on the "I Need Help" landing grid. A tile opens either a Code
/// Blue algorithm (`algorithmID`) or a non-code checklist (`checklistID`) —
/// exactly one of the two is non-nil (enforced by tests).
public struct NeedHelpTile: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    /// SF Symbol name (verified against the iOS 17 symbol set).
    public let symbolName: String
    public let tint: NeedHelpTileTint
    public let algorithmID: String?
    public let checklistID: String?

    public init(
        id: String,
        title: String,
        subtitle: String,
        symbolName: String,
        tint: NeedHelpTileTint,
        algorithmID: String? = nil,
        checklistID: String? = nil
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.symbolName = symbolName
        self.tint = tint
        self.algorithmID = algorithmID
        self.checklistID = checklistID
    }
}

/// The built-in "I Need Help" content: emergency tiles routed into the Code
/// Blue algorithm corpus, plus the non-code emergency checklists.
public enum NeedHelpContent {

    // MARK: Non-code checklists

    public static let needlestick = EmergencyChecklist(
        id: "needlestick",
        title: "Needlestick or Blood/Body-Fluid Exposure",
        summary: "Immediate steps after a sharps or body-fluid exposure. Time matters: post-exposure prophylaxis works best when started within hours.",
        steps: [
            "Stay calm. Wash the exposure site with soap and running water; flush mucous membranes (eyes, nose, mouth) with water or saline.",
            "Do not squeeze the wound, and do not apply bleach or other caustic agents to it.",
            "Report immediately to your charge nurse or supervisor and follow the facility's exposure-reporting policy.",
            "Contact occupational health or the emergency department for baseline testing and post-exposure prophylaxis (PEP) evaluation as soon as possible — HIV PEP is ideally started within hours.",
            "Record the time of exposure, the type (needle, sharps, splash), the body site, and anything known about the source patient for follow-up testing."
        ],
        note: "General guidance only — testing schedules and PEP regimens are set by your facility's occupational-health service. Follow facility protocol."
    )

    public static let fireRace = EmergencyChecklist(
        id: "fire-race",
        title: "Fire or Smoke in the Facility (R.A.C.E.)",
        summary: "The standard hospital fire-response sequence, in order.",
        steps: [
            "R — Rescue: move anyone in immediate danger from the fire area if you can do so safely.",
            "A — Alarm: activate the fire alarm and call the facility emergency number (or 911) per policy. Close doors behind you as you leave.",
            "C — Contain: close doors and windows to contain smoke and fire. Shut off oxygen at the bedside only if it is safe and policy allows.",
            "E — Extinguish or Evacuate: extinguish only if the fire is small and contained and you are trained — use PASS (Pull, Aim, Squeeze, Sweep). Otherwise evacuate per the fire plan.",
            "Proceed to your assigned assembly area, report missing or unaccounted-for patients and staff to fire responders, and do not re-enter until cleared."
        ],
        note: "Follow your facility's fire plan — evacuation routes and assembly areas vary by building."
    )

    public static let behavioralEmergency = EmergencyChecklist(
        id: "behavioral-emergency",
        title: "Agitated or Violent Patient",
        summary: "Protect yourself and others first — de-escalation only works when you are safe.",
        steps: [
            "Do not engage alone — call for help (security, rapid response, or the facility emergency number) before approaching.",
            "Keep a clear exit path for yourself; never block the patient's only way out.",
            "Maintain a safe distance (about two arm lengths), stay at an angle rather than face-to-face, and keep your hands visible and relaxed.",
            "Use a calm, low voice; introduce yourself; offer choices; remove triggers or objects if you can do so safely. Do not argue or make demands.",
            "If violence becomes imminent, leave, lock the door, and use your panic button or the facility emergency number.",
            "Afterwards: document the event, report per policy, and arrange debriefing and follow-up for staff."
        ],
        note: "Restraint, seclusion, and emergency medications follow facility protocol and orders — this list is not a substitute for your facility's training."
    )

    /// Every built-in non-code checklist, in display order.
    public static let checklists: [EmergencyChecklist] = [
        needlestick, fireRace, behavioralEmergency
    ]

    // MARK: Tiles

    /// Every tile on the landing grid, in display order: the cardiac-arrest
    /// defaults first, then breathing, rhythms, neuro, medical, the pediatric
    /// quick reference, and finally the non-code checklists.
    public static let tiles: [NeedHelpTile] = [
        NeedHelpTile(
            id: "cardiac-arrest-adult",
            title: "Cardiac Arrest — Adult",
            subtitle: "Unresponsive, not breathing — start CPR and the ACLS algorithm",
            symbolName: "heart.circle.fill",
            tint: .red,
            algorithmID: "acls-adult"
        ),
        NeedHelpTile(
            id: "cardiac-arrest-child",
            title: "Cardiac Arrest — Child/Infant",
            subtitle: "Unresponsive, not breathing — start CPR and the PALS algorithm",
            symbolName: "heart.fill",
            tint: .red,
            algorithmID: "pals-pediatric"
        ),
        NeedHelpTile(
            id: "newborn-resuscitation",
            title: "Newborn Resuscitation",
            subtitle: "Newborn not breathing or gasping — the NRP algorithm",
            symbolName: "figure.and.child.holdinghands",
            tint: .red,
            algorithmID: "nrp-neonatal"
        ),
        NeedHelpTile(
            id: "breathing-adult",
            title: "Breathing Problems — Adult",
            subtitle: "Working hard to breathe, wheezing, or gasping",
            symbolName: "wind",
            tint: .blue,
            algorithmID: "respiratory-distress"
        ),
        NeedHelpTile(
            id: "breathing-child",
            title: "Breathing Problems — Child",
            subtitle: "Retractions, grunting, nasal flaring, or fatigue",
            symbolName: "lungs.fill",
            tint: .blue,
            algorithmID: "peds-respiratory-distress"
        ),
        NeedHelpTile(
            id: "bradycardia-adult",
            title: "Slow Heart Rate — Adult",
            subtitle: "Pulse present but slow, with symptoms",
            symbolName: "tortoise.fill",
            tint: .teal,
            algorithmID: "bradycardia"
        ),
        NeedHelpTile(
            id: "bradycardia-child",
            title: "Slow Heart Rate — Child",
            subtitle: "Pulse present but slow, with symptoms",
            symbolName: "tortoise.fill",
            tint: .teal,
            algorithmID: "peds-bradycardia"
        ),
        NeedHelpTile(
            id: "tachycardia-adult",
            title: "Fast Heart Rate — Adult",
            subtitle: "Pulse present but very fast",
            symbolName: "hare.fill",
            tint: .teal,
            algorithmID: "tachycardia"
        ),
        NeedHelpTile(
            id: "tachycardia-child",
            title: "Fast Heart Rate — Child",
            subtitle: "Pulse present but very fast",
            symbolName: "hare.fill",
            tint: .teal,
            algorithmID: "peds-tachycardia"
        ),
        NeedHelpTile(
            id: "stroke-adult",
            title: "Stroke Signs — Adult",
            subtitle: "Face droop, arm weakness, or speech change",
            symbolName: "brain.fill",
            tint: .purple,
            algorithmID: "acute-stroke"
        ),
        NeedHelpTile(
            id: "seizure-child",
            title: "Seizure — Child",
            subtitle: "Active over 5 minutes or repeating",
            symbolName: "bolt.fill",
            tint: .purple,
            algorithmID: "peds-status-epilepticus"
        ),
        NeedHelpTile(
            id: "sepsis-adult",
            title: "Sepsis — Adult",
            subtitle: "Infection with deteriorating vitals",
            symbolName: "thermometer.medium",
            tint: .orange,
            algorithmID: "sepsis"
        ),
        NeedHelpTile(
            id: "shock-child",
            title: "Shock — Child",
            subtitle: "Pale or mottled skin, weak fast pulse",
            symbolName: "drop.circle.fill",
            tint: .red,
            algorithmID: "peds-shock"
        ),
        NeedHelpTile(
            id: "peds-quick-reference",
            title: "Peds Quick Reference",
            subtitle: "Weights, doses, and vitals at a glance",
            symbolName: "star.circle",
            tint: .green,
            algorithmID: "peds-quick-reference"
        ),
        NeedHelpTile(
            id: "needlestick",
            title: "Needlestick Exposure",
            subtitle: "Wash, report, and get evaluated for PEP",
            symbolName: "syringe",
            tint: .green,
            checklistID: "needlestick"
        ),
        NeedHelpTile(
            id: "fire",
            title: "Fire or Smoke",
            subtitle: "R.A.C.E. — Rescue, Alarm, Contain, Extinguish",
            symbolName: "flame.fill",
            tint: .red,
            checklistID: "fire-race"
        ),
        NeedHelpTile(
            id: "behavioral",
            title: "Agitated Patient",
            subtitle: "Safety first — de-escalate and get help",
            symbolName: "person.crop.circle.badge.exclamationmark",
            tint: .orange,
            checklistID: "behavioral-emergency"
        )
    ]

    // MARK: Resolvers

    /// The Code Blue algorithm a tile opens, or nil for checklist tiles
    /// (and for an unknown algorithm id — tests guarantee that never ships).
    public static func algorithm(for tile: NeedHelpTile) -> CodeBlueAlgorithm? {
        guard let algorithmID = tile.algorithmID else { return nil }
        return algorithm(id: algorithmID)
    }

    /// The built-in algorithm with this id.
    public static func algorithm(id: String) -> CodeBlueAlgorithm? {
        CodeBlueContent.allAlgorithms.first { $0.id == id }
    }

    /// The built-in checklist with this id.
    public static func checklist(id: String) -> EmergencyChecklist? {
        checklists.first { $0.id == id }
    }
}
