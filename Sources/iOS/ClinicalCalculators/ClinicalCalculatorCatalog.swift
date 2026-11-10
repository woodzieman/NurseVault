import Foundation
import Observation

private struct ManifestResponse: Decodable {
    let calculators: [ClinicalCalculator]
}

@MainActor
@Observable
public final class ClinicalCalculatorCatalog {
    public var calculators: [ClinicalCalculator] = []
    public var isLoading = false
    public var error: Error?

    public static let shared = ClinicalCalculatorCatalog()

    private init() {}

    private var cachedManifestURL: URL?

    public func load() {
        guard !isLoading else { return }
        isLoading = true

        if cachedManifestURL == nil {
            // Primary location after adding ClinicalCalculators as a bundle resource
            if let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: "ClinicalCalculators/Data") {
                cachedManifestURL = url
            } else if let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: "Resources/ClinicalCalculators/Data") {
                cachedManifestURL = url
            } else if let url = Bundle.main.url(forResource: "manifest", withExtension: "json", subdirectory: nil) {
                cachedManifestURL = url
            }
        }

        guard let url = cachedManifestURL else {
            self.error = NSError(domain: "ClinicalCalculatorCatalog", code: 1, userInfo: [NSLocalizedDescriptionKey: "manifest.json not found in bundle"])
            self.isLoading = false
            return
        }

        do {
            let data = try Data(contentsOf: url)
            let decoded = try JSONDecoder().decode(ManifestResponse.self, from: data)
            self.calculators = decoded.calculators
        } catch {
            self.error = error
        }
        self.isLoading = false
    }
}
