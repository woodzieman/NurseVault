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
