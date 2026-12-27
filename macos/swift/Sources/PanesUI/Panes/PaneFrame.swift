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

    /// Dimming fades the Metal background along with the text. Replace just the missing alpha
    /// so moving focus never changes how much of the desktop shows through a pane.
    private var dimBacking: Double {
        guard !focused else { return 0 }
        let alpha = tokens.rgba(named: "surface.window")?.alpha ?? 1
        let dimmed = alpha * PaneMetrics.dim
        return (alpha - dimmed) / (1 - dimmed)
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: gaps ? Metric.cardRadius : 0, style: .continuous)
        VStack(spacing: 0) {
            header().background(tokens.surfaceWindow)
            // The grid's own padding is the pane's inset: its text stands under the header's tile.
            content()
                .opacity(focused ? 1 : PaneMetrics.dim)
                .background(tokens.terminal.background.color.opacity(dimBacking))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
