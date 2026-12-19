import XCTest
import NurseVaultCore

/// Ranking rules for the Siri drug entity ("open metoprolol in Nurse
/// Vault"). Mirrors the folded-name contract DrugLibrary uses for search.
final class DrugNameMatcherTests: XCTestCase {

    private func candidate(
        _ folder: String = "Metoprolol and Lopressor",
        _ name: String = "Metoprolol",
        _ brands: [String] = ["Lopressor", "Toprol XL"]
    ) -> DrugQueryCandidate {
        DrugQueryCandidate(folderName: folder, drugName: name, brandNames: brands)
    }

    func testExactMatchRanksFirst() {
        let candidates = [
            candidate("Metoprolol Succinate and Toprol XL", "Metoprolol Succinate"),
            candidate(),
        ]
        let ranked = DrugNameMatcher.rank(query: "Metoprolol", candidates: candidates)
        XCTAssertEqual(ranked.first?.drugName, "Metoprolol")
    }

    func testCaseFolding() {
        let ranked = DrugNameMatcher.rank(query: "FUROSEMIDE", candidates: [candidate("Furosemide", "Furosemide", [])])
        XCTAssertEqual(ranked.count, 1)
    }

    func testBrandNameMatches() {
        let ranked = DrugNameMatcher.rank(query: "Toprol", candidates: [candidate()])
        XCTAssertEqual(ranked.first?.folderName, "Metoprolol and Lopressor")
    }

    func testFolderNameFallbackMatches() {
        // names.txt missing → drugName == folderName; folder still queryable.
        let ranked = DrugNameMatcher.rank(
            query: "Magnesium Sulfate",
            candidates: [DrugQueryCandidate(folderName: "Magnesium Sulfate", drugName: "Magnesium Sulfate", brandNames: [])]
        )
        XCTAssertEqual(ranked.count, 1)
    }

    func testPrefixBeatsSubstring() {
        let prefix = candidate("Lisinopril", "Lisinopril", [])
        let sub = candidate("Casoflinopril Thing", "Casoflinopril Thing", [])
        let ranked = DrugNameMatcher.rank(query: "lisinopril", candidates: [sub, prefix])
        XCTAssertEqual(ranked.first?.drugName, "Lisinopril")
    }

    func testEmptyQueryMatchesNothing() {
        XCTAssertEqual(DrugNameMatcher.rank(query: "", candidates: [candidate()]), [])
        XCTAssertEqual(DrugNameMatcher.rank(query: "   ", candidates: [candidate()]), [])
    }

    func testNonMatchExcluded() {
        let ranked = DrugNameMatcher.rank(query: "amoxicillin", candidates: [candidate()])
        XCTAssertTrue(ranked.isEmpty)
    }

    func testLimitRespected() {
        let many = (0..<30).map { i in
            DrugQueryCandidate(folderName: "Drug \(i)", drugName: "Drug \(i)", brandNames: [])
        }
        let ranked = DrugNameMatcher.rank(query: "drug", candidates: many, limit: 5)
        XCTAssertEqual(ranked.count, 5)
    }

    func testFoldedNamesDedupedAndPrioritized() {
        // Generic name first, duplicate folder/brand names collapsed.
        let c = DrugQueryCandidate(folderName: "Aspirin", drugName: "Aspirin", brandNames: ["Aspirin", "Bufferin"])
        XCTAssertEqual(c.foldedNames.first, VaultSearch.normalize("Aspirin"))
        XCTAssertEqual(Set(c.foldedNames).count, c.foldedNames.count)
    }
}
