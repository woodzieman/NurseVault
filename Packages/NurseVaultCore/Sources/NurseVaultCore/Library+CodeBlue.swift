import Foundation
import CoreData

extension Library {

    // MARK: - Code Blue content

    /// The built-in vault section that hosts the resuscitation content.
    private static let codeBlueSectionName = "Code Blue"
    private static let codeBlueSectionIcon = "cross.vial"

    /// Ensures the built-in Code Blue content — the adult, pediatric, and
    /// neonatal resuscitation algorithms plus the drug dosing used during those
    /// algorithms — is present in the vault.
    ///
    /// Fresh installs create the empty "Code Blue" default section and seed the
    /// built-in documents through `ensureDefaultSections`. Installs that already
    /// have a vault get the built-in documents added to their existing Code Blue
    /// section when missing, so new material ships without a vault reset.
    public func ensureCodeBlueContent() {
        guard isStoreLoaded else { return }
        guard let section = codeBlueSection() else { return }
        // Dedupe against the store itself, not the in-memory `docs` array:
        // reload() snapshots come from a throwaway background context, so
        // `docs(in:)` identity checks (`===`) can miss existing docs and
        // re-seed every algorithm on every launch (observed: +14 copies
        // per launch). Fetching from `context` (the viewContext addNote
        // writes through) sees exactly what will be written.
        let existingTitles = Self.existingCodeBlueTitles(context: context)
        for algorithm in Self.missingAlgorithms(
            existingTitles: existingTitles,
            algorithms: CodeBlueContent.allAlgorithms) {
            _ = addNote(title: algorithm.title, body: algorithm.documentBody, to: section)
        }
    }

    /// Titles of Code Blue documents already in the store (any folder,
    /// any duplicate copies) — the dedupe source for seeding.
    static func existingCodeBlueTitles(context: NSManagedObjectContext) -> Set<String> {
        let request = NSFetchRequest<VaultDoc>(entityName: "Doc")
        request.predicate = NSPredicate(
            format: "section.name == %@", codeBlueSectionName)
        request.propertiesToFetch = ["title"]
        guard let rows = try? context.fetch(request) else { return [] }
        return Set(rows.compactMap { $0.title }.filter { !$0.isEmpty })
    }

    /// Algorithms not yet present by title, in catalog order. Pure (and
    /// nonisolated, despite `Library` being main-actor) so the dedupe
    /// rule is unit-testable without a store.
    nonisolated static func missingAlgorithms(
        existingTitles: Set<String>,
        algorithms: [CodeBlueAlgorithm]
    ) -> [CodeBlueAlgorithm] {
        algorithms.filter { !existingTitles.contains($0.title) }
    }

    /// Finds the built-in Code Blue section, preferring `context` (the
    /// viewContext `addNote` writes through): the in-memory `sections`
    /// array comes from reload()'s throwaway background context, and
    /// handing a foreign-context section to `addNote` is exactly the
    /// mismatch that made seeding unreliable.
    private func codeBlueSection() -> VaultSection? {
        let request = NSFetchRequest<VaultSection>(entityName: "Section")
        request.predicate = NSPredicate(format: "name == %@", Self.codeBlueSectionName)
        if let fetched = try? context.fetch(request).first { return fetched }
        return sections.first(where: { $0.name == Self.codeBlueSectionName })
    }
}
