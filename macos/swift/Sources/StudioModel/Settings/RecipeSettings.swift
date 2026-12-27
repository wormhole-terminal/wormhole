// The few settings one appearance of a theme is made of, and the values they stand for: only the colours that differ from what
// the theme had, so settings at rest change nothing. The interface's colours are the core's, worked out from these.

import DesignSystem
import Foundation

/// The settings by name: what the inspector's rows and the undo steps are called.
public enum ThemeSetting: String, CaseIterable, Sendable {
    case background, accent, text, branch, style, contrast, vividness, corners, border

    /// The one colour the setting is: a value set for it by hand gives way when the setting is used.
    var token: String? {
        switch self {
        case .background: "terminal.background"
        case .accent: "primary"
        case .text: "terminal.foreground"
        case .branch: "git.branch"
        case .border: "metrics.border_width"
        case .style, .contrast, .vividness, .corners: nil
        }
    }
}

public struct RecipeSettings: Equatable, Sendable {
    /// Nil: as the theme has it.
    public var background: RGB?, accent: RGB?, text: RGB?, branch: RGB?
    public var style = PaletteStyle.own
    /// −1…1, 0 as the theme has it.
    public var contrast = 0.0, vividness = 0.0
    /// 0 square, 1 as the theme has them, 2 twice as round.
    public var corners = 1.0
    public var border: Double?

    public init() {}

    /// What the settings decide: a value here is the settings' own, not one set by hand.
    static let tokens: Set<String> = Set(
        (0..<16).map { "terminal.ansi.\($0)" }
            + ["background", "foreground", "cursor", "cursor_text", "selection_background", "selection_foreground"].map { "terminal.\($0)" }
            + ["primary", "git.branch"] + ["radius_sm", "radius_chip", "radius", "radius_lg", "border_width"].map { "metrics.\($0)" })

    /// The values that differ from `theme`, the theme as it was before the settings.
    func values(on theme: ThemeTokens) -> [String: String] {
        var values: [String: String] = [:]
        let accent = accent ?? theme.rgba(named: "primary").map { RGB($0) } ?? RGB(theme.terminal.cursor)
        let old = Palette(theme.terminal), new = Palette(old, self, accent: accent)
        func set(_ token: String, _ colour: RGB, unless before: RGB) { if colour != before { values[token] = colour.hex } }
        set("terminal.background", new.background, unless: old.background)
        set("terminal.foreground", new.foreground, unless: old.foreground)
        set("terminal.cursor", new.cursor, unless: old.cursor)
        set("terminal.selection_background", new.selection, unless: old.selection)
        if new.selection != old.selection { values["terminal.selection_foreground"] = new.foreground.hex }
        if new.cursor != old.cursor { values["terminal.cursor_text"] = new.cursor.textOn.hex }
        for slot in 0..<16 { set("terminal.ansi.\(slot)", new.ansi[slot], unless: old.ansi[slot]) }
        // A theme may have named its primary by a colour that has just moved: the accent stays the one that is shown.
        if self.accent != nil || new.ansi != old.ansi { values["primary"] = accent.hex }
        if let branch { values["git.branch"] = branch.hex }
        if corners != 1 {
            let m = theme.metrics
            for (key, value) in [("radius_sm", m.radiusSm), ("radius_chip", m.radiusChip), ("radius", m.radius), ("radius_lg", m.radiusLg)] {
                values["metrics.\(key)"] = String((value * corners).rounded())
            }
        }
        if let border { values["metrics.border_width"] = String(border) }
        return values
    }

    /// The same settings for the theme's other appearance, light or dark: the background turned over (one that is so
    /// already stays), its text worked out anew,
    /// and the accent lighter or darker where it would be lost on that background.
    func turned(light: Bool) -> RecipeSettings {
        var other = self
        other.text = nil
        other.background = background.map {
            let (l, c, h) = $0.lch
            guard $0.isLight != light else { return $0 }
            return $0.isLight ? .lch(0.21, min(max(c * 1.6, 0.012), 0.04), h) : .lch(0.975 - max(0, l - 0.25) * 0.1, min(c * 0.35, 0.014), h)
        }
        other.accent = accent?.accent(on: other.background ?? (light ? .white : RGB(hex: 0x141a26)))
        return other
    }
}
