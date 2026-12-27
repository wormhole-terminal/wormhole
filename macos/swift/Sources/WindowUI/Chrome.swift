// The window chrome's measurements, the GPUI app's own (`style/scale.rs`, `window/chrome.rs`) and named as they are
// there so the two can be compared line by line, but for the terminal's padding, which says where it departs. Not on
// the 4-pt grid on purpose.

import CoreGraphics
import WorkspaceModel

enum Chrome {
    /// The title rows across the top: the sidebar's, the terminal's breadcrumb, the panel's tabs.
    static let titleHeight: CGFloat = 38
    /// The optional status bar along the bottom.
    static let statusHeight: CGFloat = 28
    /// The least size of anything clickable.
    static let hit: CGFloat = 28
    /// A title row button's glyph (its 24 pt face is the shared `IconButton`'s `inTitleRow`).
    static let glyph: CGFloat = 16
    /// The GPUI app's one inset from a column's edge to its content: what the status bar and, without the one distance,
    /// the title rows' glyphs stand on. The terminal's text is `surfaceInset + terminalPad` in.
    static let edgeInset: CGFloat = 12
    /// The terminal's grid padding (`MetalRenderer.padding`): one step in from its card's edge, clear of the card's corner.
    /// The GPUI app keeps 4, which reads as a second line drawn beside the card's edge.
    static let terminalPad: CGFloat = 8
    /// The terminal card's inset from the window's edge, the sidebar, the panel and the status bar; with the one fill,
    /// every card's (`WindowLook.margins`).
    static let surfaceInset: CGFloat = 8
    /// The traffic lights start 12 in; three 12 pt ones 8 apart span 52 unless macOS draws them larger.
    static let lightsX: CGFloat = 12
    static let assumedLightsSpan: CGFloat = 52
    /// The collapse button starts here, 12 after the lights, and never follows the sidebar.
    static let collapseX: CGFloat = 76
    static let afterLights: CGFloat = collapseX - (lightsX + assumedLightsSpan)
    /// The sidebar row's own start: after the collapse button and a small gap.
    static let afterToggle: CGFloat = 6
    /// A title row's own content starts this far after the collapse button when the sidebar is hidden.
    static let afterCollapse: CGFloat = 8
    /// The panel toggle's distance from the window's right edge: its glyph ends on the 12 pt edge.
    static let panelToggleRight: CGFloat = edgeInset - (hit - glyph) / 2
    /// The terminal row's padding beside an open sidebar and an open panel, and at an edge with neither
    /// lights nor toggle. Beside the sidebar it is the grid's: the breadcrumb's own pad is as wide as the card's inset, so
    /// its first part stands over the terminal's first column.
    static let besideColumn: CGFloat = terminalPad
    static let besidePanel: CGFloat = panelToggleRight
    static let titleRowPad: CGFloat = panelToggleRight
    /// A resize handle straddles its hairline this wide.
    static let resizeHandle: CGFloat = 8
    /// The right panel's tab: a square as tall as a form control.
    static let iconTab: CGFloat = 28
    static let tabGap: CGFloat = 4
    /// Room between breadcrumb parts, and a branch chip's height.
    static let crumbGap: CGFloat = 8
    static let chipHeight: CGFloat = 20
    /// A status bar item: 22 tall with 4 round its text, and the hairline between groups.
    static let statusItem: CGFloat = 22
    static let itemPad: CGFloat = 4
    static let statusSeparator: CGFloat = 12
    /// The terminal's status tile in the title row.
    static let titleTile: CGFloat = 18
    /// The attention button's tile in the status bar.
    static let statusTile: CGFloat = 16
}

extension WorkspaceState {
    /// The head of the selected terminal's group, listed or folded away: its colour (a named one, or the person's own)
    /// is the title row's.
    var selectedGroupHead: GroupHead? {
        sections.first { $0.rows.contains { $0.id == selected } || $0.tiles.contains { $0.id == selected } }?.head
    }

    /// The row's own summary (it has the git counts) when it is listed, else the all-terminals one of a folded group.
    /// The row has no `since` (when it got into its state): that comes from the all-terminals one.
    public var selectedTerminal: TerminalSummary? {
        guard let selected else { return nil }
        guard var row = listedTerminal(selected) else { return all.first { $0.id == selected } }
        row.since = row.since ?? all.first { $0.id == selected }?.since
        return row
    }

    /// The folder the panel reads for the selected terminal: the all-terminals summary carries the full path (`readPath`).
    public var selectedPath: String? { (all.first { $0.id == selected } ?? selectedTerminal)?.readPath }
}
