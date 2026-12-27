// Apply one snapshot so a theme change only resolves the final combination of picks, accents and window look.

import DesignSystem
import Foundation
import SettingsModel
import SwiftUI

@MainActor
public enum ThemeSync {
    public static func apply(_ values: [String: JSONValue], to store: ThemeStore = .shared) {
        store.showsBorders = values["borders"]?.bool ?? true
        store.textScale = SettingsMetric.textScale(values["settings_text_size"]?.string)
        var secondary = SecondaryLook()
        secondary.settings = values["settings_translucent"]?.bool ?? true
        secondary.studio = values["studio_translucent"]?.bool ?? true
        secondary.hosts = values["hosts_translucent"]?.bool ?? true
        secondary.opacity = values["opacity"]?.number.map { min(max($0, 0.3), 1) } ?? 0.8
        secondary.blur = values["blur"]?.bool ?? true
        var next = store.settings
        applyPicks(values, library: store.library, to: &next)
        if let raw = values["theme_mode"]?.string, let mode = ThemeMode(rawValue: raw) { next.mode = mode }
        applyAccents(values, to: &next)
        next.look = WindowLook(opacity: secondary.opacity, blur: secondary.blur)
        if next != store.settings { store.settings = next }
        if secondary != store.secondary { store.secondary = secondary }
        store.interfaceFont = InterfaceFont(
            family: values["ui_font_family"]?.string ?? "", size: values["ui_font_size"]?.number ?? InterfaceFont.defaultSize)
    }

    /// The picks as `config.json` holds them: a bundled theme by its name or slug, anything else (a theme of the person's
    /// own, by name, slug or path) as written, for core's resolver to find (`theme_resolve::find`). A pick that does not
    /// resolve is reported (`ThemeStore.problem`) and the default shows until it is fixed, as in the GPUI app.
    private static func applyPicks(_ values: [String: JSONValue], library: ThemeLibrary, to next: inout ThemeSettings) {
        for (key, dark) in [("theme", true), ("theme_light", false)] {
            guard let raw = values[key]?.string?.trimmingCharacters(in: .whitespaces), !raw.isEmpty else { continue }
            let pick = library.themes.first {
                $0.id.caseInsensitiveCompare(raw) == .orderedSame || $0.name.caseInsensitiveCompare(raw) == .orderedSame
            }?.id ?? raw
            if dark { next.darkTheme = pick } else { next.lightTheme = pick }
        }
    }

    /// `primary_color` while `theme_primary` is off (a config from before the switch: while a colour is set), and
    /// `branch_color`'s pick of the theme's, the primary or its own colour.
    private static func applyAccents(_ values: [String: JSONValue], to next: inout ThemeSettings) {
        let picked = values["primary_color"]?.string?.trimmingCharacters(in: .whitespaces) ?? ""
        let themes = values["theme_primary"]?.bool ?? picked.isEmpty
        next.primary = themes ? "" : Color.accentHex(picked) ?? ""
        let custom = values["branch_color_custom"]?.string?.trimmingCharacters(in: .whitespaces) ?? ""
        switch values["branch_color"]?.string {
        case "primary": next.branch = .primary
        case "custom": next.branch = Color.accentHex(custom).map(ThemeSettings.BranchChoice.custom) ?? .theme
        default: next.branch = .theme
        }
    }
}
