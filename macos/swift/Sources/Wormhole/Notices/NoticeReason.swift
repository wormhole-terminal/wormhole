// What an error said, as the explanation behind a warning's ⓘ quotes it: one short line (core's `view::notice::reason`).

import Foundation

#if WITH_UNIFFI
    import SettingsBridge
    import WormholeBindings

    enum NoticeReason {
        static func clean(_ error: String) -> String { noticeReason(error: error) }
    }
#else
    enum NoticeReason {
        static func clean(_ error: String) -> String { error.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
    }
#endif

extension AppController {
    /// The feature flags that are on, as the core has them: those of the features this app does not have too (the Feature
    /// flags page leaves those out, `flags()`).
    var flagsOn: Set<String> {
        #if WITH_UNIFFI
            if let host = settingsModel.host as? RustSettingsHost { return Set(host.handle.featureFlags().filter(\.on).map(\.key)) }
        #endif
        return Set(settingsModel.host.flags().filter(\.on).map(\.key))
    }

    /// The features that are off: what hides their actions from menus, palette and sheet, and what the core's workspace is
    /// told, so it offers none of their tabs. The ones this app does not have are off whatever the switches and flags say.
    var featuresOff: Set<String> {
        #if WITH_UNIFFI
            if let host = settingsModel.host as? RustSettingsHost { return Set(host.handle.featuresOff()).union(Self.absentFeatures) }
        #endif
        return Self.absentFeatures
    }

    /// The core's features this app has nothing for: notes and tasks, and project folders.
    private static let absentFeatures: Set<String> = ["notes", "project"]

    /// The settings were read again: the windows take the feature switches there are now (the panel's tabs are the core
    /// workspace's), and the menus, which leave out what is off, are built again.
    func featuresMoved() {
        let off = featuresOff
        sessions.forEach { HubSettings.applyFeatures(off: off, to: $0.hub) }
        menus?.windowsChanged()
    }

    /// The Notices feature (its flag): off, the notice chip is not drawn and the pane's bar says what matters.
    var noticesOn: Bool {
        flagsOn.contains("notices") || !settingsModel.host.flags().contains { $0.key == "notices" }
    }
}
