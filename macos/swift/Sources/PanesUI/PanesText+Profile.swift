// The words of the + menu's shells and of the profile chip (`wormhole-text` sidebar catalogs).

import Foundation
import WordsModel

extension PanesText {
    static var newTerminalWith: String { Words.text("tab-new-with", fallback: "New terminal with") }
    static func profileChip(_ name: String) -> String { Words.text("profile-chip-spoken", ["name": .text(name)], fallback: "Profile \(name), switch profile") }
    static var switchTo: String { Words.text("profile-menu-switch-to", fallback: "Switch Wormhole to") }
    static var openWindowIn: String { Words.text("profile-menu-open-in", fallback: "Open a window in…") }
    static var moveWindowTo: String { Words.text("profile-menu-move-to", fallback: "Move this window to…") }
    static var newProfile: String { Words.text("profile-menu-new", fallback: "New profile…") }
    static var manageProfiles: String { Words.text("profile-menu-manage", fallback: "Manage profiles…") }
    static var settings: String { Words.text("profile-menu-settings", fallback: "Settings…") }
}
