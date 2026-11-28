// One pane: its header and its terminal, the terminal dimmed (72 %) while another pane has the keyboard.
// With gaps each pane is its own rounded surface with an outline that says which has the keyboard: the focus
// colour on the focused pane, the hairline on the others, which are dimmed too. The GPUI app draws a grey there
// (`style::pane_outline`); in a light theme that grey read as near black, heavier than anything else in the window
// (the owner's pick, 2026-11-28).

import DesignSystem
import SwiftUI

struct PaneFrame<Header: View, Content: View>: View {
    let focused: Bool
    let gaps: Bool
    let lifted: Bool
    @ViewBuilder let header: () -> Header
    @ViewBuilder let content: () -> Content
    @Environment(\.tokens) private var tokens
    @Environment(\.paneBacking) private var backing

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: gaps ? tokens.metrics.radiusLg : 0, style: .continuous)
        VStack(spacing: 0) {
            header()
            // The grid's own padding is the pane's inset: its text stands under the header's tile.
            content()
                .opacity(focused ? 1 : PaneMetrics.dim)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background {
            if gaps {
                shape.fill(backing)
                shape.fill(tokens.surfaceWindow)
            }
        }
        .clipShape(shape)
        .overlay {
            if gaps {
                shape.strokeBorder(focused ? tokens.borderFocus : tokens.border, lineWidth: tokens.metrics.borderWidth)
                    .allowsHitTesting(false)
            }
        }
        .opacity(lifted ? PaneMetrics.dragLift : 1)
        .motion(Motion.selection, value: focused)
    }
}

extension EnvironmentValues {
    /// What a pane that is its own card paints under its fill: the terminal card's surface at the window's opacity. That
    /// card lay behind the whole split and showed in the gaps; now each pane carries its own piece of it, so a pane looks
    /// as it did and a gap shows the window's ground.
    @Entry public var paneBacking: Color = .clear
}
