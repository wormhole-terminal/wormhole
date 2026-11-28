// Two things a row or a head wears for a while: the highlight of a row that just moved to another group (600 ms, fading
// out; `MOVE_FLASH`) and the mark of the one whose context menu is open. The GPUI app rings it as a keyboard stop
// (`row/mod.rs`, `group_head.rs`); here it keeps the fill it has under the pointer, which the menu took away: the owner
// wanted no outline on the list's rows but the keyboard's own (2026-11-28). A SwiftUI `.contextMenu` reports no state, so
// the mark follows AppKit's menu tracking while the pointer is over the row.

import AppKit
import DesignSystem
import SwiftUI

struct RowFlash: View {
    let shape: RoundedRectangle
    @State private var faded = false
    @Environment(\.tokens) private var tokens

    /// How long the row that moved stays highlighted, fading out.
    static let duration = 0.6

    var body: some View {
        shape.fill(tokens.stateHighlight).opacity(faded ? 0 : 1).allowsHitTesting(false)
            .onAppear { withAnimation(.linear(duration: Self.duration)) { faded = true } }
    }
}

struct OpenMenuRing: ViewModifier {
    let hovering: Bool
    /// The row's or the head's own shape.
    let shape: RoundedRectangle
    @State private var open = false
    @Environment(\.tokens) private var tokens

    func body(content: Content) -> some View {
        content
            .overlay { if open { shape.fill(tokens.stateHover).allowsHitTesting(false) } }
            .onReceive(NotificationCenter.default.publisher(for: NSMenu.didBeginTrackingNotification)) { _ in if hovering { open = true } }
            .onReceive(NotificationCenter.default.publisher(for: NSMenu.didEndTrackingNotification)) { _ in open = false }
    }
}

extension View {
    /// The hover's fill for as long as this view's context menu is open; `hovering`: the pointer is over it.
    func ringWhileMenuOpen(hovering: Bool, shape: RoundedRectangle) -> some View {
        modifier(OpenMenuRing(hovering: hovering, shape: shape))
    }
}
