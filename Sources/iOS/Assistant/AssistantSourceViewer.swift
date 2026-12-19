import SwiftUI
import NurseVaultLLM

// MARK: - Cited source

/// An identifiable wrapper around one cited excerpt, so the source viewer can
/// be presented with `.sheet(item:)`. `RetrievedExcerpt` has no identity of
/// its own; the position (S1, S2, …) plus the document/section/text hash is
/// stable within one transcript.
struct AssistantSource: Identifiable {
    let excerpt: RetrievedExcerpt
    /// 0-based position in the answer's excerpt list — the "[S#]" label the
    /// model cited is `position + 1`.
    let position: Int

    var id: String {
        "\(position)#\(excerpt.documentID)#\(excerpt.text.hashValue)"
    }

    var label: String {
        "S\(position + 1)"
    }
}

// MARK: - Source viewer

/// The full-text viewer for a cited source (audit C-11): tapping a source row
/// in the answer's "Sources" list opens the complete, untruncated text here.
///
/// The chat's inline "[S#]" labels stay plain text — the model wrote them and
/// re-rendering them as interactive spans would fight `textSelection`. The
/// tap target is the source row itself: one tap from the answer to the
/// verification text, which is the whole point of grounding.
///
/// Resolution is per-library:
/// - **Drug**: the cited section of the monograph, untruncated.
/// - **Merck / DSM**: the whole topic (these are single-section documents).
/// - **Book**: the matched page range, parsed from the section title.
/// - **Labs / unresolvable**: the excerpt as cited, with a note — lab tables
///   are in-memory code with no "full text" to expand to.
struct AssistantSourceView: View {
    let source: AssistantSource

    @Environment(\.dismiss) private var dismiss
    @Environment(DrugLibrary.self) private var drugs
    @Environment(MerckTopicLibrary.self) private var merck
    @Environment(DsmTopicLibrary.self) private var dsm
    @Environment(PdfBookLibrary.self) private var books

    @State private var resolvedText: String?
    @State private var didResolve = false

    /// What the reader sees: the resolved full text when the library could
    /// expand it, otherwise the excerpt exactly as cited (with a note).
    private var displayText: String {
        resolvedText ?? source.excerpt.text
    }

    private var isFallback: Bool {
        !didResolve || resolvedText == nil
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    header
                    Divider()
                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
            }
            .navigationTitle(source.excerpt.documentTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        VaultClipboard.copy(displayText)
                    } label: {
                        Label("Copy text", systemImage: "doc.on.doc")
                    }
                    .accessibilityLabel("Copy cited text")
                }
            }
        }
        .task(id: source.id) {
            resolvedText = await SourceResolver.resolve(
                source.excerpt,
                drugs: drugs,
                merck: merck,
                dsm: dsm,
                books: books
            )
            didResolve = true
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let section = source.excerpt.sectionTitle, !section.isEmpty {
                Text(section)
                    .font(VaultTypography.headline)
            }
            HStack(spacing: 6) {
                Image(systemName: "text.book.closed")
                .accessibilityHidden(true)
                Text("Cited as [\(source.label)] in the answer")
            }
            .font(VaultTypography.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var content: some View {
        if !didResolve {
            ProgressView("Loading source…")
                .frame(maxWidth: .infinity, minHeight: 120)
        } else {
            Text(displayText)
                .font(VaultTypography.body)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            if isFallback {
                Label("Shown as cited in the answer — the full source could not be expanded.",
                      systemImage: "info.circle")
                    .font(VaultTypography.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Resolution

/// Resolves a cited excerpt back to the full text of its source document,
/// asking each bundled library in turn. Pure lookup — no ranking, no model —
/// so the viewer always shows exactly what the monograph/topic/page says.
@MainActor
enum SourceResolver {
    static func resolve(
        _ excerpt: RetrievedExcerpt,
        drugs: DrugLibrary,
        merck: MerckTopicLibrary,
        dsm: DsmTopicLibrary,
        books: PdfBookLibrary
    ) async -> String? {
        // Drug monographs: the cited section, untruncated.
        if let entry = drugs.entries.first(where: { $0.folderName == excerpt.documentID }),
           let parsed = await drugs.detailedContent(for: entry) {
            if let sectionTitle = excerpt.sectionTitle {
                if sectionTitle == "Nursing Quick-Reference Summary" {
                    return parsed.summary
                        .map { "\($0.key): \($0.value)" }
                        .joined(separator: "\n")
                }
                return parsed.sections.first(where: { $0.title == sectionTitle })?.content
            }
            // No section title: the whole monograph.
            var text = parsed.summary
                .map { "\($0.key): \($0.value)" }
                .joined(separator: "\n")
            for section in parsed.sections {
                text += "\n\n\(section.title)\n\(section.content)"
            }
            return text
        }

        // Merck topics: single-section documents — the excerpt is the whole
        // topic (truncated by the ranker), so the resolution is the full text.
        if let entry = merck.entries.first(where: { $0.id == excerpt.documentID }),
           let text = await merck.fullText(for: entry) {
            return text
        }

        // DSM-5-TR entries: same shape as Merck.
        if let entry = dsm.entries.first(where: { $0.id == excerpt.documentID }),
           let text = await dsm.fullText(for: entry) {
            return text
        }

        // Books: the matched page range, parsed from the section title
        // ("Page 123" / "Pages 12–15").
        if let entry = books.entries.first(where: { $0.id == excerpt.documentID }),
           let raw = await books.text(for: entry) {
            let pages = PdfBookTextStore.splitPages(raw)
            if let (first, last) = parsePageRange(excerpt.sectionTitle),
               first >= 1, last <= pages.count, first <= last {
                return (first...last)
                    .map { pages[$0 - 1] }
                    .joined(separator: "\n\n")
            }
            return nil
        }

        // Labs and anything unresolvable: no "full text" to expand to —
        // the viewer falls back to the excerpt as cited.
        return nil
    }

    /// Parses "Page 123" → (123, 123) and "Pages 12–15" → (12, 15).
    /// Returns nil when the title carries no page numbers.
    private static func parsePageRange(_ title: String?) -> (Int, Int)? {
        guard let title else { return nil }
        let numbers = title
            .split(whereSeparator: { !($0.isNumber) })
            .compactMap { Int($0) }
        guard let first = numbers.first else { return nil }
        let last = numbers.count > 1 ? numbers[1] : first
        return first <= last ? (first, last) : (last, first)
    }
}