// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NurseVaultCore",
    // The shipped watchOS floor is 26.0, enforced by the app/widget/test
    // targets' WATCHOS_DEPLOYMENT_TARGET (the package platform declaration
    // is only a minimum; Xcode compiles the package at the target's floor).
    // This stays at .v10 because .watchOS(.v26) requires swift-tools-version
    // 6.2 (PackageDescription 6.2) and the packages are on 6.0 — bumping the
    // tools version is out of scope for the floor raise, and the package
    // itself contains no watchOS-26-only code.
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
