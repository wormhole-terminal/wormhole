// One theme in miniature: a narrow sidebar band, a prompt in the theme's ANSI colours on its terminal
// background, and a band with its name. The current pick has the live primary ring and a check. The keyboard's
// place is the shared ring (`focus_outline`), not the system's; VoiceOver hears the shelf's radio group (`ThemeCards`).

import DesignSystem
import SwiftUI
import WordsModel

struct ThemeCard: View {
    let theme: Theme
    /// What the band says: the theme's name, or its family's where the shelf holds one version of it.
    var label: String?
    let isSelected: Bool
    /// A theme file made with a newer Wormhole: how many values this version skipped; the band wears a warning mark.
    var newer: Int?
    /// The keyboard is on this card (the shelf's focus).
    var focused = false
    let action: () -> Void
    @Environment(\.tokens) private var tokens
    @State private var hovering = false

    private static let sceneHeight: CGFloat = 64
    private static let ring: CGFloat = 2

    var body: some View {
        let own = theme.tokens()
        let shape = RoundedRectangle(cornerRadius: tokens.metrics.radiusLg)
        Button(action: action) {
            VStack(spacing: 0) {
                thumbnail(own)
                    .frame(height: Self.sceneHeight)
                    .overlay(alignment: .topTrailing) {
                        if isSelected {
                            Image(Icon.check).font(.system(size: 11, weight: .bold)).foregroundStyle(tokens.textOnPrimary)
                                .frame(width: 19, height: 19).background(tokens.primary, in: Circle()).padding(Space._2)
                        }
                    }
                HStack {
                    Text(label ?? theme.name).textRole(.label, weight: .medium).lineLimit(1)
                        .minimumScaleFactor(0.85).foregroundStyle(own.textPrimary)
                    Spacer(minLength: 0)
                    if let newer {
                        let said = Words.text("settings-appearance-theme-newer", ["count": .whole(newer)], fallback: "Made with a newer Wormhole: \(newer) value\(newer == 1 ? " was" : "s were") skipped")
                        Image(Icon.warning).font(.system(size: Metric.glyph)).foregroundStyle(tokens.statusWarning).help(said).accessibilityLabel(said)
                    }
                }
                .padding(.horizontal, Space._2 + 2).frame(height: Metric.control).background(own.surfacePanel)
            }
            .clipShape(shape)
            .overlay(shape.strokeBorder(isSelected ? tokens.primary : (hovering ? tokens.borderStrong : tokens.cardEdge), lineWidth: isSelected || hovering ? Self.ring : tokens.metrics.borderWidth))
            // Increase Contrast: every card has its edge, the chosen one's is the ring above (`choice_card`).
            .contrastOutline(shape, isSelected ? \.primary : \.cardEdge)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .focusEffectDisabled()
        .keyboardFocusRing(focused, radius: tokens.metrics.radiusLg)
        .onHover { hovering = $0 }
        .motion(Motion.press, value: hovering)
        .help(theme.name)
        .accessibilityLabel(label ?? theme.name)
    }

    /// A single drawing per card, including the selected sidebar row and the cursor.
    private func thumbnail(_ own: ThemeTokens) -> some View {
        Canvas { context, size in
            let side = (size.width * 0.26).rounded()
            let left = side + Space._2
            let width = max(0, size.width - left - Space._2)
            let ansi = own.terminal.ansi
            func bar(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: Color) {
                let rect = CGRect(x: x, y: y, width: w, height: h)
                context.fill(Path(roundedRect: rect, cornerRadius: min(h / 2, 3)), with: .color(color))
            }
            context.fill(Path(CGRect(x: 0, y: 0, width: side, height: size.height)), with: .color(own.sidebarBackground))
            for i in 0..<3 { bar(6 + CGFloat(i) * 6, 9, 4, 4, own.textFaint) }
            bar(4, 20, side - 8, 11, own.sidebarRowSelected)
            bar(7, 24, side - 15, 3, own.sidebarRowSelectedText)
            bar(7, 37, side - 18, 3, own.textMuted)
            bar(7, 47, side - 21, 3, own.textMuted)
            bar(left, 12, 5, 4, ansi[2].color)
            bar(left + 9, 12, width * 0.32, 4, ansi[4].color)
            bar(left, 23, width * 0.19, 3, ansi[5].color)
            bar(left + width * 0.24, 23, width * 0.36, 3, own.terminal.foreground.color)
            bar(left, 32, width * 0.34, 3, ansi[6].color)
            bar(left + width * 0.39, 32, width * 0.32, 3, ansi[3].color)
            bar(left, 41, width * 0.48, 3, own.terminal.foreground.color)
            bar(left, 51, 5, 4, ansi[2].color)
            bar(left + 9, 49, 4, 8, own.terminal.cursor.color)
        }
        .background(own.terminal.background.color)
    }
}
