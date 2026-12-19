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
        // Prebuilt from ggml-org/llama.cpp release b13037, fetched by
        // SwiftPM on fresh clones (checksum pinned to the release digest).
        // Slices: ios-arm64 (device), macos-arm64_x86_64. Metal enabled.
        // No simulator slice. A local copy under vendor/build-apple/ is
        // still honoured by older manifests if present; the remote target
        // is the source of truth.
        .binaryTarget(
            name: "llama",
            url: "https://github.com/ggml-org/llama.cpp/releases/download/b13037/llama-b13037-xcframework.zip",
            checksum: "be6ddb1ccfcc7d6d8b7ce98a4fad12911ffbc2bdb49a4fdb96875c57369817fa"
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