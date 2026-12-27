// The footer along a palette's bottom (`style::palette_footer`): the keys that work on what is selected, and a
// count or a hint at the right, in muted caption text, a hairline over it.

import DesignSystem
import PaletteModel
import SwiftUI
import WordsModel

struct PaletteFooterView: View {
    let hints: [KeyHint]
    let trailing: PaletteFooter.Trailing

    var body: some View {
        HStack(spacing: Space._4) {
            ForEach(hints, id: \.keys) { hint in
                HStack(spacing: Space._1) {
                    Text(hint.keys == "tab" ? "⇥" : hint.keys)
                    Text(hint.label)
                }
            }
            Spacer(minLength: 0)
            trailingText
        }
        .font(.system(size: 12))
        .foregroundStyle(.secondary)
        .padding(.horizontal, Space._4)
        .frame(height: 40)
        .lineLimit(1)
    }

    @ViewBuilder private var trailingText: some View {
        switch trailing {
        case .count(let n):
            Text(Words.text("palette-results", ["count": .whole(n)], fallback: n == 1 ? "1 result" : "\(n) results"))
        case .actionsHint:
            HStack(spacing: Space._1) {
                Text(Words.text("palette-actions-hint-type", fallback: "Type"))
                Text(">").font(.system(size: 12, design: .monospaced)).foregroundStyle(.primary)
                Text(Words.text("palette-actions-hint-for-actions", fallback: "for actions"))
            }
        case .none: EmptyView()
        }
    }
}
