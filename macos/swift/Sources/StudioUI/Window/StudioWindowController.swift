// The Studio's window: the system's title bar and toolbar over the preview and the inspector, closing through the session so
// unsaved edits are asked about first. One at a time: opening it again brings it forward (`toggle_studio`).

import AppKit
import DesignSystem
import SettingsModel
import StudioModel
import SwiftUI
import WindowUI

@MainActor
public final class StudioWindowController: NSObject, NSWindowDelegate {
    private var window: NSWindow?
    private var session: StudioSession?
    /// The preview, for a driver that has no pointer; nil while the Studio is closed.
    public private(set) var stage: Stage?
    private lazy var undoManager = StudioUndoManager { [unowned self] in self.session!.document }
    /// The panel and pasteboard of Export JSON and Copy JSON; a check replaces them with a scratch folder's.
    public var outputs = StudioOutputs.system { didSet { session?.outputs = outputs } }

    /// Opens the Studio on `theme` (what is in use), or brings the open one forward. The preview is drawn with the app's own
    /// `look` on `terminals`, which end with the window; `settings` is what the Window tab changes.
    public func show(
        theme: String, environment: StudioEnvironment, store: ThemeStore = .shared, look: WindowUI.WindowLook, terminals: TerminalViews, settings: SettingsModel
    ) throws {
        if let window {
            TestInstance.bring(window)
            return
        }
        let session = try StudioSession(theme: theme, environment: environment, store: store)
        let stage = Stage(look: look, terminals: terminals)
        let host = NSHostingController(rootView: StudioView(session: session, stage: stage, settings: settings, store: store))
        host.sceneBridgingOptions = [.toolbars, .title]
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        window.toolbarStyle = .unified
        let room = NSScreen.main?.visibleFrame.size ?? Self.size
        window.setContentSize(NSSize(width: min(Self.size.width, room.width - 40), height: min(Self.size.height, room.height - 60)))
        window.center()
        window.setFrameAutosaveName("ThemeStudio")  // text: an autosave name
        window.delegate = self
        window.isReleasedWhenClosed = false
        session.window = window
        session.outputs = outputs
        (self.window, self.session, self.stage) = (window, session, stage)
        TestInstance.bring(window)
    }

    private static let size = NSSize(width: 1520, height: 900)

    public var isOpen: Bool { window != nil }

    /// Whether the Studio is the key window, and the app hearing that it became or stopped being it (the Edit menu's words follow).
    public var isKey: Bool { window?.isKeyWindow == true }
    public var onKeyChange: (@MainActor () -> Void)?
    public func windowDidBecomeKey(_ notification: Notification) { onKeyChange?() }
    public func windowDidResignKey(_ notification: Notification) { onKeyChange?() }

    /// Closes the window as the red light does: unsaved edits are asked about first (⌥⌘, with the Studio open).
    public func close() { window?.performClose(nil) }

    /// The open window's session, for a driver that has no pointer (the control folder's `studio-do`).
    public var activeSession: StudioSession? { session }

    /// The draft in the open window, for a driver that has no pointer (the control folder's `studio-*`).
    public var document: StudioDocument? { session?.document }

    /// Save theme (⌘S) and Duplicate, for the menu bar and the palette: no-ops while the Studio is closed.
    public func saveTheme() async { await session?.save() }
    public func duplicateTheme() { session?.duplicate() }
    public func exportJSON() async { await session?.exportJSON() }
    public func copyJSON() { session?.copyJSON() }

    /// The Edit menu's Undo and Redo are the draft's steps while this window is in front.
    public func windowWillReturnUndoManager(_ window: NSWindow) -> UndoManager? { session == nil ? nil : undoManager }

    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard let session else { return true }
        Task {
            if await session.requestClose() { sender.delegate = nil; sender.close(); closed() }
        }
        return false
    }

    private func closed() {
        stage?.hub.terminals.shutdown()
        (window, session, stage) = (nil, nil, nil)
    }
}
