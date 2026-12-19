import Testing
import Foundation
@testable import NurseVaultLLM

/// Unit tests for the pure stages of the split-model download pipeline:
/// piece assembly (streaming concatenation + size enforcement) and SHA-256
/// integrity hashing. The network stage was verified end-to-end against the
/// models-v1 release (download → reassemble → hash match).
struct ModelDownloaderTests {

    private func makeTempDir() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("NVLlmTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test("assemble concatenates pieces in order and enforces expected size")
    func assembleConcatenatesPieces() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let partA = dir.appendingPathComponent("model.gguf.001")
        let partB = dir.appendingPathComponent("model.gguf.002")
        let dataA = Data(repeating: 0x41, count: 1_000)
        let dataB = Data(repeating: 0x42, count: 250)
        try dataA.write(to: partA)
        try dataB.write(to: partB)

        let assembled = dir.appendingPathComponent("model.gguf")
        try ModelDownloader.assemble(parts: [partA, partB], into: assembled, expectedSize: 1_250)

        let data = try Data(contentsOf: assembled)
        #expect(data.count == 1_250)
        #expect(data == dataA + dataB)
    }

    @Test("assemble throws and cleans up when total size is wrong")
    func assembleRejectsWrongSize() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let part = dir.appendingPathComponent("model.gguf.001")
        try Data(repeating: 0x41, count: 500).write(to: part)

        let assembled = dir.appendingPathComponent("model.gguf")
        #expect(throws: ModelDownloaderError.self) {
            try ModelDownloader.assemble(parts: [part], into: assembled, expectedSize: 999)
        }
        #expect(FileManager.default.fileExists(atPath: assembled.path) == false)
    }

    @Test("sha256 matches the canonical abc test vector")
    func sha256KnownVector() throws {
        let dir = try makeTempDir()
        defer { try? FileManager.default.removeItem(at: dir) }

        let url = dir.appendingPathComponent("abc.txt")
        try Data("abc".utf8).write(to: url)

        #expect(try ModelDownloader.sha256(of: url)
            == "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad")
    }

    @MainActor
    @Test("hosted model catalog is internally consistent")
    func hostedModelCatalogConsistent() {
        let model = ModelDownloader.hostedModel
        #expect(model.partURLs.count == model.partSizes.count)
        // Release URLs must be real https URLs (guards the no-force-unwrap
        // fallback in releaseURL).
        for url in model.partURLs {
            #expect(url.scheme == "https")
            #expect(url.host == "github.com")
        }
        #expect(model.partSizes.reduce(0, +) == model.totalSizeBytes)
        #expect(model.sha256.count == 64)
        #expect(model.sha256 == model.sha256.lowercased())
        // Per-piece hashes (audit F5): one per piece, lowercase 64-hex.
        #expect(model.partSHA256.count == model.partURLs.count)
        for hash in model.partSHA256 {
            #expect(hash.count == 64)
            #expect(hash == hash.lowercased())
        }
        // The piece hashes must be distinct (a copy-paste error would make
        // per-piece verification useless).
        #expect(Set(model.partSHA256).count == model.partSHA256.count)
    }
}
