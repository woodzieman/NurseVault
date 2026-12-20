import XCTest
import NurseVaultCore

/// The "I Need Help" content must stay internally consistent: every tile
/// resolves to a built-in algorithm or checklist, ids are unique, and the
/// checklists are well-formed. These invariants are what the tab's deep
/// links silently depend on.
final class NeedHelpContentTests: XCTestCase {

    func testEveryTileResolvesToExactlyOneDestination() {
        for tile in NeedHelpContent.tiles {
            let hasAlgorithm = tile.algorithmID != nil
            let hasChecklist = tile.checklistID != nil
            XCTAssertTrue(hasAlgorithm != hasChecklist,
                          "tile '\(tile.id)' must have exactly one of algorithmID/checklistID")
            if let algorithmID = tile.algorithmID {
                XCTAssertNotNil(NeedHelpContent.algorithm(id: algorithmID),
                                "tile '\(tile.id)' points at unknown algorithm '\(algorithmID)'")
            }
            if let checklistID = tile.checklistID {
                XCTAssertNotNil(NeedHelpContent.checklist(id: checklistID),
                                "tile '\(tile.id)' points at unknown checklist '\(checklistID)'")
            }
            XCTAssertFalse(tile.symbolName.isEmpty)
            XCTAssertFalse(tile.title.isEmpty)
            XCTAssertFalse(tile.subtitle.isEmpty)
        }
    }

    func testTileAlgorithmDestinationsExistInCodeBlueCorpus() {
        // Same guarantee as above, expressed through the tile-level resolver
        // the UI actually calls.
        for tile in NeedHelpContent.tiles {
            if tile.algorithmID != nil {
                XCTAssertNotNil(NeedHelpContent.algorithm(for: tile),
                                "algorithm(for:) returned nil for '\(tile.id)'")
            } else {
                XCTAssertNil(NeedHelpContent.algorithm(for: tile))
            }
        }
    }

    func testTileIDsAndChecklistIDsAreUnique() {
        let tileIDs = Set(NeedHelpContent.tiles.map(\.id))
        XCTAssertEqual(tileIDs.count, NeedHelpContent.tiles.count)
        let checklistIDs = Set(NeedHelpContent.checklists.map(\.id))
        XCTAssertEqual(checklistIDs.count, NeedHelpContent.checklists.count)
    }

    func testKnownChecklistIDsArePresent() {
        for id in ["needlestick", "fire-race", "behavioral-emergency"] {
            XCTAssertNotNil(NeedHelpContent.checklist(id: id), "missing built-in checklist '\(id)'")
        }
    }

    func testChecklistsAreWellFormed() {
        for checklist in NeedHelpContent.checklists {
            XCTAssertFalse(checklist.title.isEmpty)
            XCTAssertFalse(checklist.summary.isEmpty)
            XCTAssertGreaterThanOrEqual(checklist.steps.count, 3,
                                        "checklist '\(checklist.id)' needs actionable steps")
            for step in checklist.steps {
                XCTAssertFalse(step.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            // Every checklist must carry the facility-protocol caveat.
            XCTAssertNotNil(checklist.note, "checklist '\(checklist.id)' is missing its protocol note")
        }
    }

    func testAtLeastOneTileRoutesToEachCardiacArrestAlgorithm() {
        // The whole point of the tab: the three arrest algorithms are one
        // tap away from the landing grid.
        let routed = Set(NeedHelpContent.tiles.compactMap { $0.algorithmID })
        for algorithm in [CodeBlueContent.adultACLS, CodeBlueContent.pediatricPALS, CodeBlueContent.neonatalResuscitation] {
            XCTAssertTrue(routed.contains(algorithm.id),
                          "no tile routes to built-in algorithm '\(algorithm.id)'")
        }
    }
}
