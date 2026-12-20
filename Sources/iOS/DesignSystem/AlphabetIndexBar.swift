import SwiftUI

/// A Contacts-style alphabetical index bar for quick scroll-to-letter
/// navigation. Tap or drag along the bar to select a letter; the host view
/// scrolls to the matching section. Only the letters present in `letters`
/// are tappable — absent letters render dimmed and ignore touches, so the
/// bar always reflects the current result set (e.g. a filtered search).
struct AlphabetIndexBar: View {
    /// Every letter the bar renders, in display order (typically A…Z plus "#").
    let letters: [String]
    /// The subset the user can actually jump to (letters present in the data).
    let available: Set<String>
    /// Called when the selection changes (tap or drag), with the chosen letter.
    let onSelect: (String) -> Void

    private let letterFont = Font.system(.caption2, weight: .semibold)

    var body: some View {
        GeometryReader { proxy in
            let rowHeight = proxy.size.height / CGFloat(max(letters.count, 1))
            VStack(spacing: 0) {
                ForEach(letters, id: \.self) { letter in
                    let isAvailable = available.contains(letter)
                    Text(letter)
                        .font(letterFont)
                        .foregroundStyle(isAvailable ? Color.accentColor : Color.secondary.opacity(0.35))
                        .frame(maxWidth: .infinity)
                        .frame(height: rowHeight)
                        .contentShape(Rectangle())
                        // Tap on an available letter jumps to it.
                        .onTapGesture {
                            guard isAvailable else { return }
                            onSelect(letter)
                        }
                }
            }
            // Drag anywhere along the bar selects the letter under the finger.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let index = min(
                            max(Int(value.location.y / rowHeight), 0),
                            letters.count - 1
                        )
                        let letter = letters[index]
                        guard available.contains(letter) else { return }
                        onSelect(letter)
                    }
            )
        }
        .frame(width: 22)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Alphabetical index")
    }
}

#Preview {
    AlphabetIndexBar(
        letters: {
            var letters: [String] = []
            for ch in "ABCDEFGHIJKLMNOPQRSTUVWXYZ" { letters.append(String(ch)) }
            letters.append("#")
            return letters
        }(),
        available: Set(["A", "B", "C", "D", "E"]),
        onSelect: { _ in }
    )
    .padding()
}
