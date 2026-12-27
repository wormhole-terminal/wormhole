// One pane's terminal: a plain container whose only subview is that terminal's Metal view. A terminal that is
// not on screen leaves the window (its display link pauses with it) but stays alive in `TerminalViews`. The
// container tells the pane's overlay the grid it holds after each layout, which is what the size readout
// says during a live resize.

import AppKit
import SwiftUI
import TerminalMetal
import WordsModel
import WorkspaceModel

struct TerminalHost: NSViewRepresentable {
    let views: TerminalViews
    let id: TerminalID
    let overlay: TerminalOverlay
    /// The window's opacity (`WindowLook.effectiveOpacity`), passed in so a change of it updates the view.
    let opacity: CGFloat
    let menu: @MainActor () -> NSMenu?
    /// False for the host of a start of the terminal that a Restart replaced: it is on its way out and takes no view.
    var isCurrent: @MainActor () -> Bool = { true }
    /// A pane made after its terminal was shown is in the window now (`Container.arrived`).
    var arrived: @MainActor () -> Void = {}
    /// A button went down on the terminal (`MetalTerminalView.onPress`).
    var pressed: @MainActor () -> Void = {}

    func makeNSView(context: Context) -> Container {
        let host = Container(overlay: overlay, menu: menu)
        host.setAccessibilityRole(.group)
        host.setAccessibilityLabel(Words.text("window-terminal", fallback: "Terminal"))
        host.arrived = arrived
        return host
    }

    func updateNSView(_ host: Container, context: Context) {
        // After a Restart the old start's host is updated once more before it is taken down, after the new start's host
        // has the new view: it would take that view along, and its removal would leave the pane empty.
        guard isCurrent() else { return }
        guard let wanted = views.view(for: id) else { return host.show(nil) }
        // The first drawable is presented as the view joins its window, so it needs the opacity first.
        wanted.backgroundOpacity = Double(opacity)
        host.show(wanted, takesKeys: { views.takesKeys() })
        wanted.onPress = pressed
    }

    static func dismantleNSView(_ host: Container, coordinator: ()) { host.show(nil) }

    final class Container: NSView {
        private let overlay: TerminalOverlay
        private let contextMenu: @MainActor () -> NSMenu?
        /// The terminal was shown before this container was in a window (a pane just made): it takes the keys on arrival.
        private var keysOnArrival = false
        /// Told when the container arrives in a window with a terminal waiting for the keys: the window gives them to the
        /// selected terminal, which of several panes arriving together only it knows. Whatever had them before, as a terminal
        /// shown in the window takes them: a window's first terminal is shown before its pane is in the window, and the keys
        /// were then left where AppKit put them as the window came on screen (its first key view).
        var arrived: @MainActor () -> Void = {}

        init(overlay: TerminalOverlay, menu: @escaping @MainActor () -> NSMenu?) {
            self.overlay = overlay
            contextMenu = menu
            super.init(frame: .zero)
        }

        @available(*, unavailable) required init?(coder: NSCoder) { fatalError("not decoded") }

        func show(_ view: MetalTerminalView?, takesKeys: () -> Bool = { true }) {
            guard subviews.first !== view else { return }
            subviews.forEach { $0.removeFromSuperview() }
            guard let view else { return }
            view.removeFromSuperview()
            view.frame = bounds
            view.autoresizingMask = [.width, .height]
            view.contextMenu = { [weak self] in self?.contextMenu() }
            addSubview(view)
            // The keys go to the terminal that was just shown, not to whatever had focus (unless the sidebar's Space browses).
            guard takesKeys() else { return }
            if let window { window.makeFirstResponder(view) } else { keysOnArrival = true }
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard keysOnArrival, window != nil else { return }
            keysOnArrival = false
            arrived()
        }

        /// The terminal's right-click: the native menu of its grid.
        override func menu(for event: NSEvent) -> NSMenu? { contextMenu() }

        override func layout() {
            super.layout()
            guard let view = subviews.first as? MetalTerminalView else { return }
            let grid = view.gridSize
            let live = (window?.inLiveResize ?? false) || LiveResizeDriving.simulated
            // After the update that caused this layout: the overlay is observed by the views being laid out.
            DispatchQueue.main.async { [overlay] in overlay.size.noteSize(cols: grid.cols, rows: grid.rows, live: live) }
        }
    }
}

/// The control folder's `live-resize-sim` steps the window as a drag does, which AppKit does not call a live resize: the size chip
/// is told it is one while the script holds this.
@MainActor
public enum LiveResizeDriving {
    public static var simulated = false
}
