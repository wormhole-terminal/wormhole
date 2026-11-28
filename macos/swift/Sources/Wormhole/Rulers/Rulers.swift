// Rulers (Developer ▸ Rulers, `rulers` on the control folder): a developer's tool for checking alignment. A window gets a
// ruler along its top and left edge, in points from its top left corner; a drag out of a ruler makes a guide, a guide is
// dragged to move it and back into its ruler to remove it, and a double click where the rulers meet removes them all.
// Each window has its own; they are not kept when the rulers go.

import AppKit

@MainActor
enum Rulers {
    /// The menu's action. Not one of core's keymap: the tool is this app's own, the GPUI app has none.
    nonisolated static let action = "rulers"

    static func overlay(in window: NSWindow?) -> RulerOverlay? {
        window?.contentView?.subviews.lazy.compactMap { $0 as? RulerOverlay }.first
    }

    /// Puts the rulers on `window`, or takes them (and their guides) off it.
    static func toggle(in window: NSWindow?) {
        if let overlay = overlay(in: window) {
            overlay.removeFromSuperview()
        } else if let content = window?.contentView {
            let overlay = RulerOverlay(frame: content.bounds)
            content.addSubview(overlay, positioned: .above, relativeTo: nil)
        }
    }
}
