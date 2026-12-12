// The parts of the menu bar that follow the window in front: the shells and the terminals 1–9.

import Foundation
import WordsModel

extension MenuBuilder {
    func dynamic(_ part: MenuLayout.Dynamic, _ state: MenuState) -> [MenuNode] {
        switch part {
        // The core's slots for Open Recent and Project Actions, which list a project folder's things, and for its profiles:
        // this app has none of them.
        case .recentFolders, .projectActions, .profiles: []
        case .newTerminalWith:
            [
                list(
                    Words.text("platform-menu-new-terminal-with", fallback: "New Terminal With"),
                    state.shells.enumerated().map { .item(MenuItem(.newTerminalWith($0), $1)) },
                    Words.text("platform-menu-no-shells", fallback: "No Shells"))
            ]
        case .terminals:
            state.terminals.prefix(9).enumerated().map { index, name in
                let id = ActionID.terminal(index + 1)
                return .item(MenuItem(.action(id), name, key: keymap.key(id), checked: state.currentTerminal == index))
            }
        }
    }

    /// A submenu of what the window has; with nothing, the greyed `empty` in it.
    private func list(_ title: String, _ items: [MenuNode], _ empty: String) -> MenuNode {
        .submenu(title: title, items: items.isEmpty ? [.placeholder(empty)] : items)
    }
}
