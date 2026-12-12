// ⌘J (`insertFolderPath`): the folder picker over the terminal in front; the folder chosen is pasted at its cursor, as the
// GPUI app does (it never cd's). ⌘O (`openFolder`) is the system's panel and a new terminal there. The providers are
// core's (typed paths, the fuzzy walk, recent folders by frecency, git branch badges) where the window is real and the
// sample's elsewhere. Recent folders are kept in the database (the `recent_folders` row GPUI keeps) while the
// flag is on, and a visit is recorded when a terminal changes folder (an event of the workspace's state, never a poll) and
// when the picker opens; with the flag off the stored list is cleared the first time a folder changes. The folders are
// followed from the first window on, not from the picker's first use: GPUI records every folder change from launch.

import AppKit
import Observation
import PlatformModel
import PlatformUI
import TerminalMetal
import WorkspaceModel

#if WITH_UNIFFI
    import PlatformBridge
#endif

@MainActor
final class FolderPicking {
    private let controller: FolderPickerController
    private unowned let app: AppController
    private var visits = FolderVisits()
    #if WITH_UNIFFI
        /// The recent folders, read from the database the first time they are needed (nil for a sample).
        private lazy var recents: CoreFolders? = app.options.isReal
            ? PlatformBridge.makeFolders(recentsJSON: PlatformBridge.storedRecents(profile: app.windowsHost.profile)) : nil
        /// Which look at the windows is the one in force: an older one's change is not followed twice.
        private var following = 0
    #endif

    init(app: AppController) {
        self.app = app
        controller = FolderPickerController(policy: app.policy)
    }

    /// The app's windows changed (one opened or closed): the terminals of those there are now are the ones followed.
    func windowsChanged() {
        #if WITH_UNIFFI
            if app.options.isReal { follow() }
        #endif
    }

    /// The open picker's driver and panel, for the control folder's `folder-picker` (nil while it is closed).
    var driver: FolderPickerDriver? { controller.driver }
    var panelFrame: CGRect? { controller.panel?.frame }
    func close() { controller.close() }

    /// The key's and the menu's way in: only over the terminal that has the keyboard (a paste must not land in one the
    /// person is not in) and only with the Folder picker feature flag on.
    func insertPath() {
        guard app.flagsOn.contains("folder_picker"),
            let view = app.selectedView, view.window?.isKeyWindow == true, view.window?.firstResponder === view
        else { return }
        open()
    }

    /// The picker itself, over the terminal in front; a pick is pasted there.
    func open() {
        guard let window = app.window, let content = window.contentView else { return }
        // The terminal it opens over: a pick goes only there, and the picker closes when another comes in front.
        let view = app.selectedView
        let opened = app.hub.state.selected
        let cwd = app.hub.state.terminals.first { $0.id == opened }?.folder.map { HomeFolder.expanding($0) } ?? HomeFolder.path
        // Window coordinates from the top left. The anchor is the cursor cell of the last frame; before one, the pane's
        // bottom left line (GPUI `folder_picker/mod.rs`).
        func fromTop(_ frame: CGRect) -> CGRect { CGRect(x: frame.minX, y: content.bounds.height - frame.maxY, width: frame.width, height: frame.height) }
        let pane = view.map { fromTop($0.convert($0.bounds, to: nil)) } ?? content.bounds
        let cursor = view?.cursorFrameInWindow.map(fromTop) ?? CGRect(x: pane.minX, y: pane.maxY - 20, width: 10, height: 20)
        visit(cwd)
        let (providers, decorators) = sources
        controller.open(
            over: window, pane: pane, cursor: cursor, context: PickerContext(cwd: cwd), providers: providers, decorators: decorators,
            onPick: { [weak view] path in view?.source.paste(path) }, onForget: { [weak self] path in self?.forget(path) })
        closeWhenSelectionMoves(from: opened)
    }

    private func closeWhenSelectionMoves(from opened: TerminalID?) {
        withObservationTracking { _ = app.hub.state.selected } onChange: { [weak self] in
            Task { @MainActor in
                guard let self else { return }
                if self.app.hub.state.selected != opened { self.controller.close() } else { self.closeWhenSelectionMoves(from: opened) }
            }
        }
    }

    private var sources: ([any FolderProviding], [any FolderDecorating]) {
        #if WITH_UNIFFI
            if let recents { return (recents.providers, recents.decorators) }
        #endif
        return ([MockFolders.sample], [MockFolders.sample])
    }

    /// The folder of the terminal the picker opens over counts as a visit (a terminal started there never said so).
    private func visit(_ folder: String) {
        #if WITH_UNIFFI
            if recents?.recordVisit(folder) == true { save() }
        #endif
    }

    private func forget(_ path: String) {
        #if WITH_UNIFFI
            recents?.forget(path)
            save()
        #endif
    }

    #if WITH_UNIFFI
        /// The recent folders as the database keeps them (the control folder's `recents folders`).
        var recentFoldersJSON: String? { recents?.recentsJSON() }

        private func save() {
            if let json = recents?.recentsJSON() { PlatformBridge.storeRecents(json, profile: app.windowsHost.profile) }
        }

        /// Records each terminal's folder as it changes: every window's, folded groups included (every folder change is a visit).
        private func follow() {
            following += 1
            let mine = following
            let found = withObservationTracking {
                app.sessions.flatMap { $0.hub.state.all.map { (terminal: $0.id, folder: $0.folder) } }
            } onChange: { [weak self] in
                Task { @MainActor in
                    if let self, self.following == mine { self.follow() }
                }
            }
            let outcome = visits.take(found, recorded: app.flagsOn.contains("folder_picker"))
            // Kept only while the flag is on; the first change with it off forgets what it learned.
            if outcome.forget { recents?.clear() }
            let visited = outcome.visits.filter { recents?.recordVisit(HomeFolder.expanding($0)) == true }
            if outcome.forget || !visited.isEmpty { save() }
        }
    #endif
}
