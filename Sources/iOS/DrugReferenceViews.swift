import SwiftUI
import NurseVaultCore
import OSLog

/// The "Drug Reference" column: a searchable list of the bundled drugs,
/// drilling into the full drug information. Read-only by design — the
/// reference ships with the app and is not part of the editable vault.
struct DrugReferenceView: View {
    @Environment(DrugLibrary.self) private var drugs

    /// A drug chosen from the universal search; opened (with the list
    /// filtered to it) when the view appears.
    var initialEntry: DrugEntry? = nil
    var onEntryOpened: (() -> Void)? = nil

    @State private var searchText = ""
    @State private var contentHits: [DrugSearchHit] = []
    @State private var isScanning = false
    @State private var path: [DrugEntry] = []
    /// The letter section the list is currently scrolled to, driven by the
    /// alphabet index bar (tap/drag) and kept in sync as the user scrolls.
    @State private var scrollTargetLetter: String?

    /// The full A–Z (+ "#") alphabet the index bar renders.
    private static let alphabet: [String] = {
        var letters: [String] = []
        for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" { letters.append(String(ch)) }
        letters.append("#")
        return letters
    }()

    /// The letter-sectioned drug list (rows + the content-scan indicator).
    ///
    /// A `ScrollView` + `LazyVStack` (not a `List`) so the alphabet index
    /// bar can jump with `ScrollViewReader.scrollTo`: `.scrollPosition(id:)`
    /// does not resolve ids in a `List` reliably (neither on `Section`
    /// headers nor on row content), which left the bar visibly dead.
    @ViewBuilder
    private var drugList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(sectionedHits) { section in
                        Text(section.id)
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                            .padding(.bottom, 4)
                            #if canImport(UIKit)
                            .background(Color(.systemGroupedBackground))
                            #else
                            .background(Color(nsColor: .windowBackgroundColor))
                            #endif
                            // Scroll target for the index bar; unique per
                            // section (one header per letter).
                            .id(section.id)
                        ForEach(section.hits) { hit in
                            NavigationLink(value: hit.entry) {
                                DrugRow(entry: hit.entry, snippet: hit.snippet)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            Divider()
                                .padding(.leading, 16)
                        }
                    }
                    if isScanning {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("Searching content…")
                        }
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(12)
                    }
                }
            }
            // Jump-to-letter: the index bar sets `scrollTargetLetter`;
            // scroll the matching section header to the top. (One-way:
            // manual scrolling doesn't need to write the selection back.)
            .onChange(of: scrollTargetLetter) { _, letter in
                guard let letter else { return }
                withAnimation(.easeOut(duration: 0.25)) {
                    proxy.scrollTo(letter, anchor: .top)
                }
            }
        }
    }

    /// The A–Z index bar overlaid on the right edge; hidden when there are
    /// no rows (e.g. an empty search) so it never floats over nothing.
    @ViewBuilder
    private var indexBarOverlay: some View {
        if !sectionedHits.isEmpty {
            AlphabetIndexBar(
                letters: Self.alphabet,
                available: Set(sectionedHits.map(\.id)),
                onSelect: { letter in scrollTargetLetter = letter }
            )
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            drugList
                // The alphabet bar is the scroll indicator; hide the
                // native grey thumb that otherwise appears alongside it
                // while scrolling (two competing sliders on the right edge).
                .scrollIndicators(.hidden)
                .overlay(alignment: .trailing) { indexBarOverlay }
                .overlay { emptyState }
                .searchable(text: $searchText, prompt: "Name, brand, or content")
                .navigationTitle("Drug Reference")
                .navigationDestination(for: DrugEntry.self) { entry in
                    DrugDetailView(entry: entry)
                }
                .task(id: searchText) {
                    await runContentSearch()
                }
        }
        .onAppear {
            if let entry = initialEntry {
                // Open the chosen drug and filter the list to it, so going
                // back lands on a short, relevant list.
                searchText = entry.drugName
                path.append(entry)
                onEntryOpened?()
            }
        }
        .onChange(of: initialEntry) { _, entry in
            // This tab is retained (hidden) when another tab is selected, so
            // `onAppear` doesn't re-fire for a later universal-search choice;
            // react to a new entry arriving while the tab is retained.
            guard let entry else { return }
            searchText = entry.drugName
            path.append(entry)
            onEntryOpened?()
        }
    }

    // MARK: - Search

    /// The rows to show: everything when the query is empty; otherwise
    /// the name hits plus the (debounced, background) content hits,
    /// deduplicated by drug.
    private var visibleHits: [DrugSearchHit] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            return drugs.entries.map { DrugSearchHit(entry: $0) }
        }
        var best: [String: DrugSearchHit] = [:]
        for hit in contentHits { best[hit.id] = hit }
        for hit in drugs.nameHits(for: query) {
            if best[hit.id] == nil { best[hit.id] = hit }
        }
        return best.values.sorted {
            $0.entry.drugName.localizedCaseInsensitiveCompare($1.entry.drugName) == .orderedAscending
        }
    }

    /// A letter group of drug rows. Identifiable so `List`/`ForEach` can
    /// key it and `.scrollPosition(id:)` can jump to it.
    private struct LetterSection: Identifiable {
        let id: String
        let hits: [DrugSearchHit]
    }

    /// `visibleHits` grouped into letter sections for the index-bar list.
    /// Each group's id is the drug name's first letter (uppercased), or "#"
    /// when it starts with a digit/symbol. Groups appear in alphabetical
    /// order; within a group the existing sort order is preserved. Only
    /// letters that actually have hits are included, so the index bar's
    /// available set always matches what's on screen.
    private var sectionedHits: [LetterSection] {
        let grouped = Dictionary(grouping: visibleHits) { hit in
            Self.sectionKey(for: hit.entry.drugName)
        }
        return grouped.keys.sorted().map { key in
            LetterSection(id: key, hits: grouped[key] ?? [])
        }
    }

    /// The index-bar section key for a drug name: its first letter
    /// (uppercased, locale-aware), or "#" for anything non-alphabetic.
    static func sectionKey(for drugName: String) -> String {
        guard let first = drugName.unicodeScalars.first else { return "#" }
        // Uppercase the scalar so "amoxicillin" and "Amoxicillin" group together.
        let upper = Character(first).uppercased()
        if let letter = upper.uppercased().first, letter.isLetter, letter.isASCII {
            return String(letter)
        }
        return "#"
    }

    private func runContentSearch() async {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard query.count >= 2 else {
            contentHits = []
            isScanning = false
            return
        }
        isScanning = true
        contentHits = []
        // Retyping cancels this task (via `.task(id:)`), so only a paused
        // query pays for a full scan of the bundled files.
        do {
            try await Task.sleep(for: .milliseconds(300))
        } catch {
            return
        }
        let hits = await drugs.contentHits(for: query)
        guard !Task.isCancelled else { return }
        contentHits = hits
        isScanning = false
    }

    // MARK: - Empty states

    @ViewBuilder
    private var emptyState: some View {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if drugs.isMissing {
            ContentUnavailableView(
                "Drug Reference Unavailable",
                systemImage: "cross.case",
                description: Text("The bundled drug information wasn't found in this app.")
            )
        } else if query.isEmpty, drugs.isLoading, visibleHits.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                Text("Loading drug reference…")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
        } else if visibleHits.isEmpty {
            ContentUnavailableView(
                query.isEmpty ? "No Drugs" : "No Matches",
                systemImage: query.isEmpty ? "pills" : "magnifyingglass",
                description: Text(
                    query.isEmpty
                        ? "The bundled reference is empty."
                        : "Nothing in the reference matches “\(query)”.")
                )
        }
    }
}

