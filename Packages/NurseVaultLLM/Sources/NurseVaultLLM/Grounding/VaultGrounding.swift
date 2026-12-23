import Foundation
import NurseVaultCore

// MARK: - Vault (user document) grounding

/// Maps the user's vault documents — imported files, notes, and camera/OCR
/// scans (facility policy handbooks, unit procedures, "the way we do it
/// here" references) — into priority-boosted `ReferenceDocument`s so the
/// assistant grounds answers in the user's own data **first**, ahead of the
/// bundled references.
///
/// The mapping is a pure function (no CoreData, no Library): the app-side
/// provider collects `(id, title, sectionName, text)` per document and hands
/// them over, which keeps the chunking + boost rules unit-testable without a
/// simulator.
public enum VaultGrounding {
    /// Priority boost for vault sections. Sized against the ranker's score
    /// shape (2.5×title coverage + 1.0×body coverage + 1.0 phrase bonus + up
    /// to 1.5 name bonus; tiers: ≥2.0 strong, ≥0.75 related): a vault section
    /// with a modest match (raw ≈ 0.5) outranks a bundled-reference section
    /// with a slightly better raw match (≤ 1.0 − ε ties break to the vault),
    /// while a strong monograph title match (≥ 2.0) still wins outright.
    /// Applied after the relevance gate (see `SectionRanker`), so it can
    /// never pull in a section that scored below `minimumScore`.
    public static let priorityBoost: Double = 0.5

    /// Target size for chunked sections — below the ranker's
    /// `maxSectionChars` (2,600) so policy clauses survive ranking whole
    /// instead of being truncated mid-paragraph.
    public static let chunkTargetChars = 1_800

    /// One vault document as the mapper sees it. The provider resolves the
    /// text (`noteText` for notes/scans, the cached `extractedText` for
    /// imported PDFs/text) before calling.
    public struct DocumentInput: Sendable, Hashable {
        public let id: String
        public let title: String
        /// The vault section the document lives in (e.g. "Facility Policies"),
        /// if any — used in citation labels.
        public let sectionName: String?
        public let text: String

        public init(id: String, title: String, sectionName: String? = nil, text: String) {
            self.id = id
            self.title = title
            self.sectionName = sectionName
            self.text = text
        }
    }

    /// Maps vault documents to priority-boosted reference documents.
    ///
    /// - Short documents (≤ `chunkTargetChars`) become a single-section
    ///   document titled with the vault section name (when known).
    /// - Longer documents are split on paragraph boundaries (`ArticleParagraphs`)
    ///   and packed into ≤ `chunkTargetChars` sections labeled "Part i/n", so
    ///   the ranker selects the relevant policy clause rather than the whole
    ///   handbook. A single paragraph longer than the target stays whole
    ///   (the ranker truncates it with a marker if it must).
    /// - Documents with no usable text (image-only photos) are skipped.
    public static func documents(from inputs: [DocumentInput]) -> [ReferenceDocument] {
        var result: [ReferenceDocument] = []
        result.reserveCapacity(inputs.count)
        for input in inputs {
            let trimmed = input.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            let sections: [ReferenceSection]
            if trimmed.count <= chunkTargetChars {
                sections = [ReferenceSection(title: input.sectionName, text: trimmed)]
            } else {
                let paragraphs = ArticleParagraphs.paragraphs(in: trimmed)
                var chunks: [String] = []
                var current = ""
                for paragraph in paragraphs {
                    if current.isEmpty {
                        current = paragraph
                    } else if current.count + paragraph.count + 1 <= chunkTargetChars {
                        current += "\n" + paragraph
                    } else {
                        chunks.append(current)
                        current = paragraph
                    }
                }
                if !current.isEmpty { chunks.append(current) }
                let total = chunks.count
                sections = chunks.enumerated().map { index, chunk in
                    ReferenceSection(
                        title: "\(input.sectionName ?? input.title) · Part \(index + 1)/\(total)",
                        text: chunk
                    )
                }
            }

            result.append(ReferenceDocument(
                id: input.id,
                title: input.title,
                sections: sections,
                priorityBoost: priorityBoost
            ))
        }
        return result
    }
}
