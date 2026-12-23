import XCTest
@testable import NurseVaultCore

/// Data-integrity regression test for the bundled calculator manifest
/// (plan Part B Phase 0): no duplicate rows, no orphan files, every ported
/// spec resolves to a row, and the forward/reverse mapping round-trips.
/// Locates the manifest relative to this file and skips when the package is
/// built outside the app tree.
final class ManifestIntegrityTests: XCTestCase {

    private struct Row: Decodable { let file: String }
    private struct Manifest: Decodable { let calculators: [Row] }

    private var manifestURL: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent() // Tests/NurseVaultCoreTests
            .deletingLastPathComponent() // Tests
            .deletingLastPathComponent() // NurseVaultCore
            .deletingLastPathComponent() // Packages
            .deletingLastPathComponent() // repo root
            .appendingPathComponent("Sources/iOS/Resources/ClinicalCalculators/Data/manifest.json")
    }

    private var dataDirectory: URL {
        manifestURL.deletingLastPathComponent()
    }

    /// (manifest rows, their file names). Skips the whole suite when the
    /// manifest is unreachable (e.g. package checked out standalone).
    /// Post-cutover the manifest is provenance-only: no HTML files are
    /// expected on disk.
    private func loadManifest() throws -> [String] {
        guard FileManager.default.fileExists(atPath: manifestURL.path) else {
            throw XCTSkip("manifest.json not reachable from \(manifestURL.path)")
        }
        let data = try Data(contentsOf: manifestURL)
        return try JSONDecoder().decode(Manifest.self, from: data).calculators.map(\.file)
    }

    func testNoDuplicateRows() throws {
        let fileNames = try loadManifest()
        XCTAssertEqual(
            Set(fileNames).count, fileNames.count,
            "manifest has duplicate rows: \(fileNames)"
        )
    }

    func testEveryRowHasANativeSpec() throws {
        // Phase 3 cutover: the HTML pages are gone; the manifest survives
        // for provenance only. Every row must map to a native spec
        // (the reverse of testEveryPortedSpecResolvesToARow).
        let fileNames = try loadManifest()
        let specIDs = WatchCalculatorCatalog.all.map(\.id)
        let orphans = fileNames.filter {
            CalculatorManifestMapping.specID(forManifestFile: $0, specIDs: specIDs) == nil
        }
        XCTAssertTrue(orphans.isEmpty, "manifest rows without a native spec: \(orphans)")
    }

    func testNoOrphanFiles() throws {
        let fileNames = Set(try loadManifest())
        let onDisk = try FileManager.default
            .contentsOfDirectory(atPath: dataDirectory.path)
            .filter { $0.hasSuffix(".htm") || $0.hasSuffix(".html") }
        // disclaimer-en.htm is linked from the calculator pages' disclaimers
        // and deliberately has no manifest row; anything else is an orphan.
        let orphans = onDisk.filter { $0 != "disclaimer-en.htm" && !fileNames.contains($0) }
        XCTAssertTrue(orphans.isEmpty, "files on disk without a manifest row: \(orphans)")
    }

    func testEveryPortedSpecResolvesToARow() throws {
        let fileNames = try loadManifest()
        for spec in WatchCalculatorCatalog.all {
            // ShockIndex is a documented native-only extra (no manifest row).
            guard !CalculatorManifestMapping.nativeOnlySpecIDs.contains(spec.id) else { continue }
            XCTAssertNotNil(
                CalculatorManifestMapping.matchingFileName(forSpecID: spec.id, fileNames: fileNames),
                "spec '\(spec.id)' has no manifest row"
            )
        }
    }

    func testForwardReverseRoundTripAgainstRealManifest() throws {
        let fileNames = try loadManifest()
        let specIDs = WatchCalculatorCatalog.all.map(\.id)
        for specID in specIDs {
            guard let file = CalculatorManifestMapping.matchingFileName(forSpecID: specID, fileNames: fileNames) else {
                continue // native-only spec
            }
            XCTAssertEqual(
                CalculatorManifestMapping.specID(forManifestFile: file, specIDs: specIDs),
                specID
            )
        }
    }
}
