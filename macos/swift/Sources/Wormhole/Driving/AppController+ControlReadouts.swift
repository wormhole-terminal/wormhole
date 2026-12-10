// text-file: a test driver's replies on the control folder, not interface text
// The control folder's read-outs of what a view holds (`WORMHOLE_DEVCTL`), each the text of the view's own model in
// `DesignSystem.Readout`'s shape (the end-to-end tests' `Readout.swift` parses it):
//   `settings-page`             the Settings page on show: nav marks, banners, each row's label, value, marks and notes
//   `theme-cards`               Appearance's theme cards, shelf by shelf, narrowed by what the filter box holds
//   `theme-filter [text]`       types `text` into the cards' filter box (nothing: clears it)
//   `status-items`              the status bar's items at the window's width (whether or not the bar is on: `status-bar on`)
// GPUI's devctl has none of these; `status-bar` is the bar's switch already (`AppController+Look`), so its items are
// `status-items`. The right panel's are `AppController+ControlPanelReadouts`.

import AppKit
import AuxModel
import AuxWindows
import DesignSystem
import Foundation
import PanesUI
import SettingsUI
import WindowUI

extension AppController {
    /// False when `command` is not one of these.
    func runReadouts(command: String, argument: String) -> Bool {
        let argument = argument.trimmingCharacters(in: .whitespaces)
        switch command {
        case "settings-page": reply(SettingsPageReadout.text(settingsModel))
        case "theme-cards": reply(ThemeCardsReadout.text(settingsModel))
        case "theme-filter":
            // The box's own binding: the cards on screen narrow, and `theme-cards` reads them.
            settingsModel.themeFilter = argument
            reply(Readout.line("theme-filter", quoted: [settingsModel.themeFilter]))
        case "status-items": reply(hub.statusItems(look: windowLook, width: window?.contentView?.bounds.width ?? 0))
        default: return runPanelReadouts(command: command, argument: argument)
        }
        return true
    }
}
