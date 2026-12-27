// The live window in miniature. Its tokens already include the user's accents and contrast adjustments.
// The backdrop belongs to the real window. Only the card can draw glass in this preview.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct WindowScene: View {
    let model: SettingsModel
    @Environment(\.tokens) private var t
    @Environment(\.increaseContrast) private var contrast
    @Environment(\.reduceTransparency) private var opaque

    var body: some View {
        let one = model.value("one_background").bool ?? true
        let glass = model.value("liquid_glass").bool == true && !opaque && !contrast
        let divider = !glass && (one ? contrast : model.value("column_dividers").bool ?? true)
        let shape = RoundedRectangle(cornerRadius: t.metrics.radiusLg)
        HStack(spacing: 0) {
            sidebar(glass: glass)
                .frame(width: 160)
                .background(t.sidebarBackground)
            if divider { t.divider.frame(width: t.metrics.dividerWidth) }
            VStack(spacing: Space._2) {
                HStack(spacing: Space._2) {
                    Image(systemName: ThemeStore.shared.appearance == .dark ? "moon.fill" : "sun.max.fill")
                        .foregroundStyle(t.primary)
                    Text(ThemeStore.shared.theme.name).font(.system(size: 12, weight: .semibold)).lineLimit(1)
                    Spacer(minLength: 0)
                    Label("main", systemImage: "arrow.triangle.branch")
                        .font(.system(size: 11, weight: .medium)).foregroundStyle(t.gitBranch)
                        .padding(.horizontal, Space._2).padding(.vertical, 2)
                        .background(t.gitBranchBackground, in: Capsule())
                }
                .padding(.horizontal, Space._1)
                terminal
                if model.value("status_bar").bool == true {
                    HStack {
                        Text("~/Projects/wormhole")
                        Spacer()
                        Text(Words.text("window-status-working", ["count": .whole(1)], fallback: "1 working"))
                    }
                    .font(.system(size: 10)).foregroundStyle(t.textMuted).padding(.horizontal, Space._1)
                }
            }
            .padding(Space._2)
            .background(one ? t.sidebarBackground : t.surfaceWindow)
        }
        .foregroundStyle(t.textPrimary)
        .frame(height: 124)
        .clipShape(shape)
        .overlay(shape.strokeBorder(t.border, lineWidth: t.metrics.borderWidth))
        .contrastOutline(shape, \.cardEdge)
    }

    private func sidebar(glass: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.row)
        return VStack(alignment: .leading, spacing: Space._2) {
            HStack(spacing: Space._1) {
                ForEach(0..<3, id: \.self) { _ in Circle().fill(t.textFaint).frame(width: 8, height: 8) }
                Spacer()
                Image(systemName: "plus").font(.system(size: 10))
            }
            .frame(height: 17).padding(.horizontal, Space._1)
            HStack(spacing: Space._2) {
                AgentTile(tokens: t, size: Metric.tile - 8)
                VStack(alignment: .leading, spacing: 1) {
                    Text("wormhole").font(.system(size: 12, weight: .semibold)).foregroundStyle(t.sidebarRowSelectedText) // text: sample terminal
                    Text(Words.text("settings-menu-bar-preview-working", fallback: "Working")).font(.system(size: 10)).foregroundStyle(t.sidebarRowSelectedMuted)
                }
            }
            .padding(Space._2).frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if glass { shape.fill(.clear).glassEffect(.regular, in: shape) }
                shape.fill(t.sidebarRowSelected)
            }
            Label("zsh", systemImage: "terminal").font(.system(size: 11)).foregroundStyle(t.textMuted) // text: sample terminal
                .padding(.horizontal, Space._2)
            Spacer(minLength: 0)
        }
        .padding(Space._2)
    }

    private var terminal: some View {
        let palette = t.terminal
        let family = model.value("font_family").string ?? "Menlo" // text: a font's name
        let alpha = opaque || contrast ? 1 : ThemeStore.shared.settings.look.opacity
        return VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 0) {
                Text("❯ ").foregroundStyle(palette.ansi[2].color)
                Text("swift ").foregroundStyle(palette.ansi[4].color) // text: sample terminal output
                Text("build").foregroundStyle(palette.foreground.color) // text: sample terminal output
            }
            HStack(spacing: 0) {
                Text("[3/3] ").foregroundStyle(palette.ansi[6].color)
                Text("Linking Wormhole").foregroundStyle(palette.foreground.color) // text: sample terminal output
            }
            HStack(spacing: 0) {
                Text("❯ ").foregroundStyle(palette.ansi[2].color)
                Rectangle().fill(palette.cursor.color).frame(width: 7, height: 13)
            }
        }
        .font(PreviewFont.mono(family, size: 12)).lineLimit(1)
        .padding(.horizontal, Space._3)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(palette.background.color.opacity(alpha), in: RoundedRectangle(cornerRadius: Radius.row))
    }
}
