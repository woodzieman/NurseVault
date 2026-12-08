import Foundation
import os.log

// MARK: - Agreement Types

/// Represents a versioned terms of service agreement.
public struct AgreementVersion: Codable, Identifiable, Equatable {
    public let id: String
    public let version: String
    public let effectiveDate: Date
    public let summary: String
    public let fullText: String
    
    public init(id: String = UUID().uuidString,
                version: String,
                effectiveDate: Date = Date(),
                summary: String,
                fullText: String) {
        self.id = id
        self.version = version
        self.effectiveDate = effectiveDate
        self.summary = summary
        self.fullText = fullText
    }
}

/// Records a user's acceptance of a specific agreement version.
public struct AgreementAcceptance: Codable, Identifiable {
    public let id: String
    public let agreementVersion: String
    public let acceptedAt: Date
    public let deviceIdentifier: String
    public let appVersion: String
    public let userConfirmedLicensedProfessional: Bool
    public let userConfirmedPhysicianDirection: Bool
    
    public init(agreementVersion: String,
                deviceIdentifier: String,
                appVersion: String,
                userConfirmedLicensedProfessional: Bool,
                userConfirmedPhysicianDirection: Bool) {
        self.id = UUID().uuidString
        self.agreementVersion = agreementVersion
        self.acceptedAt = Date()
        self.deviceIdentifier = deviceIdentifier
        self.appVersion = appVersion
        self.userConfirmedLicensedProfessional = userConfirmedLicensedProfessional
        self.userConfirmedPhysicianDirection = userConfirmedPhysicianDirection
    }
}

/// Tracks whether the user has accepted the current agreement version.
public struct AgreementStatus: Codable {
    public let hasAcceptedCurrent: Bool
    public let lastAcceptedVersion: String?
    public let lastAcceptedDate: Date?
    public let requiresReAcceptance: Bool
    
    public init(hasAcceptedCurrent: Bool,
                lastAcceptedVersion: String? = nil,
                lastAcceptedDate: Date? = nil,
                requiresReAcceptance: Bool = false) {
        self.hasAcceptedCurrent = hasAcceptedCurrent
        self.lastAcceptedVersion = lastAcceptedVersion
        self.lastAcceptedDate = lastAcceptedDate
        self.requiresReAcceptance = requiresReAcceptance
    }
}

// MARK: - Agreement Manager

/// Manages versioned terms of service agreements with audit trail.
///
/// Not actor-isolated so the App struct can construct it in a property
/// initializer under Swift 6 strict concurrency; all mutations happen on
/// the main thread via the SwiftUI UI anyway.
public class AgreementManager: ObservableObject {
    private static let log = Logger(subsystem: "com.josephwoods.nursevault", category: "Agreement")
    
    // Storage keys
    private static let currentVersionKey = "agreement.currentVersion"
    private static let acceptedVersionsKey = "agreement.acceptedVersions"
    private static let auditTrailKey = "agreement.auditTrail"
    
    // Published state
    @Published public private(set) var currentAgreement: AgreementVersion
    @Published public private(set) var status: AgreementStatus
    @Published public private(set) var auditTrail: [AgreementAcceptance] = []
    
    // UserDefaults for persistence (could be replaced with Keychain for enhanced security)
    private let userDefaults: UserDefaults
    
    public init(userDefaults: UserDefaults = .standard) {
        // Load everything into locals first — Swift requires all stored
        // properties initialized before `self` can be used.
        let defaults = userDefaults
        let agreement = Self.loadCurrentAgreement()
        let trail = Self.loadAuditTrailFrom(defaults)
        let computedStatus = Self.calculateStatus(
            currentVersion: agreement.version,
            auditTrail: trail
        )

        self.userDefaults = defaults
        self.currentAgreement = agreement
        self.auditTrail = trail
        self.status = computedStatus

        Self.log.info("AgreementManager initialized. Current version: \(agreement.version), Status: \(computedStatus.hasAcceptedCurrent ? "Accepted" : "Pending")")
    }
    
    // MARK: - Public Methods
    
    /// True when the user has NEVER accepted any version — the app is
    /// fully gated behind AgreementView until they do.
    public func requiresAcceptance() -> Bool {
        return status.lastAcceptedVersion == nil
    }
    
    /// True when the user accepted an older version and the current version
    /// differs — handled by the non-blocking re-acceptance sheet, which
    /// re-prompts on every launch until accepted.
    public func checkForNewVersion() -> Bool {
        return status.hasAcceptedCurrent == false && status.lastAcceptedVersion != nil
    }
    
