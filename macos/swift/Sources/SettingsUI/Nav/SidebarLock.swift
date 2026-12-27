// Keeps the settings window's sidebar in: SwiftUI's split view can fix a column's width but still folds the column away
// when its edge is pulled far enough. The split view under it is AppKit's, and there it is one property of the column.
// SwiftUI sets that property again, for one when the window is opened a second time, so it is watched and set back.

import AppKit
import SwiftUI

struct SidebarLock: NSViewRepresentable {
    func makeNSView(context: Context) -> Probe { Probe() }
    func updateNSView(_ view: Probe, context: Context) { view.lock() }

    final class Probe: NSView {
        private weak var column: NSSplitViewItem?
        private var watch: NSKeyValueObservation?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            lock()
        }

        // Again when the column is laid out: the split view's controller may not be there yet when the view joins the window.
        override func layout() {
            super.layout()
            lock()
        }

        func lock() {
            var parent = superview
            while let view = parent, !(view is NSSplitView) { parent = view.superview }
            let controller = (parent as? NSSplitView)?.delegate as? NSSplitViewController
            guard let item = controller?.splitViewItems.first, item !== column else { return }
            column = item
            watch = item.observe(\.canCollapse, options: .initial) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.holdOpen() }
            }
        }

        private func holdOpen() {
            guard let column, column.canCollapse else { return }
            column.canCollapse = false
            column.canCollapseFromWindowResize = false
        }
    }
}
