import XCTest
@testable import NurseVaultCore

final class VaultSearchTests: XCTestCase {

    func testNormalizeFoldsCaseAndDiacritics() {
        XCTAssertEqual(VaultSearch.normalize("Amóxicillín"), VaultSearch.normalize("AMOXICILLIN"))
        XCTAssertEqual(VaultSearch.normalize("café"), VaultSearch.normalize("cafe"))
    }

    func testCountOccurrencesCapsAndSkipsEmptyNeedle() {
        XCTAssertEqual(VaultSearch.countOccurrences(of: "ab", in: "ababab"), 3)
        XCTAssertEqual(VaultSearch.countOccurrences(of: "ab", in: "ababab", cap: 2), 2)
        XCTAssertEqual(VaultSearch.countOccurrences(of: "", in: "abc"), 0)
        XCTAssertEqual(VaultSearch.countOccurrences(of: "z", in: "abc"), 0)
    }

    func testSnippetEllipsesOnlyAtTruncatedEnds() {
        let text = String(repeating: "x", count: 500)
        let middle = VaultSearch.snippet(in: text, matchStart: 250, matchEnd: 252)
        XCTAssertTrue(middle.hasPrefix("…"))
        XCTAssertTrue(middle.hasSuffix("…"))
        let atStart = VaultSearch.snippet(in: text, matchStart: 0, matchEnd: 2)
        XCTAssertFalse(atStart.hasPrefix("…"))
        XCTAssertTrue(atStart.hasSuffix("…"))
    }

    func testSnippetCollapsesWhitespaceRuns() {
        let snippet = VaultSearch.snippet(in: "a   b\n\n\tc", matchStart: 0, matchEnd: 1)
        XCTAssertFalse(snippet.contains("  "))
        XCTAssertFalse(snippet.contains("\n"))
    }
}
