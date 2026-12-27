// A theme as a small picture: its sidebar, its background and four of its colours, over its name.

import DesignSystem
import SwiftUI

struct ThemeCard: View {
    let name: String
    let theme: Theme
    let picked: Bool

    var body: some View {
        let tokens = theme.tokens(), t = tokens.terminal
        VStack(spacing: 5) {
            HStack(spacing: 0) {
                tokens.color(named: "sidebar.background").frame(width: 24)
                t.background.color.overlay {
                    HStack(spacing: 4) {
                        ForEach(Array([tokens.color(named: "primary"), t.ansi[2].color, t.ansi[3].color, t.ansi[1].color].enumerated()), id: \.offset) { Circle().fill($1).frame(width: 8, height: 8) }
                    }
                }
            }
            .frame(height: 48)
            .clipShape(.rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(picked ? AnyShapeStyle(.tint) : AnyShapeStyle(.separator), lineWidth: picked ? 2 : 1) }
            Text(name).font(.caption).lineLimit(1)
        }
        .contentShape(.rect)
        .accessibilityAddTraits(picked ? .isSelected : [])
    }
}
