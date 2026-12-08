import XCTest
@testable import NurseVaultCore

final class ArticleHeaderStripperTests: XCTestCase {
    func testStripConsecutiveHeaderLines() {
        // Stripper removes leading lines that match prefixes OR are blank.
        // It stops at the first non-blank, non-matching line.
        let stripper = ArticleHeaderStripper(headerPrefixes: ["===", "Section:", "Source:"])
        let input = """
        ===
        Section: Cardiology
        Source: Merck Manual

        Actual content starts here.
        """
        let result = stripper.strippingHeaders(from: input)
        // All 4 leading lines (===, Section:, Source:, blank) are stripped.
        // "Actual content starts here." is the first non-header line.
        XCTAssertTrue(result.hasPrefix("Actual content"))
        XCTAssertFalse(result.contains("Section:"))
    }

    func testHeaderLengthCountsOnlyLeadingHeaders() {
        // headerLength counts bytes of leading header lines (including their newlines).
        // It stops at the first line that is NOT a header.
        let stripper = ArticleHeaderStripper(headerPrefixes: ["==="])
        let input = "===\nSecond line\n\nBody text"
        let length = stripper.headerLength(of: input)
        // Only "===\n" (4 bytes) is a header; "Second line" doesn't match "===".
        XCTAssertEqual(length, 4)
        let body = String(input.dropFirst(length))
        XCTAssertTrue(body.hasPrefix("Second line"))
    }

    func testFirstLineStartingWith() {
        let stripper = ArticleHeaderStripper(headerPrefixes: [])
        let input = "Drug Class: Opioid\nDose: 5mg"
        let line = stripper.firstLine(startingWith: "Drug Class:", in: input)
        XCTAssertEqual(line, "Drug Class: Opioid")
    }

    func testBlankLinesAreHeadersToo() {
        // Blank/whitespace-only lines are treated as header lines (stripped from the top).
        let stripper = ArticleHeaderStripper(headerPrefixes: ["==="])
        let input = "\n\n===\nContent"
        let result = stripper.strippingHeaders(from: input)
        // Leading blanks + "===" are all headers; "Content" remains.
        XCTAssertEqual(result, "Content")
    }
}
