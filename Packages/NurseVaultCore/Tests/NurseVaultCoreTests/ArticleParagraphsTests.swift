import XCTest
@testable import NurseVaultCore

/// Tests for the article paragraph splitter used by the Merck Manual and
/// DSM-5-TR detail views to render large articles lazily.
final class ArticleParagraphsTests: XCTestCase {

    func testEmptyInputProducesNoParagraphs() {
        XCTAssertEqual(ArticleParagraphs.paragraphs(in: ""), [])
        XCTAssertEqual(ArticleParagraphs.paragraphs(in: "  \n\n\t \n"), [])
    }

    func testSplitsOnBlankLines() {
        let result = ArticleParagraphs.paragraphs(in: "First para.\n\nSecond para.\n\n\nThird para.")
        XCTAssertEqual(result, ["First para.", "Second para.", "Third para."])
    }

    func testMultiLineParagraphsStayTogether() {
        let result = ArticleParagraphs.paragraphs(in: "line1\nline2\n\nline3")
        XCTAssertEqual(result, ["line1\nline2", "line3"])
    }

    func testLeadingAndTrailingBlankLinesIgnored() {
        let result = ArticleParagraphs.paragraphs(in: "\n\n   \nContent.\n\n")
        XCTAssertEqual(result, ["Content."])
    }

    func testWhitespaceOnlyLinesCountAsBlank() {
        let result = ArticleParagraphs.paragraphs(in: "A.\n   \nB.")
        XCTAssertEqual(result, ["A.", "B."])
    }

    func testMaxLinesHardSplitsLongRuns() {
        let text = (1...250).map { "line \($0)" }.joined(separator: "\n")
        let result = ArticleParagraphs.paragraphs(in: text, maxLinesPerParagraph: 100)
        XCTAssertEqual(result.count, 3)
        XCTAssertEqual(result[0].components(separatedBy: "\n").count, 100)
        XCTAssertEqual(result[1].components(separatedBy: "\n").count, 100)
        XCTAssertEqual(result[2].components(separatedBy: "\n").count, 50)
    }

    func testMaxLinesZeroOrNegativeIsClampedToOne() {
        let result = ArticleParagraphs.paragraphs(in: "a\nb\nc", maxLinesPerParagraph: 0)
        XCTAssertEqual(result, ["a", "b", "c"])
    }

    func testDSMSizedArticleStaysBounded() {
        // Simulate a DSM-sized article: 600 wrapped-line paragraphs
        // (~17 KB each would be extreme; 40-line paragraphs × 600 is in the
        // same ballpark as the real 725 KB file's structure).
        let paragraph = (1...40).map { "word\($0)" }.joined(separator: "\n") + " tail"
        let body = Array(repeating: paragraph, count: 600).joined(separator: "\n\n")
        let result = ArticleParagraphs.paragraphs(in: body)
        XCTAssertEqual(result.count, 600)
        XCTAssertTrue(result.allSatisfy { $0.components(separatedBy: "\n").count <= 200 })
        XCTAssertEqual(result.first?.components(separatedBy: "\n").count, 40)
    }

    func testContentLinesArePreservedVerbatim() {
        // Leading/trailing spaces on content lines must survive (some
        // articles indent list items); only *blank* detection trims.
        let result = ArticleParagraphs.paragraphs(in: "  indented item\nnormal\n\nnext para")
        XCTAssertEqual(result, ["  indented item\nnormal", "next para"])
    }
}
