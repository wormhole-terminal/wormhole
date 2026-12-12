// The settings window over the Rust core: one call makes the model with the real backend, host, search and shortcut
// rules. `SettingsBridge.makeModel()` replaces `SettingsModel(backend: MockSettingsBackend(), host: MockSettingsHost())`.
// The process must be an isolated experiment instance (`WORMHOLE_DATA_DIR` ending in `Wormhole-swift…`), or the
// handle refuses to open.

import Foundation
import SettingsModel
import WormholeBindings

public enum SettingsBridge {
    /// The pieces of a window's settings, for a caller that wants them apart.
    public struct Kit {
        public let schema: SettingsSchema
        public let backend: RustSettingsBackend
        public let host: RustSettingsHost
        public let searcher: RustSettingsSearch
        public let shortcuts: RustShortcuts
    }

    /// Opens the settings and starts following their file. Reads, and may create, `config.json`: call it off the main
    /// thread when the window is not waiting for it. The fonts folder beside it is registered with CoreText.
    @MainActor
    public static func make(
        platform: RustSettingsHost.Platform = .init(),
        importHome: String? = ProcessInfo.processInfo.environment["WORMHOLE_IMPORT_HOME"], // text: environment variable
        hiding: Set<String> = []
    ) throws -> Kit {
        let relay = WakeRelay()
        // No profile named: the one the data folder is in.
        let handle = try SettingsHandle.open(profile: nil, listener: relay)
        let schema = try SettingsSchema(json: Data(settingsSchemaJson().utf8)).hiding(hiding)
        let backend = RustSettingsBackend(handle: handle, relay: relay, bundledFonts: platform.bundledFonts())
        return Kit(
            schema: schema, backend: backend,
            host: RustSettingsHost(handle: handle, backend: backend, platform: platform, importHome: importHome),
            searcher: RustSettingsSearch(handle: handle, schema: schema), shortcuts: RustShortcuts())
    }

    /// The window's model over the real core.
    @MainActor
    public static func makeModel(
        platform: RustSettingsHost.Platform = .init(), selection: String = "appearance", hiding: Set<String> = []
    ) throws -> SettingsModel {
        let kit = try make(platform: platform, hiding: hiding)
        return SettingsModel(
            schema: kit.schema, backend: kit.backend, host: kit.host, searcher: kit.searcher,
            shortcuts: kit.shortcuts, selection: selection)
    }
}
