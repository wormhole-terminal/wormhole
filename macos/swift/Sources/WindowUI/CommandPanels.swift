// Each workspace owns its command windows. AppKit keeps the workspace's first responder in place while
// a panel edits a query, including when a different terminal is picked with Shortcuts still visible.

import AppKit
import DesignSystem
import PaletteUI
import SwiftUI
import WordsModel
import WorkspaceModel

@MainActor
public final class CommandPanels: NSObject, NSWindowDelegate {
    public private(set) var panel: NSPanel?
    private weak var owner: NSWindow?
    private weak var look: WindowLook?
    private weak var hub: WindowHub?
    private var background = false
    private var shortcutsOrigin: CGPoint?

    /// A driven background instance cannot actually make a window key.
    public var hasKeyboard: Bool { panel.map { $0.isKeyWindow || (background && owner?.isKeyWindow != true) } ?? false }

    public func attach(to window: NSWindow?, look: WindowLook, background: Bool) {
        owner = window
        self.look = look
        self.background = background
    }

    public func detach() {
        remove(returnKeys: false)
        owner = nil
    }

    func present(_ kind: Overlay?, for hub: WindowHub) {
        remove(returnKeys: kind == nil)
        guard let kind, let owner, let look else { return }
        self.hub = hub
        let child = CommandPanel(kind, frame: frame(for: kind, over: owner))
        panel = child
        child.delegate = self
        let content = CommandContent(kind: kind, hub: hub).themed(look.themes).ignoresSafeArea()
        let host = NSHostingView(rootView: content)
        host.sizingOptions = []
        child.contentView = host
        // The palette follows the workspace. Shortcuts has its own floating level and moves independently.
        if kind == .palette {
            owner.addChildWindow(child, ordered: .above)
        } else if background && !owner.isKeyWindow {
            child.orderBack(nil)
        }
        if !background || owner.isKeyWindow { child.makeKeyAndOrderFront(nil) }
    }

    private func remove(returnKeys: Bool) {
        guard let panel else { return }
        let wasKey = panel.isKeyWindow
        if panel.isMovable { shortcutsOrigin = panel.frame.origin }
        self.panel = nil
        panel.delegate = nil
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
        panel.contentView = nil
        if returnKeys && wasKey && NSApp.isActive { owner?.makeKey() }
    }

    public func windowDidResignKey(_ notification: Notification) {
        guard let child = notification.object as? NSPanel, child === panel, hub?.state.overlay == .palette else { return }
        // Finish the key-window change before ordering the old window out.
        DispatchQueue.main.async { [weak self, weak child] in
            guard let self, let child, self.panel === child, !child.isKeyWindow else { return }
            self.hub?.send(.showOverlay(nil))
        }
    }

    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        hub?.send(.showOverlay(nil))
        return false
    }

    private func frame(for kind: Overlay, over window: NSWindow) -> CGRect {
        let bounds = window.screen?.visibleFrame ?? NSScreen.main?.visibleFrame ?? window.frame
        let palette = kind == .palette
        let width = min(palette ? 666 : 838, bounds.width)
        let height = min(palette ? 454 : 614, bounds.height)
        let center = CGPoint(x: window.frame.midX - width / 2, y: window.frame.midY - height / 2)
        let origin = palette
            ? CGPoint(x: center.x, y: max(center.y, window.frame.maxY - height - 90))
            : shortcutsOrigin ?? center
        return CGRect(
            x: min(max(bounds.minX, origin.x.rounded()), bounds.maxX - width),
            y: min(max(bounds.minY, origin.y.rounded()), bounds.maxY - height), width: width, height: height)
    }
}

private final class CommandPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(_ kind: Overlay, frame: CGRect) {
        var style: NSWindow.StyleMask = [.titled, .fullSizeContentView]
        if kind == .shortcuts { style.formUnion([.utilityWindow, .closable]) }
        super.init(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        title = kind == .palette
            ? Words.text("palette-title", fallback: "Command palette")
            : Words.text("palette-sheet-title", fallback: "Keyboard Shortcuts")
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
        isFloatingPanel = kind == .shortcuts
        isMovable = kind == .shortcuts
        isMovableByWindowBackground = isMovable
        hidesOnDeactivate = isFloatingPanel
        if kind == .shortcuts {
            level = .floating
            collectionBehavior = [.fullScreenAuxiliary]
            standardWindowButton(.miniaturizeButton)?.isHidden = true
            standardWindowButton(.zoomButton)?.isHidden = true
        }
        isRestorable = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        // A moving utility window should be composited from its own backing store.
        isOpaque = kind == .shortcuts
        backgroundColor = isOpaque ? .windowBackgroundColor : .clear
    }

    override func cancelOperation(_ sender: Any?) { _ = delegate?.windowShouldClose?(self) }
}

private struct CommandContent: View {
    let kind: Overlay
    weak var hub: WindowHub?

    var body: some View {
        if let hub {
            let sources = hub.actions.palette
            switch kind {
            case .palette:
                PaletteView(state: hub.state, send: { [weak hub] in hub?.send($0) }, sources: sources, dismiss: dismiss)
            case .shortcuts:
                ShortcutSheetView(hidden: sources.hiddenActions(), hotkey: sources.hotkey(), dismiss: dismiss)
            }
        }
    }

    private func dismiss() {
        if hub?.state.overlay == kind { hub?.send(.showOverlay(nil)) }
    }
}
