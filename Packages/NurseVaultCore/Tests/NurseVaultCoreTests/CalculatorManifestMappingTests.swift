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

    func testRemapPreferenceIgnoresManifestOrder() {
        // Audit 3rd-pass finding 2: the remap list — not manifest order —
        // decides. Here the male source is listed second; preference order
        // still wins.
        let reversed = ["TBW_W_Watson.htm", "TBW_M_Watson.htm"]
        XCTAssertEqual(
            CalculatorManifestMapping.matchingFileName(forSpecID: "TBW_Watson", fileNames: reversed),
            "TBW_M_Watson.htm"
        )
    }

    func testReverseLookupResolvesOwners() {
        let specIDs = ["MELD", "PERC", "MeanArterialPressure", "TBW_Watson", "ShockIndex", "UnportedThing"]
        XCTAssertEqual(CalculatorManifestMapping.specID(forManifestFile: "MELD.htm", specIDs: specIDs), "MELD")
        XCTAssertEqual(CalculatorManifestMapping.specID(forManifestFile: "perc.htm", specIDs: specIDs), "PERC")
        XCTAssertEqual(
            CalculatorManifestMapping.specID(forManifestFile: "MeanVascPres.htm", specIDs: specIDs),
            "MeanArterialPressure"
        )
        XCTAssertEqual(
            CalculatorManifestMapping.specID(forManifestFile: "TBW_W_Watson.htm", specIDs: specIDs),
            "TBW_Watson"
        )
        // Native-only specs and unported files own no spec.
        XCTAssertNil(CalculatorManifestMapping.specID(forManifestFile: "disclaimer-en.htm", specIDs: specIDs))
        XCTAssertNil(CalculatorManifestMapping.specID(forManifestFile: "SomethingElse.htm", specIDs: specIDs))
    }

    func testForwardThenReverseRoundTrips() {
        // For every spec with a manifest source, forward→reverse returns
        // the same spec — guards future remap additions from drifting.
        let specIDs = ["MELD", "PERC", "MeanArterialPressure", "TBW_Watson", "ShockIndex"]
        for specID in specIDs {
            guard let file = CalculatorManifestMapping.matchingFileName(forSpecID: specID, fileNames: fileNames) else {
                continue
            }
            XCTAssertEqual(CalculatorManifestMapping.specID(forManifestFile: file, specIDs: specIDs), specID)
        }
    }

    func testStemStripsPathAndExtension() {
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "Data/perc.htm"), "perc")
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "MELD.HTML"), "meld")
        XCTAssertEqual(CalculatorManifestMapping.stem(ofManifestFile: "AnionGap.htm"), "aniongap")
    }
}
