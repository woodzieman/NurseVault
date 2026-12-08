import XCTest
@testable import NurseVaultCore

final class AgreementTests: XCTestCase {
    func testRequiresAcceptanceWhenNoHistory() {
        let manager = AgreementManager(userDefaults: UserDefaults(suiteName: "test.\(UUID().uuidString)")!)
        XCTAssertTrue(manager.requiresAcceptance())
    }

    func testRecordAcceptanceThenNoLongerRequired() {
        let suite = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let manager = AgreementManager(userDefaults: suite)
        XCTAssertTrue(manager.requiresAcceptance())

        manager.recordAcceptance(
            confirmedLicensedProfessional: true,
            confirmedPhysicianDirection: true
        )
        XCTAssertFalse(manager.requiresAcceptance())
    }

    func testCheckForNewVersionDetectsUpdate() {
        let suite = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let manager = AgreementManager(userDefaults: suite)
        manager.recordAcceptance(
            confirmedLicensedProfessional: true,
            confirmedPhysicianDirection: true
        )
        XCTAssertFalse(manager.checkForNewVersion())

        let newVersion = AgreementVersion(id: "2", version: "2.0", effectiveDate: Date(), summary: "Updated", fullText: "New terms")
        manager.updateToNewVersion(newVersion)
        XCTAssertTrue(manager.checkForNewVersion())
    }
}

extension AgreementTests {
    /// Regression (2026-12-08): the app gate is `if requiresAcceptance() { AgreementView } else { RootView }`.
    /// After recordAcceptance, requiresAcceptance() MUST flip to false in the
    /// same object the gate reads — otherwise the user is stuck on the
    /// agreement screen (the @State-vs-@StateObject SwiftUI bug). This test
    /// pins the manager-side contract the fix relies on.
    func testGateFlipsAfterAcceptanceOnSameInstance() {
        let suite = UserDefaults(suiteName: "test.\(UUID().uuidString)")!
        let manager = AgreementManager(userDefaults: suite)
        XCTAssertTrue(manager.requiresAcceptance(), "fresh install must be gated")
        manager.recordAcceptance(
            confirmedLicensedProfessional: true,
            confirmedPhysicianDirection: true
        )
        XCTAssertFalse(manager.requiresAcceptance(), "gate must flip on the same instance")
        XCTAssertFalse(manager.checkForNewVersion(), "no re-prompt for same version")
    }

    /// A fresh AgreementManager reading the same UserDefaults must see the
    /// acceptance (persistence round-trip) — otherwise the gate re-appears
    /// on every launch even after accepting.
    func testAcceptancePersistsAcrossManagers() {
        let suiteName = "test.\(UUID().uuidString)"
        let suite = UserDefaults(suiteName: suiteName)!
        let first = AgreementManager(userDefaults: suite)
        first.recordAcceptance(
            confirmedLicensedProfessional: true,
            confirmedPhysicianDirection: true
        )
        let second = AgreementManager(userDefaults: suite)
        XCTAssertFalse(second.requiresAcceptance(), "acceptance must persist")
    }
}
