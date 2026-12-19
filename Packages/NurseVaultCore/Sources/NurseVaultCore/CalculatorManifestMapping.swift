import Foundation

// MARK: - Native calculator spec ↔ Merck manifest mapping
//
// The iOS calculator list is manifest-driven (`ClinicalCalculators/Data/
// manifest.json`: 174 rows, 172 unique files), while native specs are keyed
// by `WatchCalculatorSpec.id`. Most ids equal their source file stem
// (case-insensitively); a few don't, one spec merges two source files, and
// one spec has no manifest source at all. Siri's "open calculator" intent
// (and any future spec→row deep link) needs that mapping in one place.

public enum CalculatorManifestMapping {
    /// Spec ids whose names diverge from their manifest source file(s).
    /// Values are manifest file stems in preference order (first match
    /// wins at lookup). `TBW_Watson` merges the two sex-specific Watson
    /// sources into one spec, so both stems are listed.
    static let remaps: [String: [String]] = [
        "MeanArterialPressure": ["MeanVascPres"],
        "TBW_Watson": ["TBW_M_Watson", "TBW_W_Watson"],
    ]

    /// Spec ids transcribed without a manifest row — extra native-only
    /// calculators. Recognized here so callers can tell "no source" from
    /// "not yet mapped".
    static let nativeOnlySpecIDs: Set<String> = ["ShockIndex"]

    /// Manifest file stems a spec id may correspond to (usually just its
    /// own id). Empty when the spec has no manifest source.
    public static func manifestStems(forSpecID specID: String) -> [String] {
        if let remapped = remaps[specID] { return remapped }
        if nativeOnlySpecIDs.contains(specID) { return [] }
        return [specID]
    }

    /// Strips a path and `.htm`/`.html` extension, then folds case.
    static func stem(ofManifestFile fileName: String) -> String {
        var stem = (fileName as NSString).lastPathComponent
        let lowered = stem.lowercased()
        if lowered.hasSuffix(".html") {
            stem = String(stem.dropLast(".html".count))
        } else if lowered.hasSuffix(".htm") {
            stem = String(stem.dropLast(".htm".count))
        }
        return stem.lowercased()
    }

    /// The manifest file whose stem matches a spec id, if any. Comparison
    /// is exact-on-stem, case-insensitive, extension-free
    /// ("PERC" ↔ "perc.htm"; "MELD" never matches "MELDx.htm").
    public static func matchingFileName(forSpecID specID: String, fileNames: [String]) -> String? {
        let stems = Set(manifestStems(forSpecID: specID).map { $0.lowercased() })
        guard !stems.isEmpty else { return nil }
        return fileNames.first { stems.contains(stem(ofManifestFile: $0)) }
    }
}
