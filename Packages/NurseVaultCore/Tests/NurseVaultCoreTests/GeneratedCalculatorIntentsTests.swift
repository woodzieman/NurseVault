import XCTest
@testable import NurseVaultCore

/// Catalog ↔ generated-intents integrity (plan §A-R2b/§A-R4): every
/// calculator in WatchCalculatorCatalog must have a generated intent +
/// voice shortcut, and the generated set must not reference specs that no
/// longer exist. When a Part B porting batch lands, this test FAILS until
/// `python3 scripts/generate_calc_intents.py` regenerates — the codegen
/// loop is enforced, not remembered.
///
/// No per-calculator AppShortcuts gallery: Apple hard-caps an app at ONE
/// AppShortcutsProvider and 10 AppShortcuts. Catalog reachability comes from
/// the curated OpenCalculatorIntent + CalculatorEntity AppEnum instead.
final class GeneratedCalculatorIntentsTests: XCTestCase {

    private enum GenError: Error, CustomStringConvertible {
        case missing(String)
        var description: String {
            switch self {
            case .missing(let name):
                return "\(name) is missing — run: python3 scripts/generate_calc_intents.py"
            }
        }
    }

    /// .../Packages/NurseVaultCore/Tests/NurseVaultCoreTests/<this file> → repo root.
    private var repoRoot: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() }
        return url
    }

    private func generated(_ name: String) throws -> String {
        let url = repoRoot.appendingPathComponent("Sources/iOS/Intents/Generated/\(name)")
        guard FileManager.default.fileExists(atPath: url.path) else {
            throw GenError.missing(name)
        }
        let data = try Data(contentsOf: url)
        return String(decoding: data, as: UTF8.self)
    }

    func testRepoRootResolves() {
        let project = repoRoot.appendingPathComponent("NurseVault.xcodeproj")
        XCTAssertTrue(
            FileManager.default.fileExists(atPath: project.path),
            "repo root not found from #filePath — package layout moved? "
                + "(update GeneratedCalculatorIntentsTests.repoRoot)"
        )
    }

    func testEverySpecHasIntent() throws {
        let intents = try generated("CalculatorIntents.generated.swift")
        for spec in WatchCalculatorCatalog.all {
            let marker = "// catalog-id: \(spec.id)"
            XCTAssertTrue(
                intents.contains(marker),
                "\(spec.id): no generated intent — run scripts/generate_calc_intents.py"
            )
        }
    }

    func testNoStaleGeneratedIntents() throws {
        let intents = try generated("CalculatorIntents.generated.swift")
        let runs = intents.components(separatedBy: "CalculatorIntentEngine.run(specID:").count - 1
        XCTAssertEqual(
            runs, WatchCalculatorCatalog.all.count,
            "generated intents are out of sync with the catalog — regenerate"
        )
    }
}
