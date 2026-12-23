import Foundation
import Observation
import NurseVaultCore

private struct ManifestRow: Decodable {
    let file: String
    let merckPage: String

    enum CodingKeys: String, CodingKey {
        case file
        case merckPage = "merck_page"
    }
}

private struct ManifestResponse: Decodable {
    let calculators: [ManifestRow]
}

/// Provenance only (Part B Phase 3 cutover): the manifest no longer
/// drives any UI or fallback rendering — every calculator is native.
/// It survives so the detail view can offer a "Merck Manual source"
/// link for each spec, keyed through `CalculatorManifestMapping`.
@MainActor
@Observable
public final class ClinicalCalculatorCatalog {
    public var isLoaded = false

    public static let shared = ClinicalCalculatorCatalog()

    private init() {}

    private var pagesByFileName: [String: String] = [:]
    private var cachedManifestURL: URL?

    public func load() {
        guard !isLoaded else { return }
        isLoaded = true
        if cachedManifestURL == nil {
            for subdirectory in ["ClinicalCalculators/Data", "Resources/ClinicalCalculators/Data", nil] {
                if let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: subdirectory) {
                    cachedManifestURL = url
                    break
                }
            }
        }
        guard let url = cachedManifestURL,
              let data = try? Data(contentsOf: url),
              let decoded = try? JSONDecoder().decode(ManifestResponse.self, from: data) else {
            return
        }
        pagesByFileName = Dictionary(uniqueKeysWithValues: decoded.calculators.map { ($0.file, $0.merckPage) })
    }

    /// Merck Manual URL for a native spec, via the shared manifest
    /// mapping (case-insensitive stems + explicit remaps).
    public func merckPage(forSpecID specID: String) -> URL? {
        guard let fileName = CalculatorManifestMapping.matchingFileName(
            forSpecID: specID, fileNames: Array(pagesByFileName.keys)
        ), let page = pagesByFileName[fileName] else { return nil }
        return URL(string: page)
    }
}
