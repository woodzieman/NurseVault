import Foundation
import NurseVaultLLM

/// Model-free retrieval regression harness (audit §5 E-24).
///
/// Runs a scored question set through the production `SectionRanker` against
/// real bundled monographs and reports the top-1 hit per question. Exit code
/// 1 on any failure, so it can gate index/ranker/tokenizer changes instead of
/// relying on manual spot checks.
///
/// Usage:  spike-bench --retrieval-eval --drug-info-dir ../../DrugInfo
///
/// Self-contained on purpose: it loads only the handful of folders the eval
/// needs (a full-corpus parse is slow) with a minimal loader, so this file
/// has no dependencies beyond the ranker itself.
func runRetrievalEval(args: [String]) -> Int {
    var drugInfoDir: String?
    for (index, arg) in args.enumerated() {
        if arg == "--drug-info-dir", index + 1 < args.count { drugInfoDir = args[index + 1] }
    }
    guard let dir = drugInfoDir else {
        print("error: --retrieval-eval requires --drug-info-dir")
        return 2
    }
    let dirURL = URL(fileURLWithPath: dir)

    // question → expected folder-name prefix
    let evalSet: [(question: String, expected: String)] = [
        ("digoxin dosage", "Digoxin"),
        ("warfarin overdose vitamin K reversal", "Warfarin"),
        ("amiodarone interactions", "Amiodarone"),
        ("furosemide nursing considerations", "Furosemide"),
        ("lisinopril for hypertension", "Lisinopril"),
    ]

    let allFolders = (try? FileManager.default.contentsOfDirectory(atPath: dirURL.path)) ?? []
    var documents: [ReferenceDocument] = []
    var available = Set<String>()
    for (_, expected) in evalSet {
        guard available.insert(expected).inserted else { continue }
        guard let match = allFolders.first(where: { $0.hasPrefix(expected) }) else {
            print("warning: no folder for \"\(expected)\" — its question will be skipped")
            continue
        }
        let file = dirURL.appendingPathComponent(match).appendingPathComponent("drug-information.txt")
        guard let text = try? String(contentsOf: file, encoding: .utf8), !text.isEmpty else {
            print("warning: \(match)/drug-information.txt unreadable — skipped")
            continue
        }
        let sections = RawMonographSplitter.split(text: text)
        guard !sections.isEmpty else { continue }
        documents.append(ReferenceDocument(
            id: match, title: match, alternateNames: [match], sections: sections))
    }
    guard !documents.isEmpty else {
        print("error: no monographs could be loaded from \(dir)")
        return 2
    }
    print("loaded \(documents.count) monographs: \(documents.map(\.id).sorted().joined(separator: ", "))")

    var failures = 0
    for (question, expected) in evalSet {
        guard documents.contains(where: { $0.id.hasPrefix(expected) }) else {
            print("SKIP  \"\(question)\" — \(expected) monograph unavailable")
            continue
        }
        let excerpts = SectionRanker.retrieve(question: question, documents: documents)
        guard let top = excerpts.first else {
            print("FAIL  \"\(question)\" → no excerpt cleared the relevance threshold")
            failures += 1
            continue
        }
        let hit = top.documentID.hasPrefix(expected)
        let scoreText = String(format: "%.2f", top.score)
        print("\(hit ? "PASS" : "FAIL")  \"\(question)\" → [\(scoreText)] \(top.documentID)"
            + (hit ? "" : "  (expected \(expected)…)"))
        if !hit { failures += 1 }
    }
    print(failures == 0 ? "retrieval eval: all passed" : "retrieval eval: \(failures) failure(s)")
    return failures
}
