// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "NurseVaultLLM",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "NurseVaultLLM", targets: ["NurseVaultLLM"])
    ],
    dependencies: [
        // Reused for VaultSearch.normalize (case/diacritic folding) so grounding
        // retrieval folds text exactly like the app's reference search does.
        .package(path: "../NurseVaultCore")
    ],
    targets: [
        // Prebuilt from ggml-org/llama.cpp release b13037 (llama-b13037-xcframework.zip).
        // Slices: ios-arm64 (device), macos-arm64_x86_64. Metal enabled. No simulator slice.
        .binaryTarget(name: "llama", path: "vendor/build-apple/llama.xcframework"),
        .target(
            name: "NurseVaultLLM",
            dependencies: [
                "llama",
                .product(name: "NurseVaultCore", package: "NurseVaultCore")
            ]
        ),
        // Headless benchmark CLI used to validate the engine on macOS/devices.
        .executableTarget(
            name: "spike-bench",
            dependencies: ["NurseVaultLLM"]
        ),
        .testTarget(
            name: "NurseVaultLLMTests",
            dependencies: ["NurseVaultLLM"]
        )
    ]
)