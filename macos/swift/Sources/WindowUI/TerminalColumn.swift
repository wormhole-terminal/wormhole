// The terminal's column: its colour from the title row down, the title row across the top and the terminal area
// as a rounded surface below it, inset 8 pt from the column's sides and bottom; the grid's text stands another 8 pt
// inside it (`MetalRenderer.padding`), one step from the card's edge. The inset also keeps a program that paints
// every cell clear of the window's own corners. The surface is clipped, never sized, while a column
// slides over it. An open diff or file of the right panel takes the title row and the surface in turn
// (`TerminalStage`, `TitleSlot`); the panes stay alive under it.

import DesignSystem
import PanelUI
import PanesModel
import PanesUI
import SidebarUI
import SwiftUI
import TerminalUI
import WorkspaceModel

struct TerminalColumn: View {
    let hub: WindowHub
    let pads: TitlePads
    @Environment(\.chrome) private var colours
    @Environment(WindowLook.self) private var look
    @Environment(WindowFocus.self) private var focus

    var body: some View {
        let cover = hub.panel.cover
        let column = look.columnSurface(colours.terminal, colours)
        VStack(spacing: 0) {
            PanesUI.TitleSlot {
                CentreTitle(hub: hub, selected: hub.state.selectedTerminal, title: hub.state.title)
            } coverTitle: {
                PanelCoverTitle.carries(cover) ? PanelCoverTitle(controller: hub.panel) : nil
            }
            // The strip wears the ring while the keys are on it (← → step between terminals).
            .overlay { Color.clear.padding(.vertical, Space._1).focusRing(focus.ring(.tabs), radius: colours.radius) }
            .padding(.leading, pads.leading)
            .padding(.trailing, pads.trailing)
            .frame(height: Chrome.titleHeight)
            // A group's colour (a named one or the person's own) tints the row: its soft parts step up to the text colour,
            // and under Increase Contrast a line says the colour.
            .environment(\.titleTinted, hub.state.selectedGroupHead.map { $0.color != nil || $0.customColor != nil } ?? false)
            .overlay { TitleTintLine(group: hub.state.selectedGroupHead) }
            .background(WindowDragArea())
            .background(column)

            TerminalStage {
                TerminalPanes(hub: hub)
            } cover: {
                cover == nil ? nil : PanelCoverView(controller: hub.panel).environment(\.fileIcons, PanelBody.icons)
            }
            // Metal paints the grid's background, including colours set by a terminal program. A second
            // translucent layer here would turn 50% opacity into 75%. Covers paint their own surface.
            .background { if cover == nil && !look.isTranslucent { colours.terminalSurface } }
            .environment(\.paneBacking, column)
            .overlay { NoticeChipHost(center: hub.notices) }
            .clipShape(RoundedRectangle(cornerRadius: Metric.cardRadius))
            // Named for inspect mode, so a measurement of the window has the card the title row and the columns stand around.
            .inspectSite("terminal.card")
            .padding([.horizontal, .bottom], Chrome.surfaceInset)
            .background {
                TerminalMargin().fill(column, style: FillStyle(eoFill: true))
            }
        }
    }
}

/// Only the margins and rounded corners around the grid take the column colour.
struct TerminalMargin: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = Chrome.surfaceInset
        let card = CGRect(x: rect.minX + inset, y: rect.minY, width: rect.width - 2 * inset, height: rect.height - inset)
        var path = Path(rect)
        if !card.isEmpty { path.addPath(RoundedRectangle(cornerRadius: Metric.cardRadius).path(in: card)) }
        return path
    }
}

/// The selected terminal's breadcrumb and the buttons at the row's other end.
private struct CentreTitle: View {
    let hub: WindowHub
    // Keep the expensive breadcrumb layout independent of other terminals changing their names.
    let selected: TerminalSummary?
    let title: TitleState?
    @Environment(WindowLook.self) private var look
    /// How long the terminal has been in its state, as the core says it; read again when the words would read differently.
    @State private var aged: (since: UInt64, waited: Waited)?

    var body: some View {
        if let terminal = selected {
            let first = terminal.since.flatMap { hub.store.waited(since: $0) }
            let waited = aged.flatMap { $0.since == terminal.since ? $0.waited : nil } ?? first
            let facts = TitleFactsMaker.facts(
                for: terminal, row: hub.titleRow, statusBarOn: look.statusBar, gauge: hub.gauges.gauge(for: terminal),
                extras: title, waited: waited)
            TitleRowView(
                facts: facts, arrangement: title.map { TitleArrangement($0, facts: facts) }, fitting: hub.rowFitting,
                actions: hub.titleActions(for: terminal, appearance: look.sidebar), backend: hub.openIn, icon: SystemOpenIn.icon)
                .modifier(TitleFileDrop { hub.terminals.existing(terminal.id)?.insertDropped($0) })
                .task(id: waited) {
                    guard !look.statusBar, let waited, let since = terminal.since else { return }
                    // one-shot: the moment the words ("working · 4m") next read differently, as the core says
                    try? await Task.sleep(for: waited.next)
                    if !Task.isCancelled, let fresh = hub.store.waited(since: since) { aged = (since, fresh) }
                }
        } else {
            Color.clear
        }
    }
}
