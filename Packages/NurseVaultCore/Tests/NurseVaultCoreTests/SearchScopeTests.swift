import XCTest
@testable import NurseVaultCore

/// SearchScope gates UniversalSearchManager's fan-out for scoped Siri
/// searches (§A-R1). The contract: `.all` must preserve pre-scope behavior
/// exactly; every other scope allows only itself.
final class SearchScopeTests: XCTestCase {

    func testAllAllowsEverySource() {
        for scope in SearchScope.allCases {
            XCTAssertTrue(SearchScope.all.allows(scope), "all must allow \(scope)")
        }
    }

    func testScopedScopeAllowsOnlyItself() {
        for scope in SearchScope.allCases where scope != .all {
            XCTAssertTrue(scope.allows(scope))
            for other in SearchScope.allCases where other != scope && other != .all {
                XCTAssertFalse(scope.allows(other), "\(scope) must not allow \(other)")
            }
        }
    }

    func testRawValueRoundTrip() {
        // Route payloads and the app-side AppEnum wrapper key off raw values.
        for scope in SearchScope.allCases {
            XCTAssertEqual(SearchScope(rawValue: scope.rawValue), scope)
        }
    }

    func testSuggestionTitlesUniqueAndNonEmpty() {
        var seen = Set<String>()
        for scope in SearchScope.allCases {
            XCTAssertFalse(scope.suggestionTitle.isEmpty)
            XCTAssertTrue(seen.insert(scope.suggestionTitle).inserted,
                          "duplicate suggestionTitle \(scope.suggestionTitle)")
        }
    }

    /// The scope set mirrors the fan-out UniversalSearchManager actually
    /// queries: four bundled reference libraries + vault documents. If a
    /// source is added to the manager without a scope (or vice versa), this
    /// test is the reminder to keep both sides honest.
    func testScopeSetMatchesSearchSources() {
        XCTAssertEqual(
            SearchScope.allCases.map(\.rawValue).sorted(),
            ["all", "books", "documents", "drugs", "dsmManual", "merckManual"]
        )
    }
}
