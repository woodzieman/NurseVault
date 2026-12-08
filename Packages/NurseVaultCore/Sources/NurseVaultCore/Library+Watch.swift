import Foundation
import CoreData
#if os(watchOS)
import WidgetKit
#endif

extension Library {

    // MARK: - Watch-friendly computed properties

    /// Sections available on the watch: Core Data if populated, otherwise from summary.
    public var watchSections: [WatchSection] {
        if !sections.isEmpty {
            // Core Data has data (running on iPhone/Mac) — wrap it.
            return sections.map { WatchSection(id: $0.objectID.uriRepresentation().absoluteString, name: $0.name, icon: $0.icon) }
        }
        // Core Data is empty (watchOS) — use summary.
        guard let summary = watchSummary else { return [] }
        return summary.sections.map { WatchSection(
            id: $0.name ?? "",
            name: $0.name,
            icon: $0.icon
        )}
    }

    private func watchDoc(from doc: VaultDoc) -> WatchDoc {
        WatchDoc(
            id: doc.objectID.uriRepresentation().absoluteString,
            title: doc.title,
            fileName: doc.fileName,
            mimeType: doc.mimeType,
            noteText: doc.extractedText ?? doc.noteText,
            addedDateISO: doc.addedDate.map { iso8601Formatter.string(from: $0) },
            sectionName: doc.section?.name,
            sectionIcon: doc.section?.icon
        )
    }

    /// Documents available on the watch: Core Data if populated, otherwise from summary.
    public var watchDocs: [WatchDoc] {
        if !docs.isEmpty {
            return docs.map(watchDoc(from:))
        }
        guard let summary = watchSummary else { return [] }
        return summary.documents.enumerated().map { idx, doc in
            WatchDoc(
                // Prefer the persisted objectID URI: titles are not unique, and
                // duplicate ForEach identities break rows/navigation on the watch
                // (audit §5.6). The composed fallback covers summaries written by
                // older builds that predate `persistentURI`.
                id: doc.persistentURI ?? "\(doc.title ?? "")|\(doc.fileName ?? "")|\(doc.addedDateISO ?? "")|\(idx)",
                title: doc.title,
                fileName: doc.fileName,
                mimeType: doc.mimeType,
                noteText: doc.noteText,
                addedDateISO: doc.addedDateISO,
                sectionName: doc.sectionName,
                sectionIcon: doc.sectionIcon
            )
        }
    }

    /// Filtered documents matching the search text, from either source.
    public func watchDocs(matching query: String) -> [WatchDoc] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        return watchDocs.filter { doc in
            (doc.title ?? "").localizedCaseInsensitiveContains(trimmed) ||
            (doc.fileName ?? "").localizedCaseInsensitiveContains(trimmed) ||
            (doc.noteText ?? "").localizedCaseInsensitiveContains(trimmed)
        }
    }

    /// Documents in a specific watch section.
    public func watchDocs(in watchSection: WatchSection) -> [WatchDoc] {
        guard !sections.isEmpty else {
            return watchDocs.filter { $0.sectionName == watchSection.name }
        }
        let target = sections.first { $0.name == watchSection.name }
        guard let section = target else { return [] }
        return docs(in: section).map(watchDoc(from:))
    }

    // MARK: - Watch summary

    /// Refreshes the small summary the watch widget reads for its complication,
    /// plus the detailed watch summary with section/document metadata.
    func writeSummary() {
        VaultSummary.write(
            .init(
                sectionCount: sections.count,
                documentCount: docs.count,
                updatedAt: Date()
            )
        )
        writeWatchSummaryInternal()
        #if os(watchOS)
        // The watch app is the only process on the watch, so it can ask
        // WidgetKit to re-run the widget's timeline right away instead of
        // letting the complication wait for its 30-minute refresh.
        // watchOS's WidgetCenter has no no-argument `reloadTimelines()`,
        // so the kind is passed explicitly (single source of truth in
        // `VaultWidget.complicationKind`). Other platforms have no Nurse
        // Vault widget, so this is a no-op there.
        WidgetCenter.shared.reloadTimelines(ofKind: VaultWidget.complicationKind)
        #endif
    }

    /// Writes the watch summary immediately, even outside the normal save/reload
    /// cycle. Used by the main app on launch to ensure the watch has data right away.
    public func writeWatchSummaryForced() {
        guard isStoreLoaded else { return }
        writeWatchSummaryInternal()
    }

    private func writeWatchSummaryInternal() {
        // Only include sections that are set to sync to watch.
        let syncedSections = sections.filter { $0.syncToWatch }
        let sectionEntries = syncedSections.map { WatchVaultSummary.SectionEntry(
            name: $0.name,
            icon: $0.icon
        )}
        // Only include docs from synced sections.
        let syncedSectionIDs = Set(syncedSections.map { $0.objectID })
        let docEntries = docs.filter { doc in
            guard let section = doc.section else { return false }
            return syncedSectionIDs.contains(section.objectID)
        }.map { doc -> WatchVaultSummary.DocEntry in
            WatchVaultSummary.DocEntry(
                title: doc.title,
                fileName: doc.fileName,
                mimeType: doc.mimeType,
                noteText: doc.noteText,
                addedDateISO: doc.addedDate.map { iso8601Formatter.string(from: $0) },
                sectionName: doc.section?.name,
                sectionIcon: doc.section?.icon,
                persistentURI: doc.objectID.uriRepresentation().absoluteString
            )
        }
        WatchVaultSummary.write(
            .init(
                sections: sectionEntries,
                documents: docEntries,
                updatedAt: Date()
            )
        )
    }
}
