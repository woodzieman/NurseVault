import SwiftUI

/// The watch's DSM-5-TR: the **full** bundled disorder texts, paged ~25 entries
/// at a time with a short preview per row. Selecting an entry reads just that
/// entry's text from the on-watch content blob (see `WatchReference`). All
/// list/search/diagnostics machinery lives in the shared `WatchReferenceScreen`.
struct WatchDsmReferenceView: View {
    var body: some View {
        WatchReferenceScreen(name: .dsm, placeholder: "Disorder, symptom, or ICD code")
    }
}