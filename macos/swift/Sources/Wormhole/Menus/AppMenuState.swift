// What the menu bar shows of the window in front, with the parts that come from the app.

import PlatformModel
import WindowUI

extension AppController {
    /// What the menu bar shows of the window in front, with the part that comes from the app: the shells New Terminal With
    /// offers.
    func menuState(for hub: WindowHub) -> MenuState {
        var state = hub.menuState(
            look: sessions.first { $0.hub === hub }?.dress.look ?? look, isFullScreen: window?.styleMask.contains(.fullScreen) ?? false, implemented: router.implemented,
            // The flags of the window's own profile, which is not always the shown one.
            flagsOn: sessions.first { $0.hub === hub }.map(flagsOn) ?? Set(settingsModel.host.flags().filter(\.on).map(\.key)))
        // An action of a feature that is off in the window's profile is left out (`FeatureMask::hidden_actions`).
        if let session = sessions.first(where: { $0.hub === hub }) {
            let off = featuresOff(session)
            state.hidden.formUnion(Keymap.shared.entries.filter { $0.feature.map(off.contains) ?? false }.map(\.id))
        }
        // Terminals that outlive the app are the shown profile's switch, not the window's (`persistent_terminals_on`).
        state.persistent = settingsModel.host.flags().contains { $0.key == "persistent_terminals" && $0.on }
        state.shells = settingsModel.host.shellChoices().map(\.name)
        return state
    }
}
