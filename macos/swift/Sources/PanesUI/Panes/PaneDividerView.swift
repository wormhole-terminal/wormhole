// The divider between two panes: a handle straddling their shared edge (it lies in the gap itself when the
// panes are their own surfaces) with the hairline along the edge, which takes `resize.handle.hover` under the
// pointer after a short rest and `resize.handle.active` while dragged, with a slim grabber pill along it. A
// row split's divider is vertical and drags sideways, a column split's horizontal. Double-click equalizes
// (`style::pane_divider`).

import DesignSystem
import PanesModel
import SwiftUI
import WorkspaceModel

enum DividerLook { case rest, hot, dragging }

/// The grabber of an edge that is dragged: a slim pill along it, `PaneMetrics.grabber` long and half a gap wide, so in a
/// gap it stands clear of the card on either side (the owner's pick, 2026-11-28: one that filled the gap touched both).
/// The split's dividers draw it, and the window's column handles where the columns' cards stand a gap apart, so every
/// such edge shows the same thing.
public struct DividerGrabber: View {
    let vertical: Bool
    let colour: Color

    /// A grabber of an edge that runs top to bottom (`vertical`) or across.
    public init(vertical: Bool, colour: Color) { (self.vertical, self.colour) = (vertical, colour) }

    public var body: some View {
        Capsule()
            .fill(colour)
            .frame(width: vertical ? PaneMetrics.grabberWidth : PaneMetrics.grabber, height: vertical ? PaneMetrics.grabber : PaneMetrics.grabberWidth)
    }
}

struct PaneDividerView: View {
    let axis: SplitAxis
    let gaps: Bool
    let look: DividerLook
    @Environment(\.tokens) private var tokens

    private var line: Color {
        switch look {
        case .rest: tokens.border
        case .hot: tokens.resizeHandleHover
        case .dragging: tokens.resizeHandleActive
        }
    }

    /// How thick the handle is across the edge: the gap itself, or the straddling handle.
    var thickness: CGFloat { gaps ? PaneMetrics.gap : PaneMetrics.handle }

    var body: some View {
        let vertical = axis == .row
        ZStack {
            // With gaps no hairline is drawn, only the grabber.
            Rectangle().fill(gaps ? .clear : line)
                .frame(width: vertical ? tokens.metrics.borderWidth : nil, height: vertical ? nil : tokens.metrics.borderWidth)
            if look != .rest { DividerGrabber(vertical: vertical, colour: line).transition(.opacity) }
        }
        .frame(width: vertical ? thickness : nil, height: vertical ? nil : thickness)
        .marked("column.divider")
        .contentShape(Rectangle())
        .pointerStyle(vertical ? .columnResize : .rowResize)
        .motion(Motion.press, value: look)
        .help(PanesText.dividerHint)
        .accessibilityElement()
        .accessibilityLabel(PanesText.divider)
        .accessibilityAdjustableAction { _ in }
    }
}
