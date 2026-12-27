// The Settings window: a titled window with a transparent title bar over the nav, as the GPUI one. It shows one
// `SettingsView` coloured live by `ThemeStore`; a backend change reaches the store through `ThemeSync`. Esc and ⌘W
// close it. ⌘, belongs to the app's menu, which calls `show()`.

import AppKit
import AuxModel
import DesignSystem
import SettingsModel
import SwiftUI

@MainActor
public final class SettingsWindowController: NSWindowController, NSWindowDelegate {
    public let model: SettingsModel
    /// The updater the Updates page draws from; nil in a build without one.
    public let updates: UpdateViewModel?
    private var observation: SettingsObservation?

    public init(model: SettingsModel, updates: UpdateViewModel? = nil, themeStore: ThemeStore = .shared) {
        self.model = model
        self.updates = updates
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: SettingsMetric.windowSize),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.title = SettingsText.settings
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        // The Settings window is never full screen (`forbid_fullscreen`).
        window.collectionBehavior.insert(.fullScreenNone)
        window.isReleasedWhenClosed = false
        window.setFrameAutosaveName("WormholeSettings") // text: an autosave name
        super.init(window: window)
        let content = NSHostingView(
            rootView: SettingsView(model: model) { [weak window] in window?.performClose(nil) }.environment(\.settingsUpdates, updates).themed(themeStore))
        // The least and the most the window goes to are the ones above, not what the hosting view would make of its content.
        content.sizingOptions = []
        window.contentView = content
        ThemeSync.apply(model.values, to: themeStore)
        observation = model.backend.observe { [weak model] in
            if let model { ThemeSync.apply(model.values, to: themeStore) }
        }
        window.delegate = self
    }

    /// Closed, the window is kept: what its pages watch ends now, and starts again in `show`.
    public func windowWillClose(_ notification: Notification) { model.windowShown = false }

    @available(*, unavailable) public required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    /// The page's column is as wide as it goes: a wider window would only add empty space (`WINDOW_MAX_W`). Set each time the
    /// window opens and held in `windowWillResize`, since the split view sets the window's limits itself once it is in it.
    private func limitSize() {
        guard let window else { return }
        window.minSize = SettingsMetric.windowMin
        window.maxSize = NSSize(width: SettingsMetric.windowMaxWidth, height: .greatestFiniteMagnitude)
        let fitting = windowWillResize(window, to: window.frame.size)
        if fitting != window.frame.size { window.setFrame(NSRect(origin: window.frame.origin, size: fitting), display: true) }
    }

    public func windowWillResize(_ sender: NSWindow, to size: NSSize) -> NSSize {
        NSSize(
            width: min(max(size.width, SettingsMetric.windowMin.width), SettingsMetric.windowMaxWidth),
            height: max(size.height, SettingsMetric.windowMin.height))
    }

    /// Opens the window (or brings it forward) on `section` when given.
    public func show(section: String? = nil) {
        if let section { model.show(section) }
        model.windowShown = true
        model.host.windowOpened()
        model.profile.reload()
        TestInstance.bring(window)
        limitSize()
    }
}
