// A page's icon in the sidebar, as System Settings draws its own: a small rounded tile with a fine edge and the page's
// symbol on it, most in the accent colour, the pages about the app itself in a neutral one.

import DesignSystem
import SettingsModel
import SwiftUI

struct SectionTile: View {
    let section: String
    @Environment(\.tokens) private var tokens

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: tokens.metrics.radiusSm)
        // Fitted to one box: at one font size a wide symbol (Fonts, Menu bar) would run over the tile's edge.
        Image(Icon(section: section)).resizable().scaledToFit()
            .symbolVariant(.fill)
            .fontWeight(.medium)
            .foregroundStyle(tint)
            .frame(width: SettingsMetric.navSymbol, height: SettingsMetric.navSymbol)
            .frame(width: SettingsMetric.navTile, height: SettingsMetric.navTile)
            .background { shape.fill(tokens.tileBackground) }
            .overlay { shape.strokeBorder(tokens.tileEdge, lineWidth: tokens.metrics.borderWidth) }
            .accessibilityHidden(true)
    }

    private var tint: Color {
        switch section {
        // The tile is dark in a light theme too, so its neutral symbol is the tile's, not the window's text.
        case "appearance", "terminal", "fonts", "advanced", "menuBar", SettingsModel.startID, SettingsModel.changedID: tokens.tileMark
        case "updates": tokens.statusSuccess
        case "notifications": tokens.statusDanger
        default: tokens.primary
        }
    }
}
