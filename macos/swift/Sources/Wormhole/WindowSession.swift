// One window of the app: its workspace's hub, the factory of its terminals, what its panel needs and its `NSWindow`.
// The app keeps one per window (`AppController.sessions`); what is the app's alone (menus, settings, the hook socket)
// is not here.

import AppKit
import PanelUI
import WindowUI
import WindowsModel
import WorkspaceModel

@MainActor
final class WindowSession {
    let id: WindowID
    let hub: WindowHub
    let factory: TerminalFactory
    /// The core's usage service (real windows only).
    let panelUsage: AnyObject?
    /// What the right panel reads through (the core's where real).
    let panelBackends: PanelUI.PanelBackends
    /// The window is growing from the chip of the terminal torn off into it (`TearOff/`).
    var grow: TearOffGrow?
    var controller: WorkspaceWindowController?
    var saver: WindowSaver?
    /// A close question of this window is up or being put together: a second one is dropped until it is answered.
    var asking = false

    init(id: WindowID, hub: WindowHub, factory: TerminalFactory, usage: AnyObject?, backends: PanelUI.PanelBackends) {
        (self.id, self.hub, self.factory, panelUsage, panelBackends) = (id, hub, factory, usage, backends)
    }

    var window: NSWindow? { controller?.window }

    /// Whether terminal `id` is one of this window's.
    func holds(_ terminal: TerminalID) -> Bool { hub.state.live.contains(terminal) }
}
