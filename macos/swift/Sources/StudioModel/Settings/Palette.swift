// The terminal's colours from a few settings. Two ways: a theme's own colours moved to another background, contrast or
// strength (each keeps its hue and its contrast on the background, so in the middle nothing changes), or a palette made in a
// style. The interface's colours are not here: the core works them out from these.

import DesignSystem
import Foundation

public struct Palette: Equatable, Sendable {
    public var background, foreground, cursor, selection: RGB
    public var ansi: [RGB]

    public init(_ theme: TerminalPalette) {
        background = RGB(theme.background)
        foreground = RGB(theme.foreground)
        cursor = RGB(theme.cursor)
        selection = RGB(theme.selectionBackground)
        ansi = theme.ansi.map { RGB($0) }
    }

    /// What two colours give, as a new theme made of them has it.
    public init(background: RGB, accent: RGB, library: ThemeLibrary = .bundled) {
        var settings = RecipeSettings()
        (settings.background, settings.accent, settings.style) = (background, accent, .balanced)
        let base = library.theme(id: background.isLight ? library.defaultLight : library.defaultDark) ?? library.themes[0]
        self.init(Palette(base.tokens().terminal), settings, accent: accent)
    }

    /// `base` as `settings` change it; `accent` is the primary colour in force.
    init(_ base: Palette, _ settings: RecipeSettings, accent: RGB) {
        self = base
        let old = background, new = settings.background ?? old
        let dark = !new.isLight, turned = old.isLight != new.isLight
        let strength = 1 + 0.4 * settings.contrast
        let vivid = settings.vividness < 0 ? 1 + 0.85 * settings.vividness : 1 + 0.9 * settings.vividness

        /// The colour with the contrast it had, on the new background. One darker than a dark background (or lighter than a
        /// light one) has none to keep: it stays as far from the background as it was.
        func moved(_ colour: RGB, vivid: Double = 1) -> RGB {
            let (l, c, h) = colour.lch
            let from = old.lch.l
            guard old.isLight ? l < from : l > from else { return .lch(min(max(new.lch.l + l - from, 0), 1), c * vivid, h) }
            return .reaching(pow(colour.contrast(old), strength), on: new, chroma: c * vivid, hue: h)
        }
        background = new
        let tint = min(new.lch.c, 0.02), hue = new.lch.h
        let moves = new != old || settings.contrast != 0
        foreground = settings.text ?? (turned ? .reaching(11 * strength, on: new, chroma: tint, hue: hue) : moves ? moved(foreground) : foreground)
        if settings.style == .own, !turned {
            if moves || settings.vividness != 0 {
                ansi = ansi.enumerated().map { [0, 7, 8, 15].contains($0) ? moved($1) : moved($1, vivid: vivid) }
            }
        } else {
            ansi = Self.made(settings.style, on: new, foreground: foreground, accent: accent, strength: strength, vivid: vivid)
        }
        if settings.accent != nil || turned { cursor = accent }
        if settings.accent != nil || new != old { selection = new.mix(accent, dark ? 0.32 : 0.22) }
    }

    private static func made(_ style: PaletteStyle, on bg: RGB, foreground: RGB, accent: RGB, strength: Double, vivid: Double) -> [RGB] {
        let dark = !bg.isLight, accentHue = accent.lch.h, pull = accent.lch.c > 0.03 ? 8.0 : 0
        let base = pow((dark ? 6.6 : 5.6) * style.lift, strength)
        // In one colour the six differ by how far they stand out; red keeps its hue, so an error still looks like one.
        let steps = style == .mono ? [1, 1.25, 1.6, 0.85, 1.05, 1.45] : dark ? [1, 1.25, 1.4, 1, 1, 1.25] : [1, 1, 1, 1, 1, 1]
        func hue(_ slot: Int) -> Double {
            if style == .mono, slot > 0 { return accentHue }
            let away = (accentHue - style.hues[slot] + 540).truncatingRemainder(dividingBy: 360) - 180
            return style.hues[slot] + max(-pull, min(pull, away))
        }
        func six(_ bright: Double) -> [RGB] {
            (0..<6).map { .reaching(max(base * steps[$0] * bright, 3), on: bg, chroma: style.chroma * vivid, hue: hue($0)) }
        }
        func grey(_ ratio: Double) -> RGB { .reaching(ratio, on: bg, chroma: min(bg.lch.c, 0.02), hue: bg.lch.h) }
        return dark
            ? [grey(1.35)] + six(1) + [foreground.mix(bg, 0.18)] + [grey(3.4)] + six(1.3) + [foreground.mix(.white, 0.6)]
            : [foreground] + six(1) + [grey(4.6)] + [grey(5.6)] + six(1.2) + [grey(3.2)]
    }
}
