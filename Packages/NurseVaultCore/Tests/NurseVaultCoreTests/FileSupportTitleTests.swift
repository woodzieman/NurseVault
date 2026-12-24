import XCTest
import CoreData
@testable import NurseVaultCore

final class FileSupportTitleTests: XCTestCase {
    func testNormalFilenameUsesStem() {
        XCTAssertEqual(FileSupport.title(forFileName: "Policy Handbook.pdf"), "Policy Handbook")
        XCTAssertEqual(FileSupport.title(forFileName: "IMG_1234.JPG"), "IMG_1234")
    }
    func testBareExtensionNeverYieldsEmptyTitle() {
        XCTAssertEqual(FileSupport.title(forFileName: ".pdf"), ".pdf")
        XCTAssertFalse(FileSupport.title(forFileName: ".pdf").isEmpty)
    }
    func testEmptyNameYieldsNonEmptyFallback() {
        XCTAssertFalse(FileSupport.title(forFileName: "").isEmpty)
        XCTAssertFalse(FileSupport.title(forFileName: "   ").isEmpty)
    }
    func testPlaceholderDetection() {
        XCTAssertTrue(VaultDoc.isPlaceholderTitle(nil))
        XCTAssertTrue(VaultDoc.isPlaceholderTitle("  "))
        XCTAssertTrue(VaultDoc.isPlaceholderTitle("Untitled Document"))
        XCTAssertTrue(VaultDoc.isPlaceholderTitle("untitled"))
        XCTAssertFalse(VaultDoc.isPlaceholderTitle("Code Blue"))
    }
    func testDisplayTitleFallsBackToFilenameThenTextThenDate() {
        let container = NSPersistentContainer(name: "Test", managedObjectModel: VaultModel.makeModel())
        container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        let ctx = container.viewContext
        let doc = VaultDoc(context: ctx)
        doc.title = "Untitled Document"
        doc.fileName = "Unit Policy.pdf"
        XCTAssertEqual(doc.displayTitle, "Unit Policy")
        doc.fileName = nil
        doc.noteText = "\n\nHand hygiene policy\nBody"
        XCTAssertEqual(doc.displayTitle, "Hand hygiene policy")
        doc.title = "Real Title"
        XCTAssertEqual(doc.displayTitle, "Real Title")
    }
}
