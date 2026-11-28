// Rulers in the Developer menu, after the Inspector. The menu and the Inspector are core's (`keymap/menus.rs`), shared with
// the GPUI app; the rulers are this app's own tool, so their item is added here and has no key in the keymap's table.

import PlatformModel

struct DeveloperMenuItems: MenuProviding {
    let base: any MenuProviding

    func menus(for state: MenuState) -> [Menu] {
        base.menus(for: state).map { menu in
            // The Developer menu is the one the Inspector is in; a build without the developer's tools has neither.
            guard menu.items.contains(where: { if case .item(let item) = $0 { item.command == .action("inspector") } else { false } }) else { return menu }
            return Menu(title: menu.title, items: menu.items + [.item(MenuItem(.action(ActionID(rawValue: Rulers.action)), "Rulers"))])  // text: a developer tool's name, English like Inspector
        }
    }
}
