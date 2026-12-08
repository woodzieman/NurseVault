import SwiftUI

/// The watch's Merck Manual: the **full** bundled articles, paged ~25 topics
/// at a time with a short preview per row. Selecting a topic reads just that
/// topic's text from the on-watch content blob (see `WatchReference`). All
/// list/search/diagnostics machinery lives in the shared `WatchReferenceScreen`.
struct WatchMerckReferenceView: View {
    var body: some View {
        WatchReferenceScreen(name: .merck, placeholder: "Topic, specialty, or condition")
    }
}