// MARK: - Rows

struct DrugRow: View {
    let entry: DrugEntry
    let snippet: String?

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "pills")
            .accessibilityHidden(true)
                .font(.title3)
                .foregroundStyle(.tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.drugName)
                    .lineLimit(2)
                if let snippet {
                    Text(snippet)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                } else if !entry.brandNames.isEmpty {
                    Text(brandSummary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Drug: \(entry.drugName)\n\(snippet ?? brandSummary)")
    }

    private var brandSummary: String {
        let shown = entry.brandNames.prefix(3).joined(separator: ", ")
        let extra = entry.brandNames.count > 3 ? " +\(entry.brandNames.count - 3) more" : ""
        return shown + extra
    }
}

// MARK: - Detail

struct DrugDetailView: View {
    @Environment(DrugLibrary.self) private var drugs
    let entry: DrugEntry

    @State private var parsed: DrugInfoParsed?
    @State private var didLoad = false
    @State private var showAsk = false

    /// The full "Nursing Implications" content for the top card, or nil
    /// when the monograph has none. Prefers the complete section text
    /// (Davis `NURSING IMPLICATIONS`); falls back to the Quick Reference
    /// Summary's "Nursing" line (Merck `Key Nursing Considerations`).
    private var nursingContent: String? {
        guard let parsed else { return nil }
        if let section = parsed.sections.first(where: { $0.title == "Nursing Implications" }),
           !section.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return section.content
        }
        if let nursing = parsed.summary.first(where: { $0.key == "Nursing" })?.value,
           !nursing.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return nursing
        }
        return nil
    }

    /// The detailed sections minus "Nursing Implications" (surfaced at the
    /// top instead), so the nursing content isn't shown twice.
    private var detailedSectionsWithoutNursing: [DrugSection] {
        parsed?.sections.filter { $0.title != "Nursing Implications" } ?? []
    }

    var body: some View {
        ScrollView {
            if didLoad {
                if let parsed {
                    VStack(alignment: .leading, spacing: 20) {
                        // Nursing Implications — surfaced first so the
                        // nursing-specific guidance is immediately visible
                        // rather than buried in the collapsible sections.
                        if let nursing = nursingContent {
                            VStack(alignment: .leading, spacing: 8) {
                                Label("Nursing Implications", systemImage: "cross.case.fill")
                                    .font(.headline)
                                    .foregroundStyle(VaultSemanticColor.alert)
                                Text(nursing)
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding()
                            .background(VaultSemanticColor.alert.opacity(0.1))
                            .cornerRadius(8)
                        }

                        // Summary Section
                        if !parsed.summary.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Quick Reference Summary")
                                    .font(.headline)
                                    .foregroundStyle(.secondary)

                                // Grid instead of a fixed 120-pt column so keys
                                // and values reflow at accessibility text sizes
                                // (audit §8.2).
                                Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 6) {
                                    ForEach(parsed.summary, id: \.key) { pair in
                                        GridRow {
                                            Text("\(pair.key):")
                                                .fontWeight(.medium)
                                            Text(pair.value)
                                        }
                                    }
                                }
                            }
                            .padding()
                            .background(Color.secondary.opacity(0.1))
                            .cornerRadius(8)
                        }

                        // Detailed Sections ("Nursing Implications" is
                        // surfaced at the top, so it's excluded here).
                        if !detailedSectionsWithoutNursing.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(detailedSectionsWithoutNursing) { section in
                                    DisclosureGroup(section.title) {
                                        Text(section.content)
                                            .textSelection(.enabled)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(.vertical, 4)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        } else if parsed.summary.isEmpty, nursingContent == nil {
                           ContentUnavailableView(
                                "No Detailed Information",
                                systemImage: "doc.questionmark",
                                description: Text("Information for this drug is unavailable.")
                            )
                        }
                    }
                } else if !entry.hasInfo {
                    ContentUnavailableView(
                        "No Information",
                        systemImage: "doc.questionmark",
                        description: Text("This drug doesn't have an information file.")
                    )
                    .padding()
                } else {
                    ContentUnavailableView(
                        "Unable to Load",
                        systemImage: "doc.badge.exclamationmark",
                        description: Text(
                            "The drug information file exists but could not be read."
                        )
                    )
                    .padding()
                }
            } else {
                ProgressView("Loading…")
                    .padding()
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .navigationTitle(entry.drugName)
        .toolbar {
            // Grounded on-device AI Q&A scoped to this monograph. Hidden when
            // the info file is missing — there would be nothing to retrieve from.
            if entry.hasInfo {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showAsk = true
                    } label: {
                        Label("Ask AI", systemImage: "sparkles")
                    }
                    .accessibilityLabel("Ask about \(entry.drugName) with on-device AI")
                }
            }
            if let parsed, let summaryText = Self.shareText(from: parsed) {
                ToolbarItem(placement: .primaryAction) {
                    ShareLink(item: summaryText) {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .sheet(isPresented: $showAsk) {
            AskAboutDrugSheet(entry: entry)
        }
        .task(id: entry) {
            let entryToLoad = entry
            let logger = Logger(subsystem: "com.josephwoods.nursevault", category: "DrugReference")
            logger.debug("Drug detail task started for \(entryToLoad.drugName)")
            let loaded = await drugs.detailedContent(for: entryToLoad)
            // `.task(id:)` cancels the previous task run when the destination
            // changes; never commit a stale fetch into the new state.
            if Task.isCancelled { return }
            parsed = loaded
            didLoad = true
            // Siri Suggestions: donate the opened card once per launch —
            // only when the monograph actually loaded, so a broken card is
            // never suggested (audit 4th-pass improvements 16/18).
            if loaded != nil {
                await IntentDonations.donateDrug(folderName: entryToLoad.folderName)
            }
        }
    }

    /// Builds a shareable text representation of the drug info.
    static func shareText(from parsed: DrugInfoParsed) -> String? {
        var text = ""
        if !parsed.summary.isEmpty {
            text += "Quick Reference Summary\n\n"
            for pair in parsed.summary {
                text += "\(pair.key): \(pair.value)\n"
            }
            text += "\n"
        }
        for section in parsed.sections {
            text += "\(section.title)\n\(section.content)\n\n"
        }
        return text.isEmpty ? nil : text
    }
}