    /// Record user acceptance of the current agreement version.
    public func recordAcceptance(
        confirmedLicensedProfessional: Bool,
        confirmedPhysicianDirection: Bool
    ) {
        // Validate confirmations
        guard confirmedLicensedProfessional && confirmedPhysicianDirection else {
            Self.log.error("User attempted to accept agreement without required confirmations")
            return
        }
        
        let acceptance = AgreementAcceptance(
            agreementVersion: currentAgreement.version,
            deviceIdentifier: deviceIdentifier(),
            appVersion: appVersion(),
            userConfirmedLicensedProfessional: confirmedLicensedProfessional,
            userConfirmedPhysicianDirection: confirmedPhysicianDirection
        )
        
        // Update state
        auditTrail.append(acceptance)
        status = AgreementManager.calculateStatus(
            currentVersion: currentAgreement.version,
            auditTrail: auditTrail
        )
        
        // Persist
        saveAuditTrail()
        
        Self.log.info("User accepted agreement version \(acceptance.agreementVersion) at \(acceptance.acceptedAt)")
        
        // Post notification for UI to react
        NotificationCenter.default.post(
            name: .agreementAccepted,
            object: nil,
            userInfo: ["version": acceptance.agreementVersion]
        )
    }
    
    /// Get the current agreement version for display.
    public func getCurrentAgreement() -> AgreementVersion {
        return currentAgreement
    }
    
    /// Update to a new agreement version (called by app update logic).
    public func updateToNewVersion(_ newAgreement: AgreementVersion) {
        let oldVersion = currentAgreement.version
        currentAgreement = newAgreement
        
        // Recalculate status
        status = AgreementManager.calculateStatus(
            currentVersion: newAgreement.version,
            auditTrail: auditTrail
        )
        
        // Persist
        UserDefaults.standard.set(newAgreement.version, forKey: Self.currentVersionKey)
        
        Self.log.info("Updated agreement from version \(oldVersion) to \(newAgreement.version)")
        
        // Notify if re-acceptance is now required
        if status.requiresReAcceptance {
            NotificationCenter.default.post(
                name: .agreementReAcceptanceRequired,
                object: nil,
                userInfo: ["oldVersion": oldVersion, "newVersion": newAgreement.version]
            )
        }
    }
    
