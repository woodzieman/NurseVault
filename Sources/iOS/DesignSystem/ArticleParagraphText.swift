import SwiftUI

/// One paragraph of a reference article (Merck Manual / DSM-5-TR), rendered
/// as a selectable text block.
///
/// Articles are split into paragraphs (see `ArticleParagraphs`) and laid out
/// in a lazy stack, so a 700 KB monograph never becomes one enormous `Text`:
/// each layout pass — and each `.textSelection` setup — stays bounded to a
/// small slice of the article, and only paragraphs near the viewport are
/// rendered at all.
struct ArticleParagraphText: View {
    let paragraph: String

    var body: some View {
        Text(paragraph)
            .font(.body)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .textSelection(.enabled)
    }
}
