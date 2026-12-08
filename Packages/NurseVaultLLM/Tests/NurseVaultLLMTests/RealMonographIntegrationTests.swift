import Testing
import Foundation
@testable import NurseVaultLLM

/// Validates retrieval against the *real* bundled monographs in the repo's
/// `DrugInfo/` folder. Skipped automatically when the data isn't present (e.g.
/// checkouts without the reference bundle), so it never breaks builds — but on
/// a working copy it exercises the exact text the app ships with, including
/// both source styles: clean Merck-native text and noisy Davis OCR scans.
@Suite("Real monograph retrieval")
struct RealMonographIntegrationTests {
    /// Repo root, derived from this file's location:
    /// <root>/Packages/NurseVaultLLM/Tests/<suite>/<file>.swift
    static var repoRoot: URL {
        var url = URL(fileURLWithPath: #filePath)
        for _ in 0..<5 { url.deleteLastPathComponent() }
        return url
    }

    static var drugInfoDirectory: URL { repoRoot.appendingPathComponent("DrugInfo") }

    static func folder(startingWith prefix: String) -> String? {
        (try? FileManager.default.contentsOfDirectory(atPath: drugInfoDirectory.path))?
            .first { $0.hasPrefix(prefix) }
    }

    static var warfarinFolder: String? { folder(startingWith: "Warfarin") }
    static let digoxinFolder = "Digoxin and Digitek" // Davis-sourced OCR scan

    static var merckFileAvailable: Bool {
        guard let wf = warfarinFolder else { return false }
        return FileManager.default.fileExists(
            atPath: drugInfoDirectory.appendingPathComponent(wf)
                .appendingPathComponent("drug-information.txt").path
        )
    }

    static var digoxinFileAvailable: Bool {
        FileManager.default.fileExists(
            atPath: drugInfoDirectory.appendingPathComponent(digoxinFolder)
                .appendingPathComponent("drug-information.txt").path
        )
    }

    /// Loads a real monograph into the retriever's document shape using the
    /// debug splitter (the app itself bridges DrugLibrary's richer parser,
    /// which additionally canonicalizes titles and strips boilerplate).
    private func loadDocument(folder: String, alternateNames: [String] = []) throws -> ReferenceDocument {
        let file = Self.drugInfoDirectory
            .appendingPathComponent(folder)
            .appendingPathComponent("drug-information.txt")
        let text = try String(contentsOf: file, encoding: .utf8)
        let sections = RawMonographSplitter.split(text: text)
        #expect(!sections.isEmpty, "\(folder): splitter produced no sections")
        return ReferenceDocument(
            id: folder, title: folder, alternateNames: alternateNames, sections: sections
        )
    }

    @Test("Merck-native monograph splits into recognizable titled sections",
          .enabled(if: Self.merckFileAvailable))
    func merckFileSplits() throws {
        guard let wf = Self.warfarinFolder else { return }
        let document = try loadDocument(folder: wf)
        // A full monograph should yield multiple sections; a single blob would
        // mean the header heuristic stopped working on real data.
        #expect(document.sections.count >= 5)
        let titled = document.sections.compactMap(\.title)
        #expect(titled.count >= 3, "expected titled sections in Merck-native monograph")
    }

    @Test("Clinical question retrieves the right drug's content from real text",
          .enabled(if: Self.merckFileAvailable && Self.digoxinFileAvailable))
    func clinicalQuery() throws {
        guard let wf = Self.warfarinFolder else { return }
        // Warfarin (clean Merck text) competes with digoxin (noisy Davis OCR).
        let warfarin = try loadDocument(folder: wf, alternateNames: ["Coumadin", "Jantoven"])
        let digoxin = try loadDocument(folder: Self.digoxinFolder)

        let excerpts = SectionRanker.retrieve(
            question: "warfarin dosage and INR monitoring",
            documents: [digoxin, warfarin] // noisy doc listed first on purpose
        )
        #expect(!excerpts.isEmpty, "retrieval found nothing for a core clinical query")
        #expect(excerpts.allSatisfy { $0.documentID == wf },
                "noisy distractor document hijacked the results")
        let joined = excerpts.map { $0.text.lowercased() }.joined(separator: " ")
        #expect(joined.contains("warfarin"))

        // Prompt assembly end-to-end on real text.
        let prompt = GroundingPromptBuilder.build(
            question: "warfarin dosage and INR monitoring", excerpts: excerpts
        )
        #expect(prompt?.userPrompt.contains("[S1]") == true)
    }

    @Test("Brand-name boost survives noisy OCR-sourced monographs",
          .enabled(if: Self.merckFileAvailable && Self.digoxinFileAvailable))
    func brandQuery() throws {
        guard let wf = Self.warfarinFolder else { return }
        let digoxin = try loadDocument(
            folder: Self.digoxinFolder, alternateNames: ["Lanoxicaps", "Digitek"]
        )
        let warfarin = try loadDocument(folder: wf)

        // Warfarin is listed first on purpose — the brand-name boost must
        // overcome candidate ordering and clean-text advantages.
        let excerpts = SectionRanker.retrieve(
            question: "lanoxicaps toxicity signs", documents: [warfarin, digoxin]
        )
        #expect(excerpts.first?.documentID == Self.digoxinFolder)
    }
}