import Foundation

/// A single drug dose used during a resuscitation algorithm.
public struct CodeBlueDrugDose: Hashable, Sendable {
    public let name: String
    public let dose: String
    public let route: String
    public let note: String?

    public init(name: String, dose: String, route: String, note: String? = nil) {
        self.name = name
        self.dose = dose
        self.route = route
        self.note = note
    }
}

/// One resuscitation algorithm — ACLS for adults or PALS for pediatrics —
/// with its care steps and the drug dosing used during the algorithm.
public struct CodeBlueAlgorithm: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let summary: String
    public let steps: [String]
    public let drugs: [CodeBlueDrugDose]
    /// Guideline citation shown at the bottom of the seeded vault document.
    public let source: String

    public init(
        id: String,
        title: String,
        summary: String,
        source: String = "American Heart Association. Guidelines for CPR and ECC (2025).",
        steps: [String],
        drugs: [CodeBlueDrugDose]
    ) {
        self.id = id
        self.title = title
        self.summary = summary
        self.source = source
        self.steps = steps
        self.drugs = drugs
    }

    /// The plain-text body used for the built-in vault document seeded into
    /// the "Code Blue" section.
    public var documentBody: String {
        var lines: [String] = [title, "", summary, "", "Algorithm:"]
        steps.enumerated().forEach { index, step in
            lines.append("\(index + 1). \(step)")
        }
        lines.append("")
        lines.append("Drug Doses:")
        drugs.forEach { drug in
            var line = "- \(drug.name): \(drug.dose) \(drug.route)"
            if let note = drug.note, !note.isEmpty {
                line += " — \(note)"
            }
            lines.append(line)
        }
        lines.append("")
        lines.append("Source: \(source)")
        return lines.joined(separator: "\n")
    }
}

/// Citation used by the pediatric and neonatal algorithms, which follow the
/// 2025 AHA/AAP joint guidelines for CPR and ECC (PALS, BLS, and NRP).
private let pedsSource = "American Heart Association & American Academy of Pediatrics. Guidelines for CPR and ECC (2025)."

/// The built-in Code Blue resuscitation content: the ACLS and PALS algorithms
/// with the drug dosing used during those algorithms.
///
/// Plain text on purpose — the Library seeds this into the user's "Code Blue"
/// vault section as built-in documents, so the content travels through the same
/// offline-first vault (and private CloudKit sync) as everything else.
public enum CodeBlueContent {

