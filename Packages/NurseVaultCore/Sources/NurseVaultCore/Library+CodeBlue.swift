import Foundation
import CoreData

extension Library {

    // MARK: - Code Blue content

    /// The built-in vault section that hosts the resuscitation content.
    private static let codeBlueSectionName = "Code Blue"
    private static let codeBlueSectionIcon = "cross.vial"

    /// Ensures the built-in Code Blue content — the ACLS and PALS resuscitation
    /// algorithms plus the drug dosing used during those algorithms — is present
    /// in the vault.
    ///
    /// Fresh installs create the empty "Code Blue" default section and seed the
    /// built-in documents through `ensureDefaultSections`. Installs that already
    /// have a vault get the built-in documents added to their existing Code Blue
    /// section when missing, so the new ACLS/PALS material ships without a vault
    /// reset.
    public func ensureCodeBlueContent() {
        guard isStoreLoaded else { return }
        guard let section = codeBlueSection() else { return }
        let existingTitles = Set(docs(in: section).map { $0.title ?? "" })
        for algorithm in [CodeBlueContent.adultACLS, CodeBlueContent.pediatricPALS] {
            if existingTitles.contains(algorithm.title) { continue }
            _ = addNote(title: algorithm.title, body: algorithm.documentBody, to: section)
        }
    }

    /// Finds the built-in Code Blue section.
    private func codeBlueSection() -> VaultSection? {
        if let existing = sections.first(where: { $0.name == Self.codeBlueSectionName }) {
            return existing
        }
        let request = NSFetchRequest<VaultSection>(entityName: "Section")
        request.predicate = NSPredicate(format: "name == %@", Self.codeBlueSectionName)
        return try? context.fetch(request).first
    }
}
