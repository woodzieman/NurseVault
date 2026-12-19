import SwiftUI

// MARK: - Typography

/// The app's semantic font scale. Naming styles by role (rather than picking
/// `.caption2` vs `.callout` ad hoc per screen) keeps the visual hierarchy
/// consistent across every surface — sidebar, reference views, chat, and the
/// source viewer all draw from the same scale.
enum VaultTypography {
    /// Largest text: screen-level titles.
    static let title = Font.title3
    /// Section and message headers.
    static let headline = Font.headline
    /// Primary reading text (monographs, answers).
    static let body = Font.callout
    /// Secondary text: metadata, badges, captions.
    static let caption = Font.caption
    /// Tertiary text: dense metadata, markers, footnotes.
    static let caption2 = Font.caption2
    /// Fixed-width digits for stats and tables (tok/s, token counts, ranges).
    static let monospaced = Font.system(.caption, design: .monospaced)
}

// MARK: - Semantic colors

/// Semantic color tokens. Each token carries a *meaning* (match strength,
/// alert level, message role) rather than a raw hue, so the palette stays
/// consistent as the UI grows.
///
/// Colorblind rule: a tint is never the only signal. Every token is always
/// paired with a distinct icon and a text label (see `VaultBadge`), so
/// status stays legible in grayscale and for colorblind users.
enum VaultSemanticColor {
    // Grounding confidence tiers (C-9)
    /// The reference text directly covers the question (title-dominant match).
    static let strongMatch = Color.green
    /// A related section matched, but not the question's exact topic.
    static let relatedMatch = Color.blue
    /// Only a thin match cleared the relevance threshold.
    static let weakMatch = Color.orange
    /// Nothing matched: the answer came from general knowledge.
    static let ungrounded = Color.orange

    // Status
    /// Doses, rates, and lab values quoted from the reference.
    static let grounded = Color.green
    /// Warnings and failures that need attention.
    static let alert = Color.red
    /// Caution: partial or truncated content.
    static let caution = Color.orange

    // Message roles
    static let userMessage = Color.accentColor
    static let assistantMessage = Color.gray.opacity(0.12)
}

// MARK: - Collection-tube colors

/// The canonical collection-tube color coding (audit §5: Gold, Lavender,
/// Blue, Gray, Red, Green). One mapping, shared by every surface that shows
/// a tube swatch, so the palette can never drift between screens.
///
/// Colorblind rule: the swatch is always paired with the tube's name in
/// text (`LabsView` renders "Tube: Gold" beside it) — color is reinforcement,
/// never the only signal.
extension Color {
    /// The swatch color for a named collection tube, or nil when the name is
    /// unknown.
    static func tubeColor(for name: String) -> Color? {
        switch name.lowercased() {
        case "gold": return Color.orange
        case "green": return Color.green
        case "lavender": return Color.purple
        case "red": return Color.red
        case "blue": return Color.blue
        case "gray": return Color.gray
        default: return nil
        }
    }
}

// MARK: - Clipboard

/// Cross-platform copy helper. The app targets iOS and macOS from one
/// multiplatform source set, so the pasteboard API is chosen at compile time.
enum VaultClipboard {
    static func copy(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
    }
}

// MARK: - Badge

/// A compact status badge: icon + label + tint.
///
/// The icon and label carry the meaning; the tint is reinforcement. This is
/// the colorblind rule made structural — a badge is never color-alone.
struct VaultBadge: View {
    let icon: String
    let label: String
    let tint: Color
    var compact = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
            .accessibilityHidden(true)
            Text(label)
        }
        .font(compact ? VaultTypography.caption2 : VaultTypography.caption)
        .foregroundStyle(tint)
    }
}

// MARK: - Chip

/// A tappable rounded chip (follow-up suggestions, filters, actions).
///
/// Chips are the app's one-tap affordance: tapping sends the suggestion
/// immediately rather than placing it in the input for editing, because a
/// suggested question is a complete question.
struct VaultChip: View {
    let label: String
    let icon: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon {
                    Image(systemName: icon)
                    .accessibilityHidden(true)
                        .font(VaultTypography.caption2)
                }
                Text(label)
                    .font(VaultTypography.caption)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.12), in: Capsule())
            .foregroundStyle(Color.accentColor)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - Grounding confidence

/// How strongly the bundled references matched a question (audit C-9).
///
/// The tier is derived from the top retrieval score, so it is a property of
/// the answer, not a UI decoration: the same thresholds the ranker uses to
/// decide what ships decide what the badge says.
enum GroundingConfidence: Int, Comparable {
    /// The question's own words dominate the matched section title — the
    /// reference text directly covers what was asked.
    case strong
    /// A related section cleared the threshold, but the question's exact
    /// topic was not the title match.
    case related
    /// Only a thin match cleared the relevance threshold.
    case weak
    /// Nothing matched: the answer came from the model's general knowledge.
    case ungrounded

    static func < (lhs: GroundingConfidence, rhs: GroundingConfidence) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Derives the tier from the top excerpt's retrieval score. Thresholds
    /// are chosen against the ranker's score shape (2.5×title coverage +
    /// 1.0×body coverage + 1.0 phrase bonus + up to 1.5 name bonus):
    /// - ≥ 2.0: the question's words dominate the section title
    /// - ≥ 0.75: a solid multi-token match, but not title-dominant
    /// - ≥ 0.15 (minimumScore): thin but above the exclusion floor
    static func tier(topScore: Double, hasExcerpts: Bool) -> GroundingConfidence {
        guard hasExcerpts else { return .ungrounded }
        if topScore >= 2.0 { return .strong }
        if topScore >= 0.75 { return .related }
        return .weak
    }

    var icon: String {
        switch self {
        case .strong: "checkmark.seal"
        case .related: "link"
        case .weak: "questionmark.circle"
        case .ungrounded: "exclamationmark.bubble"
        }
    }

    var label: String {
        switch self {
        case .strong: "Strong match"
        case .related: "Related content"
        case .weak: "Weak match"
        case .ungrounded: "General knowledge"
        }
    }

    var tint: Color {
        switch self {
        case .strong: VaultSemanticColor.strongMatch
        case .related: VaultSemanticColor.relatedMatch
        case .weak: VaultSemanticColor.weakMatch
        case .ungrounded: VaultSemanticColor.ungrounded
        }
    }

    /// One-line explanation for the badge's accessibility label and help.
    var explanation: String {
        switch self {
        case .strong: "The bundled reference text directly covers this question."
        case .related: "The bundled reference covers related content."
        case .weak: "The bundled reference only thinly covers this question — verify against the full monograph."
        case .ungrounded: "The bundled references don't cover this — the answer came from general knowledge."
        }
    }
}