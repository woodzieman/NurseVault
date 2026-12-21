import XCTest
@testable import NurseVaultCore

/// Seeding dedupe: `ensureCodeBlueContent` re-seeded all 14 algorithms
/// on every launch because it deduped against the in-memory `docs`
/// array (background-context snapshot objects, `===` identity misses).
/// The pure selection rule is tested here; the store fetch lives in
/// `Library.existingCodeBlueTitles(context:)`.
final class CodeBlueDedupeTests: XCTestCase {

    private func algorithm(_ title: String) -> CodeBlueAlgorithm {
        CodeBlueAlgorithm(id: title, title: title, summary: "", steps: [], drugs: [])
    }

    func testSeedsEverythingWhenStoreIsEmpty() {
        let missing = Library.missingAlgorithms(existingTitles: [], algorithms: CodeBlueContent.allAlgorithms)
        XCTAssertEqual(missing.count, CodeBlueContent.allAlgorithms.count)
        XCTAssertEqual(missing.map(\.title), CodeBlueContent.allAlgorithms.map(\.title))
    }

    func testSeedsNothingWhenAllPresent() {
        let titles = Set(CodeBlueContent.allAlgorithms.map(\.title))
        XCTAssertTrue(Library.missingAlgorithms(existingTitles: titles, algorithms: CodeBlueContent.allAlgorithms).isEmpty)
    }

    func testSeedsOnlyMissingInCatalogOrder() {
        let algorithms = [algorithm("A"), algorithm("B"), algorithm("C")]
        let missing = Library.missingAlgorithms(existingTitles: ["B"], algorithms: algorithms)
        XCTAssertEqual(missing.map(\.title), ["A", "C"])
    }

    func testDuplicateExistingTitlesDoNotBlockSeedingOthers() {
        // A pre-existing duplicate copy still counts as "present" (set
        // semantics); seeding never re-adds a title that exists at all.
        let missing = Library.missingAlgorithms(
            existingTitles: ["A", "A"], algorithms: [algorithm("A"), algorithm("B")])
        XCTAssertEqual(missing.map(\.title), ["B"])
    }

    func testCatalogTitlesAreUnique() {
        // The dedupe rule assumes one document per algorithm title.
        let titles = CodeBlueContent.allAlgorithms.map(\.title)
        XCTAssertEqual(titles.count, Set(titles).count)
        XCTAssertEqual(titles.count, 14)
    }
}
