// The settings model the window and the Settings window share: the core's (`config.json`, watched) where the window is
// real, the sample's in memory everywhere else. Made once at launch, because the window follows it (`SettingsApplier`)
// whether or not the Settings window is open.

import DesignSystem
import Foundation
import SettingsModel

#if WITH_UNIFFI
    import AuxBridge
    import SettingsBridge
#endif

@MainActor
enum AppSettings {
    static func makeModel(app: AppController) -> SettingsModel {
        let model = makeBare(app: app)
        #if WITH_UNIFFI
            // Choosing, saving and renaming a theme write the picks by core's rule, through the host.
            if let host = model.host as? RustSettingsHost { ThemeStore.shared.picks = ThemePicks(host: host) }
        #endif
        model.refreshNotify = { [weak app] in app?.notices?.rereadPermission() }
        model.onRecording = { [weak app] in app?.hotkey?.pause($0) }
        model.openStudio = { [weak app] in app.map { $0.studio.show(app: $0) } }
        model.hotkeyError = { [weak app] in app?.hotkey?.error }
        model.leaveZen = { [weak app] in app?.setZen(false) }
        return model
    }

    #if WITH_UNIFFI
        /// The rows this app has no use for. What the hotkey does is not a choice here: it shows or hides the app. Nor is where
        /// the terminals are shown: they are the sidebar's list, whatever `terminals_in` holds in a config.json from the 1.x app.
        /// A row counts no notes and tasks, and there is no Project folders page: this app has neither. Nor does it offer the
        /// core's profiles, so the rows that name one and delete one are not there.
        /// The Theme Studio is a window of the system's own look, so there is no choice of a see-through one.
        /// A build that baked its channel in (the beta) has one channel, so the row that picks it is not there, and must not
        /// install a global `wh`, which would replace the shipped app's (`/usr/local/bin/wh`): the Command line tool row is
        /// not there either.
        private static var hiddenRows: Set<String> {
            let never: Set<String> = ["hotkey-action", "terminals-in", "sidebar-notes", "projects", "profile-name", "profile-delete", "studio_translucent"]
            return AuxBridge.bakedChannel() == nil ? never : never.union(["update-channel", "cli-tool"])
        }
    #endif

    private static func makeBare(app: AppController) -> SettingsModel {
        #if WITH_UNIFFI
            if app.options.isReal {
                do {
                    return try SettingsBridge.makeModel(platform: SettingsPlatform.make(app: app), hiding: hiddenRows)
                } catch {
                    FileHandle.standardError.write(Data("settings: the core's are not available (\(error)); using the sample\n".utf8)) // text: a line on stderr for whoever launched the app
                }
            }
        #endif
        return SettingsModel(backend: MockSettingsBackend(), host: MockSettingsHost())
    }
}
