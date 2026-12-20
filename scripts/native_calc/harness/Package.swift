// swift-tools-version: 6.0
// Diff harness: runs WatchCalculatorSpec compute closures against input
// vectors and prints JSON results, for comparison with the Node oracle
// (oracle.js) that runs the ORIGINAL Merck JS. Scratch tooling — lives
// outside the app's build graph on purpose.
import PackageDescription

let package = Package(
    name: "CalcDiffHarness",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(path: "../../../Packages/NurseVaultCore")
    ],
    targets: [
        .executableTarget(
            name: "CalcDiff",
            dependencies: [.product(name: "NurseVaultCore", package: "NurseVaultCore")]
        )
    ]
)
