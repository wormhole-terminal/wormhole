// A pane's header, which only shows once a tab is split: its status tile, what runs in it and where, then
// Zoom, the pane menu and Close. The focused pane's header wears the primary line (without gaps) and full
// text; the others are muted. A click gives the pane the keyboard; a right-click opens the pane menu; the
// whole header is what is dragged to rearrange (`style::pane_header`, `window/panes/render.rs`).

import DesignSystem
import PanesModel
import SidebarUI
import SwiftUI
import WorkspaceModel

struct PaneHeader<Menu: View>: View {
    let info: PaneInfo
    let focused: Bool
    let gaps: Bool
    let zoomed: Bool
    let dragged: DraggedTerminal
    let position: Int
    let of: Int
    let focus: () -> Void
    let zoom: () -> Void
    let close: () -> Void
    var tile: TerminalStatusTile?
    /// The keys the keymap has for Zoom and Close, said in their tooltips.
    var zoomKey: String?
    var closeKey: String?
    @ViewBuilder let menu: () -> Menu
    @Environment(\.tokens) private var tokens

    var body: some View {
        HStack(spacing: Space._2) {
            if let tile { tile } else { TerminalTile(activity: info.activity) }
            // The name keeps the room it needs and the folder, which tells less, gives way first, at its front.
            CutText(info.title).layoutPriority(1)
            CutText(info.folder ?? "", at: .start)
                .font(tokens.font(.caption).weight(.regular)).foregroundStyle(tokens.textFaint)
                .frame(maxWidth: .infinity, alignment: .leading)
            buttons
        }
        .font(tokens.font(.caption).weight(.medium))
        .foregroundStyle(focused ? tokens.textPrimary : tokens.textMuted)
        .padding(.leading, gaps ? PaneMetrics.inset : Space._3)
        // A pane that is its own card keeps its last button as far from its edge as its tile from the other: a face half a
        // step in reads as a second line beside the title row's buttons, which end on the card's edge.
        .padding(.trailing, gaps ? PaneMetrics.inset : Space._1)
        .frame(height: gaps ? PaneMetrics.gapHeader : PaneMetrics.rowHeader)
        .overlay(alignment: .bottom) { rules }
        .contentShape(Rectangle())
        .onTapGesture(perform: focus)
        .contextMenu(menuItems: menu)
        // Dragged by its header: to the sidebar the terminal leaves the split, onto another pane's edge it
        // moves there.
        .draggable(dragged) { DragChip(info: info) }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(PanesText.paneLabel(info.title, folder: info.folder, position: position, of: of, focused: focused))
    }

    /// From the right: Close never gives way, the menu next, Zoom first.
    private var buttons: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 0) { zoomButton; moreButton; closeButton }
            HStack(spacing: 0) { moreButton; closeButton }
            closeButton
        }
        .fixedSize()
    }

    private var zoomButton: some View {
        PaneButton(symbol: zoomed ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right",
                   label: zoomed ? PanesText.unzoom : PanesText.zoom, key: zoomKey, action: zoom)
    }

    /// The pane menu (`icon_button(...).in_row()` with a menu): the shared button's face and hover round the menu.
    private var moreButton: some View {
        IconMenuButton(symbol: "ellipsis", label: PanesText.paneMenu, items: menu).inRow()
    }

    private var closeButton: some View { PaneButton(symbol: "xmark", label: PanesText.closePane, key: closeKey, action: close) }

    /// Without gaps a hairline under every header and the primary line under the focused one; with gaps the
    /// pane's own outline says which has the keyboard (`PaneFrame`).
    @ViewBuilder private var rules: some View {
        if !gaps {
            ZStack(alignment: .bottom) {
                Rectangle().fill(tokens.border).frame(height: tokens.metrics.borderWidth)
                if focused { Rectangle().fill(tokens.primary).frame(height: PaneMetrics.focusLine) }
            }
        }
    }
}
