// The menu bar for the window in front: `MenuStateMaker`'s state through `AppMenuBuilder`, put up again whenever
// anything it read changes (observation, not a timer), and the one callback that carries every choice to the
// action table. In a test instance (`--background`) the bar is built but never installed: it would replace the
// menus of the app in front.

import AppKit
import Observation
import PlatformModel
import PlatformUI
import WindowUI

@MainActor
final class MenuController {
    private let builder: AppMenuBuilder
    private let provider: any MenuProviding
    private let observation = MenuObservation()
    private unowned let app: AppController
    private var standard: [MenuCommand: Selector]
    private var shown = MenuState()

    init(app: AppController) {
        self.app = app
        // Copy goes through the app so a copy of the terminal's selection can say what it copied (the chip).
        standard = StandardActions.selectors
        standard[.action("copy")] = nil
        provider = DeveloperMenuItems(base: RekeyedMenus(base: OutputMenuItems(base: PlatformSetup.menus(app.options))))
        builder = AppMenuBuilder(builder: provider, standard: standard)
        builder.dispatcher.handler = { [weak app] command in app?.router.dispatch(command) }
    }

    /// Puts the bar up and keeps it in step with the window.
    func start() {
        refresh()
    }

    /// The window in front changed, or one came or went: the bar follows the one commands now act on.
    func windowsChanged() { refresh() }

    private func refresh() {
        let state = observation.track {
            var state = app.menuState(for: app.hub)
            // A window with a history of its own (the Theme Studio) names what Undo and Redo would do in it.
            if let titles = app.studio.editTitles { (state.undo, state.redo) = titles }
            return state
        } onChange: { [weak self] in
            self?.refresh()
        }
        shown = state
        if app.policy.touchesSystem { builder.update(state) }
    }

    /// The bar as text, one item per line with its key and marks (the control folder's `menus`).
    func dump() -> String { MenuDump.text(provider.menus(for: shown)) }

    /// Whether the bar's item for `id` is on for the window in front; nil when no menu has one (the control folder's `available`).
    func availability(of id: ActionID) -> Bool? {
        func search(_ nodes: [MenuNode]) -> Bool? {
            for node in nodes {
                switch node {
                case .item(let item) where item.command == .action(id): return item.enabled
                case .submenu(_, let inner, _, _): if let found = search(inner) { return found }
                default: continue
                }
            }
            return nil
        }
        for menu in provider.menus(for: shown) { if let found = search(menu.items) { return found } }
        return nil
    }
}

/// A front-window change refreshes the menu immediately. Retire the previous observation even if
/// the old window is still open, or each switch adds another refresh to every future state change.
@MainActor @Observable
final class MenuObservation {
    private var revision = 0

    func track<Value>(_ read: () -> Value, onChange: @escaping @MainActor () -> Void) -> Value {
        revision &+= 1
        let current = revision
        return withObservationTracking {
            _ = revision
            return read()
        } onChange: { [weak self] in
            Task { @MainActor in
                // An immediate refresh may have overtaken the queued change.
                guard self?.revision == current else { return }
                onChange()
            }
        }
    }
}
