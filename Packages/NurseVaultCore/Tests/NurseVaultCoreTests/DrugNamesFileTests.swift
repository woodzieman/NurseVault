import XCTest
import NurseVaultCore

/// Line rules for the bundled drug cards' `names.txt`, now shared by
/// DrugLibrary (in-app search) and DrugNameIndex (Siri entity scan) —
/// audit 4th-pass improvement 1. These tests pin the contract both
/// surfaces rely on.
final class DrugNamesFileTests: XCTestCase {

    func testDrugLineAndBrandList() {
        let text = """
        Drug: Amoxicillin
        Generic name: Amoxicillin
        Trade/Brand names (2):
          - Amoxil,
          - Robitin
        """
        let parsed = DrugNamesFile.parse(text)
        XCTAssertEqual(parsed.drugName, "Amoxicillin")
        // Trailing comma trimmed, indentation ignored, order preserved.
        XCTAssertEqual(parsed.brandNames, ["Amoxil", "Robitin"])
    }

    func testGenericNameUsedWhenDrugLineAbsent() {
        let parsed = DrugNamesFile.parse("Generic name: Metoprolol\n- Lopressor")
        XCTAssertEqual(parsed.drugName, "Metoprolol")
        XCTAssertEqual(parsed.brandNames, ["Lopressor"])
    }

    func testDrugLineWinsOverGenericName() {
        let parsed = DrugNamesFile.parse("Drug: EMLA\nGeneric name: Lidocaine")
        XCTAssertEqual(parsed.drugName, "EMLA")
    }

    func testEmptyDrugNameNormalizesToNil() {
        XCTAssertNil(DrugNamesFile.parse("Drug:\n- Brand").drugName)
        XCTAssertNil(DrugNamesFile.parse("Generic name:   ").drugName)
    }

    func testDuplicateBrandsDeduped() {
        let parsed = DrugNamesFile.parse("Drug: X\n- Y\n- Y\n-  Y ,")
        XCTAssertEqual(parsed.brandNames, ["Y"])
    }

    func testUnrelatedLinesIgnored() {
        let parsed = DrugNamesFile.parse("Header junk\n\nDrug: Z\nRandom note: 123\n- Q")
        XCTAssertEqual(parsed.drugName, "Z")
        XCTAssertEqual(parsed.brandNames, ["Q"])
    }

    func testMissingFileYieldsEmptyResult() {
        let missing = URL(fileURLWithPath: "/nonexistent/names.txt")
        let parsed = DrugNamesFile.parse(url: missing)
        XCTAssertNil(parsed.drugName)
        XCTAssertTrue(parsed.brandNames.isEmpty)
    }

    func testCRLFAndUnicode() {
        let parsed = DrugNamesFile.parse("Drug: Café\r\n- Crème")
        XCTAssertEqual(parsed.drugName, "Café")
        XCTAssertEqual(parsed.brandNames, ["Crème"])
    }
}
