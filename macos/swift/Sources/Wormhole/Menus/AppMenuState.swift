// What the menu bar shows of the window in front, with the parts that come from the app.

import PlatformModel
import WindowUI

extension AppController {
    /// What the menu bar shows of the window in front, with the part that comes from the app: the shells New Terminal With
    /// offers.
    func menuState(for hub: WindowHub) -> MenuState {
        let flags = flagsOn
        var state = hub.menuState(
            look: look, isFullScreen: window?.styleMask.contains(.fullScreen) ?? false, implemented: router.implemented, flagsOn: flags)
        // An action of a feature that is off is left out (`FeatureMask::hidden_actions`).
        let off = featuresOff
        state.hidden.formUnion(Keymap.shared.entries.filter { $0.feature.map(off.contains) ?? false }.map(\.id))
        state.persistent = flags.contains("persistent_terminals")
        state.shells = settingsModel.host.shellChoices().map(\.name)
        return state
    }
}
