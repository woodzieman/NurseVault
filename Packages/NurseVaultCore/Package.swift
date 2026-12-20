// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NurseVaultCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10)
    ],
    products: [
        .library(name: "NurseVaultCore", targets: ["NurseVaultCore"])
    ],
    targets: [
        .target(
            name: "CompressionCompat",
            publicHeadersPath: "include",
            cSettings: [.headerSearchPath("include")],
            linkerSettings: [
                // Apple's libcompression (COMPRESSION_BROTLI). System library;
                // present on every platform this package supports.
                .linkedLibrary("compression")
            ]
        ),
        .target(
            name: "NurseVaultCore",
            dependencies: ["CompressionCompat"]
            // No bundled resources: the watch's reference data ships in the
            // watch app target (`Sources/Watch/Resources/WatchReference/`, built
            // by `scripts/build_watch_reference.py`). The older compact indices
            // (WatchDrugIndex.txt / WatchMerckIndex.txt.zlib) are no longer read
            // by any code and are no longer bundled.
        ),
        .testTarget(
            name: "NurseVaultCoreTests",
            dependencies: ["NurseVaultCore"]
        ),
        // Emits the calculator catalog as JSON — input for
        // scripts/generate_calc_intents.py. Reading the compiled catalog
        // (not Swift source) means the generator can never drift from specs.
        .executableTarget(
            name: "CatalogDump",
            dependencies: ["NurseVaultCore"],
            path: "Tools/CatalogDump"
        )
    ]
)
