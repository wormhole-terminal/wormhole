// The one fill (`one_background`): what each column paints, and when the status bar keeps its line. The columns are drawn side by
// side (`WindowBody.panes` clips the terminal to the room the open columns leave, also while one slides), so a surface of the
// same colour never lies over another and no band shows darker where two would add up. The fill is chosen in one place,
// `ChromeColours.oneFill`.

import DesignSystem
import SwiftUI

extension WindowLook {
    /// What a column paints behind itself at the window's opacity: its own colour from the theme, or the one fill's.
    /// ThemeStore already applied opacity to all three column tokens.
    func columnSurface(_ own: Color, _ colours: ChromeColours) -> Color { oneBackground ? colours.oneFill : own }

    /// How far the cards stand from the window's edges and from each other: with the one fill, one distance for every column and
    /// the tab strip (`Chrome.surfaceInset`, which is also the terminal card's own); off, each column keeps its own.
    var margins: ColumnMargins { oneBackground ? ColumnMargins(edge: Chrome.surfaceInset) : .own }

    /// Whether the line along the top of the status bar is drawn: always with the one fill off; with it on only under Increase
    /// Contrast, where the tint that told the bar apart is not enough. Liquid Glass has no lines.
    var drawsStatusRule: Bool {
        if glassOn { return false }
        return !oneBackground || themes.increaseContrast
    }
}
