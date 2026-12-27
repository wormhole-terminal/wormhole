// Every menu, palette and key action by its keymap id, onto the window's own verbs: one table, so a key, a menu
// item and the status item reach the same code. An action with no entry has no Swift implementation yet and is
// greyed in the menus (`MenuStateMaker`), never left out.

import AppKit
import PlatformModel
import PlatformUI
import WindowUI

@MainActor
final class ActionRouter {
    typealias Handler = @MainActor () -> Void
    private(set) var table: [ActionID: Handler] = [:]
    unowned let app: AppController

    init(app: AppController) {
        self.app = app
        table = terminalActions().merging(paneActions(), uniquingKeysWith: { first, _ in first })
            .merging(viewActions(), uniquingKeysWith: { first, _ in first })
            .merging(findActions(), uniquingKeysWith: { first, _ in first })
            .merging(outputActions(), uniquingKeysWith: { first, _ in first })
            .merging(appActions(), uniquingKeysWith: { first, _ in first })
            .merging(editActions(), uniquingKeysWith: { first, _ in first })
    }

    /// What the menus may enable: the table, and what AppKit answers itself (hide, minimise, the editing keys).
    private(set) lazy var implemented = Set(table.keys).union(StandardActions.ids).union(Self.viewed)

    func run(_ id: ActionID) {
        // A close key in the palette or shortcut browser must leave the terminal behind it alone.
        if id == "closeTerminal" || id == "closeWindow", app.hub.commands.hasKeyboard {
            app.hub.send(.showOverlay(nil))
            return
        }
        if let handler = table[id] { handler() }
    }

    /// A choice from any menu: the bar, a context menu, the status item or the Dock.
    func dispatch(_ command: MenuCommand) {
        switch command {
        case .action(let id): run(id)
        case .ambient(let command): app.ambient?.run(command)
        case .context(let action): app.runContext(action)
        case .newTerminalWith(let index):
            let shells = app.settingsModel.host.shellChoices()
            if shells.indices.contains(index) { app.newTerminal(shellKey: shells[index].key) }
        }
    }
}

extension StandardActions {
    /// The ids `StandardActions.selectors` answer.
    static let ids = Set(selectors.keys.compactMap { command -> ActionID? in
        if case .action(let id) = command { id } else { nil }
    })
}
