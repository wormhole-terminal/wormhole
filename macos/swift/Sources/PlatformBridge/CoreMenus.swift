// The menu bar for a window's state, from core (`keymap::menus::menus`): the layout, the flipping titles, what is
// hidden or disabled, the numbered terminals. The window's facts go in as `MenuStateRecord`; the values come back
// as `PlatformModel`'s `Menu`.

import PlatformModel
import WordsModel
import WormholeBindings

struct CoreMenus: MenuProviding {
    /// The core's Open Recent and Project Actions submenus, which list a project folder's things: this app has neither, so
    /// they are left out (`MenuBuilder` fills their slots with nothing).
    private static let absent: Set<String> = [
        Words.text("platform-menu-open-recent", fallback: "Open Recent"), Words.text("platform-menu-project-actions", fallback: "Project Actions"),
    ]

    func menus(for state: MenuState) -> [Menu] {
        keymapMenus(state: state.record).map { menu in
            Menu(
                title: menu.title,
                items: menu.items.map(MenuNode.init).filter { node in
                    if case .submenu(let title, _, _, _) = node { !Self.absent.contains(title) } else { true }
                })
        }
    }
}

extension MenuState {
    var record: MenuStateRecord {
        MenuStateRecord(
            off: off.map(\.rawValue), checked: checked.map(\.rawValue), disabled: disabled.map(\.rawValue),
            hidden: hidden.map(\.rawValue), terminals: terminals, currentTerminal: currentTerminal.map(UInt32.init),
            recent: [], projectActions: [],
            shells: shells, profiles: profiles, currentProfile: currentProfile.map(UInt32.init),
            windowProfile: windowProfile.map(UInt32.init), split: split, undo: undo, redo: redo, debug: debug,
            persistent: persistent)
    }
}

extension MenuCommand {
    /// Nil for a pick from Open Recent or Project Actions: the core is given nothing to list in them.
    init?(_ record: MenuCommandRecord) {
        switch record {
        case .action(let id): self = .action(ActionID(rawValue: id))
        case .openRecent, .runProjectAction: return nil
        case .newTerminalWith(let index): self = .newTerminalWith(Int(index))
        case .switchProfile(let index): self = .switchProfile(Int(index))
        case .openInProfile(let index): self = .openInProfile(Int(index))
        case .moveToProfile(let index): self = .moveToProfile(Int(index))
        }
    }
}

extension MenuNode {
    init(_ record: MenuItemRecord) {
        switch record.kind {
        case .action:
            // An action item always carries its command; one that does not is not drawn.
            guard let command = record.command.flatMap(MenuCommand.init) else { self = .separator; return }
            self = .item(
                MenuItem(
                    command, record.title, key: record.key.map(KeySpec.init), checked: record.checked,
                    enabled: record.enabled))
        case .separator: self = .separator
        case .services: self = .services
        case .submenu:
            self = .submenu(title: record.title, items: record.items.map(MenuNode.init), enabled: record.enabled)
        case .placeholder: self = .placeholder(record.title)
        }
    }
}
