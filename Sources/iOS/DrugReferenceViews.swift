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

    var body: some View {
        NavigationStack(path: $path) {
            List {
                ForEach(visibleHits) { hit in
                    NavigationLink(value: hit.entry) {
                        DrugRow(entry: hit.entry, snippet: hit.snippet)
                    }
                }
                if isScanning {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Searching content…")
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
            }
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

    var body: some View {
        ScrollView {
            if didLoad {
                if let parsed {
                    VStack(alignment: .leading, spacing: 20) {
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

                        // Detailed Sections
                        if !parsed.sections.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                ForEach(parsed.sections) { section in
                                    DisclosureGroup(section.title) {
                                        Text(section.content)
                                            .textSelection(.enabled)
                                            .frame(maxWidth: .infinity, alignment: .leading)
                                            .padding(.vertical, 4)
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        } else if parsed.summary.isEmpty {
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
                await IntentDonations.donateDrug(
                    folderName: entryToLoad.folderName,
                    drugName: entryToLoad.drugName
                )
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
