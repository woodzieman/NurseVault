import XCTest
@testable import NurseVaultCore

/// WatchCalculatorCatalog.search(matching:) powers the Siri/Shortcuts
/// calculator typeahead (§A-R4: matching lives in Core so it is tested
/// without a device). Folded-contains over titles; empty query = full list.
final class WatchCalculatorCatalogSearchTests: XCTestCase {

    func testEmptyOrWhitespaceQueryReturnsFullCatalog() {
        XCTAssertEqual(WatchCalculatorCatalog.search(matching: "").count,
                       WatchCalculatorCatalog.all.count)
        XCTAssertEqual(WatchCalculatorCatalog.search(matching: "   ").count,
                       WatchCalculatorCatalog.all.count)
    }

    func testFoldedContainsMatch() {
        let results = WatchCalculatorCatalog.search(matching: "meld")
        XCTAssertTrue(results.contains { $0.id == "MELD" })
    }

    func testCaseAndSpacingInsensitive() {
        let results = WatchCalculatorCatalog.search(matching: "ANION GAP")
        XCTAssertTrue(results.contains { $0.id == "AnionGap" })
    }

    func testByIDsPreservesRequestedOrder() {
        // Siri resolves saved selections in the order given, not catalog
        // order (catalog order has MELD before AnionGap in `all`).
        XCTAssertEqual(
            WatchCalculatorCatalog.byIDs(["AnionGap", "MELD"]).map(\.id),
            ["AnionGap", "MELD"]
        )
        XCTAssertEqual(
            WatchCalculatorCatalog.byIDs(["MELD", "AnionGap"]).map(\.id),
            ["MELD", "AnionGap"]
        )
    }

    func testByIDsSkipsUnknownAndDedupes() {
        XCTAssertEqual(
            WatchCalculatorCatalog.byIDs(["MELD", "NotACalculator", "MELD", ""]).map(\.id),
            ["MELD"]
        )
        XCTAssertTrue(WatchCalculatorCatalog.byIDs([]).isEmpty)
    }

    func testNoMatch() {
        XCTAssertTrue(WatchCalculatorCatalog.search(matching: "zzznope").isEmpty)
    }

    func testResultsAreSubsetOfCatalog() {
        for spec in WatchCalculatorCatalog.search(matching: "score") {
            XCTAssertTrue(WatchCalculatorCatalog.all.contains(spec))
        }
    }
}
