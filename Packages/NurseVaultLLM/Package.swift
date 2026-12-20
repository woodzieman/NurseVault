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
        // Local path target: Core tests and the app share one source of
        // truth, and UI-test builds resolve without network access.
        .package(path: "../NurseVaultCore")
    ],
    targets: [
        // Assembled by scripts/fetch_llama_artifact.sh (idempotent — run it
        // once after a fresh clone; needs cmake, ~1 min cached). The device
        // + macOS slices are the official ggml-org/llama.cpp b13037 release
        // binary, SHA-256-verified on every assembly against the digest below;
        // the ios-arm64-simulator slice is built from the SAME tag (CPU-only,
        // test-only) because upstream ships no simulator slice — without it
        // the app cannot build for Simulator and the UI tests cannot run.
        // Official zip sha256: be6ddb1ccfcc7d6d8b7ce98a4fad12911ffbc2bdb49a4fdb96875c57369817fa
        .binaryTarget(
            name: "llama",
            path: "Artifacts/llama.xcframework"
        ),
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