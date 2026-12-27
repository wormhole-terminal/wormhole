// Prefer the live tokens, including the accent, branch, opacity and accessibility adjustments.
// A model still waiting for its pick to apply can preview a bundled theme immediately.

import DesignSystem
import SettingsModel

@MainActor
enum PreviewTheme {
    static func tokens(_ model: SettingsModel) -> ThemeTokens {
        let store = ThemeStore.shared
        let mode = ThemeMode(rawValue: model.value("theme_mode").string ?? "") ?? .system
        let dark = mode.appearance(system: store.systemAppearance) == .dark
        let name = model.value(dark ? "theme" : "theme_light").string
        guard let theme = store.library.themes.first(where: { $0.name == name || $0.id == name }),
            theme.id != store.theme.id, store.preview == nil else { return store.tokens }
        return theme.tokens(increaseContrast: store.increaseContrast)
    }

    /// The name of that theme, for the specimen's "<theme> colours".
    static func name(_ model: SettingsModel) -> String {
        let store = ThemeStore.shared
        let mode = ThemeMode(rawValue: model.value("theme_mode").string ?? "") ?? .system
        let dark = mode.appearance(system: store.systemAppearance) == .dark
        let name = model.value(dark ? "theme" : "theme_light").string
        return (store.library.themes.first { $0.name == name } ?? store.theme).name
    }
}
