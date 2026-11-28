// The terminal's title row's padding at its two ends, ported from `window/chrome.rs`. Beside an open column
// the breadcrumb starts a small gap from its hairline; at the window's edge it makes room for the lights and
// the collapse button, or the panel toggle. While a column slides the row's content stays clear of the button
// floating at that side until the column's edge reaches it, then rides the edge, and each end meets the
// padding beside the column when it lands, so nothing jumps.

//
// Where the window's cards keep one distance (`ColumnMargins.edge`, the one fill), a title row's last button ends on the
// edge of the card under it: the terminal's on its card's, the panel toggle on the panel card's. A face that ends two
// points past its card, or a tab that starts six inside it, reads as a line drawn twice. Without the one distance the rows
// keep the GPUI app's pads, as the columns keep its margins.

import CoreGraphics
import DesignSystem

extension ColumnMargins {
    /// The panel toggle's distance from the window's right edge: the panel card's, or the GPUI app's (its glyph on the 12 pt edge).
    var panelToggleRight: CGFloat { value(own: Chrome.panelToggleRight) }
    /// What the toggle takes from the row it floats over.
    var panelToggleSlot: CGFloat { panelToggleRight + Chrome.hit }
    /// The terminal row's padding beside an open panel: the terminal card's inset there, or the GPUI app's.
    var besidePanel: CGFloat { value(own: Chrome.besidePanel) }
}

struct TitlePads: Equatable {
    var leading: CGFloat
    var trailing: CGFloat

    /// With both columns out of the layout, or in it.
    static func at(rest facts: WindowFacts, sidebarInFlow: Bool, panelInFlow: Bool, margins: ColumnMargins = .own) -> TitlePads {
        TitlePads(
            leading: sidebarInFlow ? Chrome.besideColumn : facts.collapseSlot,
            trailing: panelInFlow ? margins.besidePanel : margins.panelToggleSlot)
    }

    /// `edge`'s column is `offset` points in, from the pads at rest with that column out of the layout.
    func sliding(_ edge: PaneLayout.Edge, offset: CGFloat, margins: ColumnMargins = .own) -> TitlePads {
        switch edge {
        case .sidebar:
            TitlePads(leading: max(leading - offset, Chrome.besideColumn), trailing: trailing + offset)
        case .panel:
            TitlePads(leading: leading, trailing: max(trailing, offset + margins.besidePanel))
        }
    }
}
