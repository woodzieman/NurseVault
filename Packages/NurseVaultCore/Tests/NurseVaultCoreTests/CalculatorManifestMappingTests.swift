import XCTest
@testable import NurseVaultCore

/// Spec-id ↔ manifest-file mapping for calculator deep links (Siri's
/// "open calculator" intent). Guards the case-insensitive stem rule and
/// the explicit remaps for ids that diverge from their source file.
final class CalculatorManifestMappingTests: XCTestCase {

    private let fileNames = [
        "perc.htm", "PulmonaryEmbRisk.htm", "MELD.htm", "MeanVascPres.htm",
        "TBW_M_Watson.htm", "TBW_W_Watson.htm", "AnionGap.htm", "MELDx.htm",
    ]

    func testCaseInsensitiveStemMatch() {
        // Spec id "PERC" vs manifest "perc.htm".
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "PERC", fileNames: fileNames),
            "perc.htm"
        )
    }

    func testDefaultStemMatch() {
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "AnionGap", fileNames: fileNames),
            "AnionGap.htm"
        )
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "MELD", fileNames: fileNames),
            "MELD.htm"
        )
    }

    func testNoPartialStemCollisions() {
        // "MELD" must never resolve to "MELDx.htm" (stem equality only).
        let withoutMELD = fileNames.filter { $0 != "MELD.htm" }
        XCTAssertNil(CalculatorManifestMapping.matchingFileName(forSpecID: "MELD", fileNames: withoutMELD))
    }

    func testMeanArterialPressureRemap() {
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "MeanArterialPressure", fileNames: fileNames),
            "MeanVascPres.htm"
        )
    }

    func testTBWWatsonRemapPrefersMaleSource() {
        // One spec merges both sex-specific Watson files; preference order
        // puts the male source first.
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "TBW_Watson", fileNames: fileNames),
            "TBW_M_Watson.htm"
        )
        let femaleOnly = ["TBW_W_Watson.htm"]
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "TBW_Watson", fileNames: femaleOnly),
            "TBW_W_Watson.htm"
        )
    }

    func testShockIndexHasNoManifestSource() {
        // Transcribed without a manifest row — native-only extra.
        XCTAssertTrue(CalculatorManifestMapping.manifestStems(forSpecID: "ShockIndex").isEmpty)
        XCTAssertNil(CalculatorManifestMapping.matchingFileName(forSpecID: "ShockIndex", fileNames: fileNames))
    }

    func testUnknownSpecFallsBackToOwnStem() {
        XCTAssertNil(CalculatorManifestMapping.matchingFileName(forSpecID: "NotPortedYet", fileNames: fileNames))
        XCTAssertEqual(CalculatorManifestMapping.manifestStems(forSpecID: "NotPortedYet"), ["NotPortedYet"])
    }

    func testStemStripsPathAndExtension() {
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "Data/perc.htm"), "perc")
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "MELD.HTML"), "meld")
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "AnionGap.htm"), "aniongap")
    }
}
