// One pane: its header and its terminal, the terminal dimmed (72 %) while another pane has the keyboard.
// With gaps each pane is its own rounded surface with an outline that says which has the keyboard: a quiet
// grey on the focused pane, a step up from the hairline on the others, since they are dimmed too and a
// coloured ring shouted (`style::pane_outline`).

import DesignSystem
import SwiftUI

struct PaneFrame<Header: View, Content: View>: View {
    let focused: Bool
    let gaps: Bool
    let lifted: Bool
    @ViewBuilder let header: () -> Header
    @ViewBuilder let content: () -> Content
    @Environment(\.tokens) private var tokens

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: gaps ? tokens.metrics.radiusLg : 0, style: .continuous)
        VStack(spacing: 0) {
            header()
            // The grid's own padding is the pane's inset: its text stands under the header's tile.
            content()
                .opacity(focused ? 1 : PaneMetrics.dim)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background { if gaps { shape.fill(tokens.surfaceWindow) } }
        .clipShape(shape)
        .overlay {
            if gaps {
                shape.strokeBorder(focused ? tokens.textFaint : tokens.border, lineWidth: tokens.metrics.borderWidth)
                    .allowsHitTesting(false)
            }
        }
        .opacity(lifted ? PaneMetrics.dragLift : 1)
        .motion(Motion.selection, value: focused)
    }
}