    /// Export audit trail for compliance reporting.
    public func exportAuditTrail() -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return try? encoder.encode(auditTrail)
    }
    
    #if DEBUG
    /// Wipe agreement state so the first-launch gate appears again
    /// (used by DEBUG-only test tooling).
    func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: "agreement.currentVersion")
        UserDefaults.standard.removeObject(forKey: "agreement.auditTrail")
        auditTrail = []
        status = AgreementStatus(hasAcceptedCurrent: false, requiresReAcceptance: true)
        objectWillChange.send()
    }
    
    /// Simulate a terms update so the re-acceptance flow can be verified.
    func simulateVersionUpdate(to version: String) {
        updateToNewVersion(AgreementVersion(
            version: version,
            summary: "Test update to \(version)",
            fullText: "Test agreement text for version \(version)"
        ))
    }
    #endif
    
    // MARK: - Private Helpers
    
    private func deviceIdentifier() -> String {
        // In a real implementation, you'd use a privacy-preserving identifier
        // For now, we'll use a UUID stored in UserDefaults
        if let existing = UserDefaults.standard.string(forKey: "device.identifier") {
            return existing
        }
        let newId = UUID().uuidString
        UserDefaults.standard.set(newId, forKey: "device.identifier")
        return newId
    }
    
    private func appVersion() -> String {
        return Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    
    private static func loadCurrentAgreement() -> AgreementVersion {
        // For now, return a hardcoded version. In production, this could come from:
        // 1. A remote config service
        // 2. A bundled JSON file
        // 3. UserDefaults (for offline-first)
        
        return AgreementVersion(
            version: "1.0.0",
            effectiveDate: Date(),
            summary: "Professional Use Agreement for Licensed Healthcare Professionals",
            fullText: """
            NURSEVAULT PROFESSIONAL USE AGREEMENT
            Version 1.0.0
            
            1. ELIGIBILITY REPRESENTATION
            I represent and warrant that I am a licensed healthcare professional in good 
            standing (e.g., RN, NP, PA, MD, DO, or equivalent) authorized to practice in my 
            jurisdiction, and that my use of this application complies with my licensing 
            board's scope-of-practice rules.
            
            2. SUPPLEMENTAL USE ONLY
            I understand and agree that this application is a supplemental informational 
            tool only. It does not replace professional clinical judgment, independent 
            assessment, or the standard of care required by my licensing board. I remain 
            solely responsible for all clinical decisions I make.
            
            3. PHYSICIAN DIRECTION
            I agree that my use of this application is under the clinical direction of a 
            licensed physician (or other appropriate supervising provider as defined by my 
            scope of practice), who retains responsibility for all patient care decisions.
            
            4. NO WARRANTY / NO MEDICAL ADVICE
            This application does not provide medical advice, diagnosis, or treatment 
            recommendations. NurseVault and its developers are not deemed to be furnishing 
            any medical advice or healthcare services. ALL information is presented "AS IS" 
            without warranty of any kind, and I assume all risks associated with my use.
            
            5. HAI-DEF TERMS FLOW-DOWN (incorporated verbatim)
            This application incorporates HAI-DEF Services provided under Google's Health AI 
            Developer Foundations Terms of Use (https://developers.google.com/health-ai-developer-foundations/terms), 
            which are incorporated into this Agreement by reference. In particular, I agree 
            that I will NOT use any HAI-DEF Services:
              (a) for the restricted uses described in the Health AI Developer Foundations 
                  Prohibited Use Policy at https://developers.google.com/health-ai-developer-foundations/prohibited-use-policy;
              (b) for any use that could cause a Health Regulatory Authority to deem Google 
                  to be a "manufacturer" of a medical device; or
              (c) in violation of applicable laws and regulations.
            I am solely responsible for Outputs I generate and their subsequent uses.
            
            6. REGULATORY ACKNOWLEDGMENT
            I acknowledge that NurseVault has not sought Health Regulatory Authorization 
            from any Health Regulatory Authority, and I will not use it in a manner that 
            would require such authorization or that constitutes Clinical Use as defined 
            in the HAI-DEF Terms.
            
            7. INDEMNIFICATION
            To the extent permitted by applicable law, I will defend and indemnify NurseVault 
            and its developers against liabilities, damages, losses, costs, and expenses 
            (including legal fees) arising from: (a) my violation of this Agreement; (b) 
            damage or injury to any person or property resulting from my use of this 
            application; or (c) my gross negligence or willful misconduct.
            
            8. ACCEPTANCE
            By tapping "I Agree," I acknowledge that I have read, understand, and agree to 
            be bound by this Agreement, including the incorporated HAI-DEF Terms. My 
            acceptance is recorded with a timestamp, the Agreement version, the application 
            version, and a device identifier for compliance purposes.
            """
        )
    }
    
    private static func loadAuditTrailFrom(_ defaults: UserDefaults) -> [AgreementAcceptance] {
        guard let data = defaults.data(forKey: auditTrailKey) else {
            return []
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        do {
            return try decoder.decode([AgreementAcceptance].self, from: data)
        } catch {
            Self.log.error("Failed to load audit trail: \(error.localizedDescription)")
            return []
        }
    }
    
    private func saveAuditTrail() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        
        do {
            let data = try encoder.encode(auditTrail)
            userDefaults.set(data, forKey: Self.auditTrailKey)
        } catch {
            Self.log.error("Failed to save audit trail: \(error.localizedDescription)")
        }
    }
    
    private static func calculateStatus(
        currentVersion: String,
        auditTrail: [AgreementAcceptance]
    ) -> AgreementStatus {
        // Find the most recent acceptance
        let lastAcceptance = auditTrail.max(by: { $0.acceptedAt < $1.acceptedAt })
        
        guard let lastAcceptance = lastAcceptance else {
            // Never accepted
            return AgreementStatus(
                hasAcceptedCurrent: false,
                requiresReAcceptance: true
            )
        }
        
        // Check if they accepted the current version
        let acceptedCurrent = lastAcceptance.agreementVersion == currentVersion
        
        return AgreementStatus(
            hasAcceptedCurrent: acceptedCurrent,
            lastAcceptedVersion: lastAcceptance.agreementVersion,
            lastAcceptedDate: lastAcceptance.acceptedAt,
            requiresReAcceptance: !acceptedCurrent
        )
    }
}

// MARK: - Notifications

public extension Notification.Name {
    /// Posted when user accepts the current agreement.
    static let agreementAccepted = Notification.Name("com.josephwoods.nursevault.agreementAccepted")
    
    /// Posted when a new agreement version requires re-acceptance.
    static let agreementReAcceptanceRequired = Notification.Name("com.josephwoods.nursevault.agreementReAcceptanceRequired")
}
