import SwiftUI
import NurseVaultCore

enum SearchResult: Identifiable {
    var id: String {
        switch self {
        case .drug(let entry): return "drug-\(entry.id)"
        case .topic(let topic): return "topic-\(topic.id)"
        case .dsmTopic(let entry): return "dsm-\(entry.id)"
        case .book(let entry): return "book-\(entry.id)"
        case .document(let doc): return "doc-\(doc.objectID.uriRepresentation().absoluteString)"
        }
    }

    case drug(DrugEntry)
    case topic(MerckTopicEntry)
    case dsmTopic(DsmTopicEntry)
    /// A bundled PDF reference book (title-level hit; the book opens at its
    /// first page — in-book page jumps live in the reader's finder).
    case book(PdfBookEntry)
    case document(VaultDoc)
}