    /// Adult Advanced Life Support for cardiac arrest.
    public static let adultACLS = CodeBlueAlgorithm(
        id: "acls-adult",
        title: "ACLS Algorithm — Adult Cardiac Arrest",
        summary: "2025 American Heart Association adult advanced life support for cardiac arrest: high-quality CPR, defibrillation for shockable rhythms, and vasopressor therapy.",
        steps: [
            "Start high-quality CPR: begin bag-mask ventilation with oxygen and attach the cardiac monitor/defibrillator.",
            "Confirm the rhythm; if shockable (VF/pVT), defibrillate. Use a single-shock approach with immediate CPR rather than stacked shocks.",
            "Perform CPR for 2 minutes, then check the rhythm. Give IV/IO access. Give epinephrine 1 mg every 3 to 5 minutes. Consider an advanced airway and capnography.",
            "If the rhythm remains shockable, defibrillate and repeat the 2-minute CPR cycle with epinephrine every 3 to 5 minutes.",
            "For refractory VF/pVT after repeated defibrillation, amiodarone or lidocaine may be considered.",
            "For asystole or PEA, give epinephrine as soon as feasible; give epinephrine every 3 to 5 minutes.",
            "For an advanced airway, provide continuous compressions with 1 breath every 6 seconds; confirm placement with capnography."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "1 mg",
                route: "IV/IO",
                note: "Give during cardiac arrest; in nonshockable rhythms as soon as feasible, in shockable rhythms after initial defibrillation attempts fail. Give every 3 to 5 minutes. Do not use high-dose epinephrine routinely; vasopressin is not a substitute for epinephrine."
            ),
            CodeBlueDrugDose(
                name: "Amiodarone",
                dose: "300 mg IV bolus, then 150 mg IV",
                route: "IV",
                note: "For refractory VF/pVT; or lidocaine 1 to 1.5 mg/kg IV then 0.5 to 0.75 mg/kg IV."
            ),
            CodeBlueDrugDose(
                name: "Lidocaine",
                dose: "1 to 1.5 mg/kg IV bolus, then 0.5 to 0.75 mg/kg IV",
                route: "IV",
                note: "Alternative to amiodarone for refractory shockable rhythms."
            ),
            CodeBlueDrugDose(
                name: "Atropine",
                dose: "1 mg IV bolus",
                route: "IV",
                note: "Repeat every 3 to 5 minutes; maximum total dose 3 mg."
            )
        ]
    )

    /// Pediatric Advanced Life Support for cardiac arrest.
    public static let pediatricPALS = CodeBlueAlgorithm(
        id: "pals-pediatric",
        title: "PALS Algorithm — Pediatric Cardiac Arrest",
        summary: "2025 American Heart Association pediatric advanced life support for infants and children in cardiac arrest: weight-based defibrillation dosing and epinephrine-based vasopressor therapy.",
        steps: [
            "Start age- and weight-appropriate high-quality CPR; begin bag-mask ventilation with oxygen and attach the cardiac monitor/defibrillator.",
            "For a shockable rhythm, deliver the first shock at 2 J/kg; subsequent shocks at 4 J/kg, not exceeding 10 J/kg or the adult dose.",
            "Perform CPR for 2 minutes, then check the rhythm. Give IV/IO access. Give epinephrine 0.01 mg/kg IV/IO every 3 to 5 minutes. Consider an advanced airway and capnography.",
            "If the rhythm remains shockable, deliver further shocks per the dosing sequence.",
            "For refractory shockable rhythms, give amiodarone 5 mg/kg IV/IO or lidocaine 1 mg/kg IV/IO.",
            "For asystole or PEA, give epinephrine as soon as feasible; give epinephrine every 3 to 5 minutes.",
            "For an advanced airway, provide continuous compressions with age-based breaths every 2 to 3 seconds."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "0.01 mg/kg IV/IO (0.1 mg/mL concentration), maximum 1 mg",
                route: "IV/IO",
                note: "Give every 3 to 5 minutes; endotracheal dose 0.1 mg/kg if an endotracheal tube is in place. For symptomatic bradycardia, initial dose 0.1 mg/kg, repeat at 0.2 mg/kg."
            ),
            CodeBlueDrugDose(
                name: "Amiodarone",
                dose: "5 mg/kg IV/IO bolus, maximum 300 mg",
                route: "IV/IO",
                note: "May repeat for pulseless VT or refractory rhythms; or lidocaine 1 mg/kg IV/IO."
            ),
            CodeBlueDrugDose(
                name: "Lidocaine",
                dose: "1 mg/kg IV/IO",
                route: "IV/IO",
                note: "Alternative to amiodarone for refractory shockable rhythms."
            ),
            CodeBlueDrugDose(
                name: "Atropine",
                dose: "0.02 mg/kg IV/IO, minimum 0.1 mg, maximum single dose 0.5 mg",
                route: "IV/IO",
                note: "Repeat once for symptomatic bradycardia."
            )
        ]
    )

    /// Adult respiratory distress evaluation and management.
    public static let respiratoryDistress = CodeBlueAlgorithm(
        id: "respiratory-distress",
        title: "Respiratory Distress — Adult",
        summary: "Systematic approach to the acutely dyspneic adult: rapid triage, oxygenation, and targeted therapy based on the most likely cause (COPD, asthma, CHF, pneumonia, PE, anaphylaxis, tension pneumothorax).",
        steps: [
            "Immediate assessment: airway patency, respiratory rate, oxygen saturation, mental status, work of breathing (retractions, accessory muscles).",
            "Apply oxygen to maintain SpO2 92-96%. Consider BiPAP for COPD exacerbation or cardiogenic pulmonary edema.",
            "Obtain IV access and place cardiac monitor. Draw stat ABG/VBG if indicated.",
            "COPD exacerbation: nebulized albuterol/ipratropium; systemic corticosteroids (methylprednisolone 40-60 mg IV or prednisone 40-50 mg PO).",
            "Asthma exacerbation: nebulized albuterol 2.5 mg (repeat q20min x3); magnesium sulfate 2 g IV; systemic corticosteroids.",
            "Cardiogenic pulmonary edema: BiPAP; IV furosemide 40 mg; nitroglycerin spray 0.4 mg SL (repeat q5min, max 3 if SBP > 100).",
            "Anaphylaxis: IM epinephrine 0.3-0.5 mg anterolateral thigh; IV fluids 1-2 L crystalloid.",
            "Tension pneumothorax: immediate needle decompression 5th ICS midclavicular line; follow with tube thoracostomy.",
            "PE suspected: D-dimer if low probability; CT angiography if high probability; anticoagulate if confirmed."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Oxygen",
                dose: "Titrate to SpO2 92-96%",
                route: "Various",
                note: "Target 88-92% in known COPD with chronic CO2 retention."
            ),
            CodeBlueDrugDose(
                name: "Albuterol",
                dose: "2.5 mg",
                route: "Nebulized",
                note: "Repeat q20min x3 for asthma/COPD. Add ipratropium 0.5 mg. Continuous nebulization for severe cases."
            ),
            CodeBlueDrugDose(
                name: "Ipratropium",
                dose: "0.5 mg",
                route: "Nebulized",
                note: "Combine with albuterol for COPD exacerbation."
            ),
            CodeBlueDrugDose(
                name: "Methylprednisolone",
                dose: "40-60 mg",
                route: "IV",
                note: "Systemic corticosteroids for COPD/asthma. Alternative: prednisone 40-50 mg PO."
            ),
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "0.3-0.5 mg (1 mg/mL)",
                route: "IM",
                note: "Anterolateral thigh for anaphylaxis. Repeat q5-15min. Do NOT delay for other treatments."
            ),
            CodeBlueDrugDose(
                name: "Furosemide",
                dose: "40 mg (or 2x maintenance dose)",
                route: "IV",
                note: "For cardiogenic pulmonary edema. May repeat. Caution in hypotensive patients."
            ),
            CodeBlueDrugDose(
                name: "Nitroglycerin",
                dose: "0.4 mg SL spray",
                route: "SL spray",
                note: "Repeat q5min x3 if SBP > 100. For pulmonary edema or ACS. Avoid in RV infarct/PDE5 inhibitor use."
            ),
            CodeBlueDrugDose(
                name: "Magnesium Sulfate",
                dose: "2 g IV over 20min",
                route: "IV",
                note: "For severe asthma unresponsive to initial nebulized therapy."
            ),
            CodeBlueDrugDose(
                name: "Heparin",
                dose: "80 units/kg bolus, then 18 units/kg/hr infusion",
                route: "IV",
                note: "For confirmed PE. Adjust to aPTT or anti-Xa. Alternative: enoxaparin 1 mg/kg SC BID."
            )
        ]
    )

    /// Adult tachycardia evaluation (narrow QRS vs wide QRS).
    public static let tachycardia = CodeBlueAlgorithm(
        id: "tachycardia",
        title: "Tachycardia Evaluation — Adult",
        summary: "Algorithm for stable and unstable tachycardia: narrow-complex (SVT, AFib/AFlutter, sinus tachycardia) vs wide-complex (VT, SVT with aberrancy), guided by stability and QRS width.",
        steps: [
            "Assess stability: hypotension, altered mental status, chest pain, shock, heart failure. Unstable → immediate synchronized cardioversion.",
            "Obtain 12-lead ECG. Note QRS width: narrow (< 120 ms) vs wide (≥ 120 ms). Determine rhythm: regular or irregular.",
            "Unstable narrow-complex: synchronized cardioversion 50-100 J. If unsuccessful, escalate to 200 J or higher.",
            "Stable SVT: vagal maneuvers (modified Valsalva). If unsuccessful, adenosine 6 mg rapid IV push; if no change, 12 mg rapid IV push. May repeat 12 mg once.",
            "Atrial fibrillation/flutter (stable): rate control with diltiazem 0.25 mg/kg IV over 2min; if no response, repeat 0.35 mg/kg. Alternatively metoprolol 5 mg IV q5min (max 15 mg). If rapid rate with WPW → contraindicate AV nodal blockers; use procainamide or electrical cardioversion.",
            "Unstable wide-complex: synchronized cardioversion 100 J (biphasic). If monomorphic VT confirmed, consider procainamide 20 mg/min (max 17 mg/kg) or amiodarone 150 mg IV over 10min.",
            "Polymorphic VT/torsades: IV magnesium 2 g over 1-2min. Correct potassium and magnesium. Discontinue QT-prolonging agents. Temporary pacing if bradycardia-dependent."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Adenosine",
                dose: "6 mg rapid IV push, then 12 mg if no change, then 12 mg once",
                route: "IV (follow with 20 mL saline flush, elevate arm)",
                note: "For stable narrow-complex tachycardia. Transient asystole/flush common. Do NOT use in 2nd/3rd degree AV block without pacemaker."
            ),
            CodeBlueDrugDose(
                name: "Diltiazem",
                dose: "0.25 mg/kg IV over 2min, then 0.35 mg/kg if needed",
                route: "IV",
                note: "Rate control in AFib/flutter. Avoid in HFrEF (LVEF < 40%)."
            ),
            CodeBlueDrugDose(
                name: "Metoprolol",
                dose: "5 mg IV over 2min, repeat q5min (max 15 mg)",
                route: "IV",
                note: "Alternative rate control. Avoid in decompensated HF or bronchospasm."
            ),
            CodeBlueDrugDose(
                name: "Procainamide",
                dose: "20-50 mg/min IV (max 17 mg/kg)",
                route: "IV",
                note: "Stable monomorphic VT or SVT with WPW. Monitor BP — can cause hypotension and QT prolongation."
            ),
            CodeBlueDrugDose(
                name: "Amiodarone",
                dose: "150 mg IV over 10min",
                route: "IV",
                note: "Stable polymorphic VT or wide-complex tachycardia of uncertain origin."
            ),
            CodeBlueDrugDose(
                name: "Magnesium Sulfate",
                dose: "2 g over 1-2min",
                route: "IV",
                note: "First-line for torsades de pointes. Also useful in alcohol-withdrawal tachycardia."
            )
        ]
    )

    /// Adult bradycardia with pulse algorithm.
    public static let bradycardia = CodeBlueAlgorithm(
        id: "bradycardia",
        title: "Bradycardia with Pulse — Adult",
        summary: "2025 AHA adult bradycardia algorithm: identify underlying cause, then apply pharmacologic therapy (atropine → transcutaneous pacing → dopamine/epinephrine infusion) for symptomatic bradycardia.",
        steps: [
            "Assess: heart rate < 50 bpm with signs of poor perfusion (hypotension, altered mental status, shock, ischemic chest discomfort, acute heart failure).",
            "Obtain 12-lead ECG. Identify rhythm: sinus bradycardia, sinus arrest, 1st/2nd/3rd degree AV block, junctional rhythm, ventricular escape.",
            "If symptomatic: prepare transcutaneous pacing pads. Establish IV access. Monitor continuously.",
            "Administer atropine 0.5 mg IV/IO every 3 to 5 minutes (maximum 3 mg). For organophosphate/nerve agent exposure, use larger atropine doses (2-5 mg).",
            "If atropine ineffective → transcutaneous pacing. Alternative: dopamine infusion 5-20 mcg/kg/min or epinephrine infusion 2-10 mcg/min.",
            "Consider magnesium 1-2 g IV for torsades or digitalis toxicity.",
            "Reverse the underlying cause: hypoxia (oxygenate), hypovolemia (IV fluids), hypoglycemia (glucose), hypothermia (warm), toxins (specific antidotes), tension pneumothorax (decompress), cardiac tamponade (pericardiocentesis)."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Atropine",
                dose: "0.5 mg IV/IO every 3-5 min (max 3 mg)",
                route: "IV/IO",
                note: "Symptomatic sinus bradycardia or AV nodal block. Higher doses (2-5 mg) for organophosphate/nerve agent exposure."
            ),
            CodeBlueDrugDose(
                name: "Dopamine",
                dose: "5-20 mcg/kg/min infusion",
                route: "IV infusion",
                note: "Alternative to pacing when atropine fails. Titrate to hemodynamic response."
            ),
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "2-10 mcg/min infusion",
                route: "IV infusion",
                note: "Alternative to pacing. Titrate to heart rate and blood pressure."
            ),
            CodeBlueDrugDose(
                name: "Magnesium Sulfate",
                dose: "1-2 g IV over 5-60min",
                route: "IV",
                note: "For torsades de pointes or digitalis-associated arrhythmias."
            )
        ]
    )

    /// Acute stroke evaluation (including tPA/thrombectomy eligibility).
    public static let acuteStroke = CodeBlueAlgorithm(
        id: "acute-stroke",
        title: "Acute Stroke — Adult",
        summary: "2025 AHA/ASA acute ischemic stroke guidelines: rapid identification (FAST), non-contrast CT to rule out hemorrhage, time-based decision for IV thrombolysis (alteplase 0.9 mg/kg within 4.5 hours or tenecteplase 0.25 mg/kg within 6 hours), and endovascular thrombectomy for large vessel occlusion (within 6-24 hours with perfusion imaging).",
        steps: [
            "Identify stroke using FAST (Face drooping, Arm weakness, Speech difficulty, Time to call 911). Note exact time symptoms began (last known well time).",
            "Immediate non-contrast head CT within 20 minutes. Determine hemorrhagic vs ischemic stroke.",
            "If ischemic and last known well < 4.5 hours: IV alteplase 0.9 mg/kg (max 90 mg) — 10% bolus over 1min, then 90% over 60min. OR tenecteplase 0.25 mg/kg (max 25 mg) single IV bolus within 6 hours.",
            "Check blood glucose. Treat hypoglycemia (50% dextrose 25g IV). Target glucose 140-180 mg/dL.",
            "Check blood pressure: if ≥ 185/110 mmHg, lower with nicardipine, labetalol, or clevidipine to < 185/110 before tPA. Target < 180/105 during and after tPA.",
            "If LVO suspected: CT angiography. If within 6 hours → mechanical thrombectomy. If 6-24 hours with favorable perfusion imaging (DAWN/DEFUSE-3) → thrombectomy.",
            "If tPA contraindicated: aspirin 162-325 mg within 24-48 hours (hold for 24 hours after tPA). Admit to stroke unit. Identify and treat underlying cause."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Alteplase (tPA)",
                dose: "0.9 mg/kg (max 90 mg) — 10% bolus, 90% over 60min",
                route: "IV",
                note: "Must be given within 4.5 hours of symptom onset. Check contraindications: recent surgery, bleeding diathesis, BP > 185/110."
            ),
            CodeBlueDrugDose(
                name: "Tenecteplase",
                dose: "0.25 mg/kg (max 25 mg) as single bolus",
                route: "IV",
                note: "Alternative to alteplase. Must be given within 6 hours of onset. May be used as bridge to thrombectomy."
            ),
            CodeBlueDrugDose(
                name: "Nicardipine",
                dose: "5 mg/hr IV, titrate by 2.5 mg/hr q5-15min (max 15 mg/hr)",
                route: "IV infusion",
                note: "For BP lowering prior to tPA. Target < 185/110 mmHg."
            ),
            CodeBlueDrugDose(
                name: "Labetalol",
                dose: "10-20 mg IV over 2min, repeat 20-40 mg q10min (max 300 mg)",
                route: "IV",
                note: "For BP lowering. Avoid in asthma, heart block, or decompensated HF."
            ),
            CodeBlueDrugDose(
                name: "Dextrose 50%",
                dose: "25 g IV (50 mL of D50W)",
                route: "IV",
                note: "For hypoglycemia (< 60 mg/dL). Confirm with point-of-care glucose."
            ),
            CodeBlueDrugDose(
                name: "Aspirin",
                dose: "162-325 mg PO",
                route: "PO",
                note: "Within 24-48 hours for non-thrombolysed ischemic stroke. Hold 24 hours after tPA."
            )
        ]
    )

    /// Sepsis and septic shock early goal-directed therapy (SSC 2021).
    public static let sepsis = CodeBlueAlgorithm(
        id: "sepsis",
        title: "Sepsis & Septic Shock — Adult",
        summary: "2021 Surviving Sepsis Campaign bundles: rapid recognition (qSOFA/SIRS), early antibiotic administration within 1 hour, lactate measurement, blood cultures before antibiotics, and hemodynamic support with IV fluids and vasopressors as needed.",
        steps: [
            "Identify suspected infection and assess for sepsis (SOFA score increase ≥ 2, or qSOFA ≥ 2: RR ≥ 22, altered mentation, SBP ≤ 100). Septic shock: vasopressor requirement to maintain MAP ≥ 65 mmHg with lactate > 2 mmol/L.",
            "Draw blood cultures (at least 2 sets from separate sites) and lactate level. Obtain additional cultures as clinically indicated.",
            "Begin broad-spectrum antibiotics within 1 hour. Choose agents based on likely source and local antibiogram.",
            "If hypotensive (SBP < 90 mmHg or MAP < 65 mmHg) or lactate ≥ 4 mmol/L: crystalloid fluid bolus 30 mL/kg within first 3 hours. Reassess perfusion (capillary refill, mental status, urine output, lactate trend).",
            "If still hypotensive after initial 30 mL/kg → start norepinephrine to maintain MAP ≥ 65 mmHg. Add vasopressin (0.03 units/min) if MAP target not achieved.",
            "If fluids and norepinephrine insufficient → add vasopressin (0.03-0.06 units/min) or epinephrine. Consider dobutamine if persistent hypoperfusion despite adequate MAP.",
            "Source control: drain abscesses, remove infected devices, debride necrotic tissue, source-specific interventions. Obtain imaging if source unclear."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Crystalloid (NS or LR)",
                dose: "30 mL/kg within 3 hours",
                route: "IV bolus",
                note: "First-line fluid for sepsis. Reassess volume response after initial bolus. Adjust for heart failure or fluid overload."
            ),
            CodeBlueDrugDose(
                name: "Norepinephrine",
                dose: "Start 0.1 mcg/kg/min, titrate to MAP ≥ 65 mmHg",
                route: "IV infusion (central line preferred)",
                note: "First-line vasopressor for septic shock. Titrate to MAP ≥ 65."
            ),
            CodeBlueDrugDose(
                name: "Vasopressin",
                dose: "0.03 units/min (fixed dose, do not titrate)",
                route: "IV infusion",
                note: "Add-on to norepinephrine. Fixed dose 0.03 units/min."
            ),
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "0.05-0.5 mcg/kg/min",
                route: "IV infusion",
                note: "Second-line vasopressor when norepinephrine and vasopressin insufficient."
            ),
            CodeBlueDrugDose(
                name: "Dobutamine",
                dose: "2.5-20 mcg/kg/min",
                route: "IV infusion",
                note: "For persistent hypoperfusion despite adequate MAP. May cause hypotension."
            )
        ]
    )

    // MARK: - Pediatric & Neonatal

    /// Neonatal Resuscitation Program (NRP) algorithm for the newborn at birth.
    public static let neonatalResuscitation = CodeBlueAlgorithm(
        id: "nrp-neonatal",
        title: "NRP Algorithm — Neonatal Resuscitation",
        summary: "2025 AHA/AAP Neonatal Resuscitation Program: rapid evaluation at birth, positive-pressure ventilation as the priority intervention, chest compressions and epinephrine for persistent bradycardia, and volume for blood loss or hypovolemia.",
        source: pedsSource,
        steps: [
            "Before delivery: anticipate risk factors (preterm, meconium, anticipated apnea), warm the room and equipment, and prepare personnel. For most preterm newborns, defer cord clamping for at least 60 seconds.",
            "Initial stabilization: provide warmth, position the airway open, dry and stimulate, and clear secretions only if they obstruct the airway. Assess breathing or crying and heart rate.",
            "If apnea, gasping, or heart rate < 100/min: start positive-pressure ventilation (mask or T-piece) — air at 21% for ≥ 35 weeks, lower for preterm. Apply ECG to monitor heart rate and preductal pulse oximetry, and confirm chest rise with each breath.",
            "Reassess heart rate and oxygen saturation; titrate FiO2 to target preductal SpO2 (about 60-65% at 1 minute, rising to 85-95% by 10 minutes of life).",
            "If heart rate < 60/min despite 30 seconds of effective positive-pressure ventilation: start chest compressions with 100% oxygen — 3 compressions with each breath (3:1, about 120 events/min), depth one-third the anterior-posterior chest diameter. Obtain umbilical venous catheter (UVC) access.",
            "If heart rate remains < 60/min after 60 seconds of coordinated compressions and adequate ventilation: give epinephrine 0.02 mg/kg IV/IO via the UVC. Repeat every 3 to 5 minutes based on heart rate.",
            "Suspected blood loss: give O-negative packed red cells or whole blood 10 mL/kg via UVC. Suspected hypovolemia without blood loss: normal saline 10 mL/kg over 5 to 10 minutes.",
            "After return of spontaneous circulation: monitor blood glucose and temperature, maintain normoglycemia and normothermia, and transfer to the NICU for ongoing care."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "0.02 mg/kg (0.2 mL/kg of 1:10,000); range 0.01-0.03 mg/kg",
                route: "IV/IO via UVC",
                note: "When heart rate stays < 60 despite 60 seconds of compressions plus adequate ventilation; repeat every 3-5 minutes per heart rate. Endotracheal dose 0.05-0.1 mg/kg while awaiting vascular access. Use only epinephrine labeled 0.1 mg/mL (1:10,000)."
            ),
            CodeBlueDrugDose(
                name: "O-negative packed red cells or whole blood",
                dose: "10 mL/kg over 5-10 min",
                route: "IV via UVC",
                note: "For suspected blood loss (pallor, weak pulses, poor response to resuscitation). May repeat based on response."
            ),
            CodeBlueDrugDose(
                name: "Normal saline",
                dose: "10 mL/kg over 5-10 min",
                route: "IV via UVC",
                note: "For suspected hypovolemia without blood loss."
            ),
            CodeBlueDrugDose(
                name: "Dextrose 10%",
                dose: "2 mL/kg (0.2 g/kg) IV bolus",
                route: "IV via UVC",
                note: "For symptomatic or persistent neonatal hypoglycemia; follow with a glucose infusion per unit protocol and recheck glucose."
            )
        ]
    )

    /// Respiratory distress evaluation and management for infants and children.
    public static let pediatricRespiratoryDistress = CodeBlueAlgorithm(
        id: "peds-respiratory-distress",
        title: "Respiratory Distress — Pediatric & Infant",
        summary: "Approach to respiratory distress in infants and children: assess work of breathing and oxygenation first, then condition-specific care — croup (steroid plus nebulized epinephrine), asthma (bronchodilators, steroid, magnesium), bronchiolitis (supportive care), anaphylaxis (IM epinephrine), and escalation to noninvasive ventilation or intubation.",
        source: pedsSource,
        steps: [
            "Rapid assessment: work of breathing (retractions, nasal flaring, grunting), stridor vs wheeze, speech or feeding, SpO2, and mental status. Hypoxia is the most common cause of pediatric deterioration — treat it early.",
            "Place in a position of comfort and give oxygen to keep SpO2 at or above 92-94%. Apply continuous monitoring; obtain IV access if moderate or severe.",
            "Croup: dexamethasone 0.6 mg/kg PO/IM/IV as a single dose. For moderate-severe disease (stridor at rest), add nebulized epinephrine — racemic epinephrine 0.5 mL of 2.25% in 3 mL saline, or L-epinephrine 0.5 mL/kg of 1:1000 (max 5 mL). Observe for rebound after epinephrine.",
            "Asthma exacerbation: albuterol 2.5-5 mg nebulized (or 6-8 puffs of MDI with spacer) every 20 minutes × 3; add ipratropium 250-500 mcg for moderate-severe disease; give a systemic corticosteroid to all. Magnesium sulfate 25-75 mg/kg (max 2 g) IV over 20 minutes for severe or refractory cases.",
            "Bronchiolitis: supportive care — nasal suctioning, hydration, and oxygen as needed. Routine bronchodilators and steroids are not recommended.",
            "Anaphylaxis: IM epinephrine 0.01 mg/kg of 1 mg/mL (max 0.5 mg) into the anterolateral thigh, repeat every 5-15 minutes as needed; isotonic fluid bolus 20 mL/kg for hypotension.",
            "Impending failure (fatigue, worsening hypoxia, altered mental status): escalate to CPAP/BiPAP and prepare for intubation; use bag-mask ventilation with PEEP in infants while preparing."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Oxygen",
                dose: "Titrate to keep SpO2 ≥ 92-94%",
                route: "Various",
                note: "Blow-by oxygen is often accepted by children with upper-airway obstruction."
            ),
            CodeBlueDrugDose(
                name: "Dexamethasone",
                dose: "0.6 mg/kg PO/IM/IV once",
                route: "PO/IM/IV",
                note: "First-line for croup, including mild disease. IM/IV if the child cannot take PO."
            ),
            CodeBlueDrugDose(
                name: "Racemic epinephrine",
                dose: "0.5 mL of 2.25% in 3 mL saline",
                route: "Nebulized",
                note: "Moderate-severe croup with stridor at rest. Observe 2-4 hours for rebound."
            ),
            CodeBlueDrugDose(
                name: "L-epinephrine (nebulized)",
                dose: "0.5 mL/kg of 1:1000 (max 5 mL)",
                route: "Nebulized",
                note: "Alternative to racemic epinephrine for croup."
            ),
            CodeBlueDrugDose(
                name: "Albuterol",
                dose: "2.5-5 mg nebulized, or 6-8 puffs of 90 mcg MDI with spacer",
                route: "Inhaled",
                note: "Every 20 minutes × 3 for asthma; continuous nebulization for severe exacerbations."
            ),
            CodeBlueDrugDose(
                name: "Ipratropium",
                dose: "250 mcg (< 20 kg) or 500 mcg (≥ 20 kg)",
                route: "Nebulized",
                note: "Add to albuterol for moderate-severe asthma exacerbations."
            ),
            CodeBlueDrugDose(
                name: "Magnesium sulfate",
                dose: "25-75 mg/kg (max 2 g) over 20 min",
                route: "IV",
                note: "Severe asthma unresponsive to initial bronchodilator therapy. Monitor for hypotension."
            ),
            CodeBlueDrugDose(
                name: "Epinephrine (IM)",
                dose: "0.01 mg/kg of 1 mg/mL (max 0.5 mg)",
                route: "IM",
                note: "Anterolateral thigh for anaphylaxis. Repeat every 5-15 minutes as needed; do not delay for other treatments."
            )
        ]
    )

    /// Pediatric bradycardia with a pulse algorithm.
    public static let pediatricBradycardia = CodeBlueAlgorithm(
        id: "peds-bradycardia",
        title: "Bradycardia with Pulse — Pediatric",
        summary: "2025 AHA/AAP pediatric bradycardia algorithm: identify and treat the cause — hypoxia is the most common — support airway, breathing, and circulation, and start CPR when the heart rate is < 60/min with poor perfusion despite oxygenation.",
        source: pedsSource,
        steps: [
            "Identify and treat the cause: hypoxia and inadequate ventilation are the most common causes in children. Also consider increased vagal tone, AV block, hypothermia, increased intracranial pressure, shock, and toxins or medications.",
            "Maintain a patent airway; give oxygen and assisted ventilation as needed. Attach monitor, blood pressure cuff, and pulse oximeter; obtain IV or IO access.",
            "If heart rate < 60/min with poor perfusion (shock, hypotension, altered mental status) despite adequate oxygenation and ventilation: start CPR — compressions 100-120/min, depth at least one-third the AP diameter, 15:2 with two rescuers.",
            "Give epinephrine 0.01 mg/kg IV/IO (0.1 mL/kg of 1:10,000) every 3 to 5 minutes if bradycardia persists after CPR is started.",
            "Give atropine 0.02 mg/kg IV/IO (minimum 0.1 mg, maximum single dose 0.5 mg) for bradycardia due to increased vagal tone or second- or third-degree AV block; may repeat once.",
            "Consider transcutaneous or transvenous pacing for persistent hemodynamically significant bradycardia or block unresponsive to medication.",
            "Once resolved, observe and continue treating the underlying cause; consult cardiology or critical care as needed."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Epinephrine",
                dose: "0.01 mg/kg (0.1 mL/kg of 1:10,000)",
                route: "IV/IO",
                note: "Every 3-5 minutes if bradycardia with poor perfusion persists despite oxygenation and CPR."
            ),
            CodeBlueDrugDose(
                name: "Atropine",
                dose: "0.02 mg/kg (min 0.1 mg, max single dose 0.5 mg)",
                route: "IV/IO",
                note: "For increased vagal tone or second/third-degree AV block. May repeat once."
            ),
            CodeBlueDrugDose(
                name: "Dopamine",
                dose: "5-20 mcg/kg/min infusion",
                route: "IV infusion",
                note: "Post-resuscitation support for persistent bradycardia or hypotension; titrate to response."
            )
        ]
    )

    /// Pediatric tachycardia algorithm (stable vs unstable, narrow vs wide complex).
    public static let pediatricTachycardia = CodeBlueAlgorithm(
        id: "peds-tachycardia",
        title: "Tachycardia — Pediatric",
        summary: "Stable vs unstable pediatric tachycardia: treat the cause of sinus tachycardia, use vagal maneuvers and adenosine for stable SVT, and synchronized cardioversion at 0.5-1 J/kg for unstable tachycardia.",
        source: pedsSource,
        steps: [
            "Assess perfusion: hypotension, altered mental status, shock, or heart failure means unstable — proceed to immediate synchronized cardioversion with sedation when tolerated.",
            "Sinus tachycardia is common and usually secondary to fever, pain, dehydration, anemia, hypoxia, sepsis, or stress: treat the underlying cause. Do not give AV-nodal blocking drugs.",
            "Stable SVT (regular, narrow complex): try vagal maneuvers — ice to the face in infants, Valsalva maneuver in cooperative older children.",
            "If vagal maneuvers fail: adenosine 0.1 mg/kg IV rapid push (max 6 mg) with a saline flush; if there is no response and the rhythm is regular, 0.2 mg/kg (max 12 mg), which may be repeated once.",
            "If adenosine fails, the rhythm is irregular, or SVT recurs: consider synchronized cardioversion (0.5-1 J/kg, then 2 J/kg) or an expert-guided antiarrhythmic infusion; consult cardiology.",
            "Wide-complex tachycardia: assume ventricular tachycardia. Unstable → synchronized cardioversion; stable → amiodarone 5 mg/kg IV with expert consultation."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Adenosine",
                dose: "0.1 mg/kg rapid IV push (max 6 mg), then 0.2 mg/kg (max 12 mg)",
                route: "IV (follow with saline flush)",
                note: "For stable regular narrow-complex SVT. May repeat the second dose once. Transient side effects (crying, flushing, brief pauses) are common."
            ),
            CodeBlueDrugDose(
                name: "Synchronized cardioversion",
                dose: "0.5-1 J/kg, then 2 J/kg",
                route: "Synchronized",
                note: "For unstable SVT or VT with a pulse. Sedate when tolerated. Do not synchronize for cardiac arrest — use defibrillation."
            ),
            CodeBlueDrugDose(
                name: "Amiodarone",
                dose: "5 mg/kg IV",
                route: "IV",
                note: "Stable wide-complex tachycardia (VT) with expert consultation; also used in refractory arrest rhythms."
            )
        ]
    )

    /// Pediatric seizure and status epilepticus algorithm.
    public static let pediatricStatusEpilepticus = CodeBlueAlgorithm(
        id: "peds-status-epilepticus",
        title: "Seizure & Status Epilepticus — Pediatric",
        summary: "Seizure activity lasting more than 5 minutes or recurrent seizures without recovery: airway, oxygen, and glucose first; a benzodiazepine as first-line therapy; second-line anti-seizure medication if needed; and treatment of the underlying cause.",
        source: pedsSource,
        steps: [
            "Time the seizure. A seizure lasting more than 5 minutes, or recurrent seizures without recovery between them, is status epilepticus — start treatment. Position on the side, protect the airway, give oxygen, and apply monitoring.",
            "Check blood glucose and treat hypoglycemia with D10W 5 mL/kg IV. Check temperature; consider naloxone if opioid ingestion is suspected.",
            "First-line benzodiazepine: lorazepam 0.1 mg/kg IV (max 4 mg per dose) is preferred. If no IV: midazolam 0.2 mg/kg IM or intranasal/buccal (max 10 mg); diazepam rectal gel 0.5 mg/kg (max 20 mg) if neither is available.",
            "If the seizure continues 5 minutes after the first benzodiazepine: repeat the benzodiazepine once, then give a second-line agent — levetiracetam 20-60 mg/kg IV, fosphenytoin 20 mg PE/kg IV, or valproic acid 20-40 mg/kg IV.",
            "Refractory status epilepticus: secure the airway, obtain continuous EEG if available, start anesthetic infusion (midazolam, pentobarbital, or ketamine) in the PICU, and involve neurology.",
            "Identify and treat the cause: CNS infection (consider empiric antibiotics/acyclovir for meningitis or encephalitis), electrolyte abnormalities (hyponatremia, hypocalcemia), toxins or withdrawal, head trauma, intracranial pathology, inborn errors of metabolism, and anticonvulsant nonadherence."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Lorazepam",
                dose: "0.1 mg/kg IV (max 4 mg per dose)",
                route: "IV",
                note: "First-line benzodiazepine when IV access is available. May repeat once after 5 minutes."
            ),
            CodeBlueDrugDose(
                name: "Midazolam",
                dose: "0.2 mg/kg (max 10 mg)",
                route: "IM or intranasal/buccal",
                note: "Preferred when IV access is not yet established."
            ),
            CodeBlueDrugDose(
                name: "Diazepam rectal gel",
                dose: "0.5 mg/kg (max 20 mg)",
                route: "Rectal",
                note: "Alternative when no IV and no IM/IN option is available."
            ),
            CodeBlueDrugDose(
                name: "Levetiracetam",
                dose: "20-60 mg/kg IV",
                route: "IV",
                note: "Second-line agent after benzodiazepines; favorable hemodynamic profile."
            ),
            CodeBlueDrugDose(
                name: "Fosphenytoin",
                dose: "20 mg PE/kg IV",
                route: "IV",
                note: "Second-line alternative. Monitor blood pressure and cardiac rhythm during infusion."
            ),
            CodeBlueDrugDose(
                name: "Valproic acid",
                dose: "20-40 mg/kg IV",
                route: "IV",
                note: "Second-line alternative; avoid in suspected metabolic disease or hepatic dysfunction."
            ),
            CodeBlueDrugDose(
                name: "Dextrose 10%",
                dose: "5 mL/kg (0.5 g/kg) IV",
                route: "IV",
                note: "For hypoglycemia (< 60 mg/dL); confirm with point-of-care glucose and recheck after treatment."
            )
        ]
    )

    /// Pediatric shock recognition and fluid resuscitation.
    public static let pediatricShock = CodeBlueAlgorithm(
        id: "peds-shock",
        title: "Shock & Fluid Resuscitation — Pediatric",
        summary: "Recognizing and treating compensated and decompensated pediatric shock: isotonic crystalloid boluses of 20 mL/kg with reassessment after each, early blood for hemorrhage, IO access when IV is delayed, and vasopressors for fluid-refractory shock.",
        source: pedsSource,
        steps: [
            "Recognize shock: tachycardia, delayed capillary refill > 2 seconds, weak or absent pulses, cool extremities, altered mental status, and oliguria. Hypotension is a late finding in children — never wait for it.",
            "Support airway and give oxygen; monitor ECG, blood pressure, and SpO2. Obtain IV access — if it cannot be established within two attempts or 90 seconds, place intraosseous (IO) access.",
            "Give an isotonic crystalloid bolus of 20 mL/kg over 5-20 minutes (10 mL/kg for neonates). Reassess perfusion after each bolus; stop and reassess for hepatomegaly, crackles, or increased work of breathing (fluid overload).",
            "Hemorrhagic shock: control external bleeding, then give blood early — packed red cells or whole blood 10-20 mL/kg. Avoid over-reliance on crystalloid.",
            "Septic shock: obtain cultures and give early antibiotics; for fluid-refractory shock, start a vasoactive infusion (norepinephrine, epinephrine, or dopamine per pediatric protocol) while continuing fluid boluses as tolerated.",
            "Anaphylactic shock: IM epinephrine 0.01 mg/kg (max 0.5 mg) immediately; lay the child flat, give fluid boluses, and be prepared to repeat epinephrine or start an IV epinephrine infusion.",
            "Reassess after every intervention — heart rate, blood pressure, capillary refill, mental status, urine output — and alert critical care or the transport team early."
        ],
        drugs: [
            CodeBlueDrugDose(
                name: "Isotonic crystalloid (NS or LR)",
                dose: "20 mL/kg bolus over 5-20 min (neonate: 10 mL/kg)",
                route: "IV/IO",
                note: "Reassess after each bolus; repeat as needed while watching for fluid overload."
            ),
            CodeBlueDrugDose(
                name: "Packed red cells or whole blood",
                dose: "10-20 mL/kg",
                route: "IV/IO",
                note: "For hemorrhagic shock; give early rather than repeated large crystalloid boluses."
            ),
            CodeBlueDrugDose(
                name: "Epinephrine (IM)",
                dose: "0.01 mg/kg of 1 mg/mL (max 0.5 mg)",
                route: "IM",
                note: "First-line for anaphylactic shock; repeat every 5-15 minutes as needed."
            ),
            CodeBlueDrugDose(
                name: "Norepinephrine",
                dose: "Start 0.05-0.1 mcg/kg/min, titrate to perfusion",
                route: "IV infusion",
                note: "Vasoactive support for fluid-refractory septic shock; epinephrine or dopamine are alternatives per pediatric protocol."
            ),
            CodeBlueDrugDose(
                name: "Dextrose 10%",
                dose: "5 mL/kg (0.5 g/kg) IV",
                route: "IV",
                note: "Hypoglycemia can mimic or accompany shock in infants and children — always check glucose."
            )
        ]
    )

    /// Key numbers for infant and child emergencies — a quick-reference card.
    public static let pediatricQuickReference = CodeBlueAlgorithm(
        id: "peds-quick-reference",
        title: "Pediatric & Neonatal Quick Reference",
        summary: "Key numbers for infant and child emergencies from the 2025 AHA/AAP PALS and NRP guidelines: heart-rate thresholds, defibrillation and cardioversion energies, drug doses, fluid boluses, and glucose targets.",
        source: pedsSource,
        steps: [
            "Respiratory causes dominate pediatric arrest: hypoxia comes first. Support airway, breathing, and circulation — oxygenate and ventilate before shocking or giving drugs.",
            "Heart-rate thresholds — newborn: assist ventilation if apnea/gasping or HR < 100/min; start compressions if HR < 60 despite 30 seconds of effective ventilation. Infant/child: start CPR if HR < 60/min with poor perfusion despite adequate oxygenation.",
            "Defibrillation (VF/pVT): 2 J/kg first shock, then 4 J/kg, not exceeding 10 J/kg or the adult dose. Cardioversion (SVT/VT with pulse): 0.5-1 J/kg, then 2 J/kg.",
            "CPR: compressions 100-120/min; depth at least one-third the AP diameter (about 1.5 in / 4 cm for infants, 2 in / 5 cm for children); 15:2 with two rescuers (3:1 for newborns with a UVC in place).",
            "Arrest drugs: epinephrine 0.01 mg/kg IV/IO (0.1 mL/kg of 1:10,000) every 3-5 minutes, max 1 mg per dose; amiodarone 5 mg/kg (max 300 mg) or lidocaine 1 mg/kg for refractory shockable rhythms.",
            "Fluids: isotonic crystalloid 20 mL/kg bolus (neonate: 10 mL/kg), reassess after each; blood 10-20 mL/kg for hemorrhage.",
            "Glucose: treat < 60 mg/dL — child: D10W 5 mL/kg (0.5 g/kg); newborn: D10W 2 mL/kg (0.2 g/kg). Recheck after treatment.",
            "IO access: place it if IV access fails after two attempts or 90 seconds; the proximal tibia is the most common site. Normal awake heart rates (approximate): newborn 120-160, infant 100-160, toddler 90-140, preschool 80-120, school-age 60-100, adolescent 55-100."
        ],
        drugs: []
    )

    /// Every built-in Code Blue algorithm, in display order. Used for vault
    /// seeding and by the Code Blue tab.
    public static let allAlgorithms: [CodeBlueAlgorithm] = [
        adultACLS,
        pediatricPALS,
        neonatalResuscitation,
        respiratoryDistress,
        pediatricRespiratoryDistress,
        tachycardia,
        pediatricTachycardia,
        bradycardia,
        pediatricBradycardia,
        acuteStroke,
        pediatricStatusEpilepticus,
        sepsis,
        pediatricShock,
        pediatricQuickReference
    ]
}
