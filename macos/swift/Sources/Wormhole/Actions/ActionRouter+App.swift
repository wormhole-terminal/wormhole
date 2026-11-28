// The app's own actions: its secondary windows, quitting and where it keeps its files.

import AppKit
import DesignSystem
import PlatformModel

extension ActionRouter {
    func appActions() -> [ActionID: Handler] {
        var actions = ownActions()
        // Developer ▸ Inspector (⇧⌥⌘I) and Rulers: a build with the developer's tools has them (`DeveloperTools`).
        if DeveloperTools.isOn {
            actions["inspector"] = { [unowned self] in Inspector.shared.toggle(beside: app.window) }
            actions[ActionID(rawValue: Rulers.action)] = { [unowned self] in Rulers.toggle(in: NSApp.keyWindow ?? app.window) }
        }
        return actions
    }

    private func ownActions() -> [ActionID: Handler] {
        [
            "newWindow": { [unowned self] in app.openNewWindow() },
            "newProfile": { [unowned self] in app.showProfiles(new: true) },
            "manageProfiles": { [unowned self] in app.showProfiles() },
            "settings": { [unowned self] in app.showSettings() },
            "about": { [unowned self] in app.aux.showAbout() },
            "checkForUpdates": { [unowned self] in app.aux.showUpdates() },
            "licenses": { [unowned self] in app.aux.showLicenses() },
            "sessionHosts": { [unowned self] in app.aux.showHosts() },
            "showIntro": { [unowned self] in app.aux.showWelcome() },
            "themeStudio": { [unowned self] in app.studio.toggle() },
            "openFolder": { [unowned self] in app.openFolder() },
            "showLogs": { [unowned self] in app.showLogs() },
            "quitAndEndAll": { [unowned self] in app.quit(endAll: true) },
        ]
    }
}
