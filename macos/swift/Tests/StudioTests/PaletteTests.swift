@testable import DesignSystem
@testable import StudioModel
import XCTest

final class PaletteTests: XCTestCase {
    private func theme(_ name: String) throws -> ThemeTokens {
        try XCTUnwrap(ThemeLibrary.bundled.themes.first { $0.name == name }).tokens()
    }

    func testSettingsAtRestChangeNothingInAnyTheme() {
        for theme in ThemeLibrary.bundled.themes {
            XCTAssertEqual(RecipeSettings().values(on: theme.tokens()), [:], theme.name)
        }
    }

    func testAnotherBackgroundKeepsHowFarEachColourStandsOut() throws {
        let nord = try theme("Nord")
        var settings = RecipeSettings()
        settings.background = RGB(hex: 0x101418)
        let old = Palette(nord.terminal), new = Palette(old, settings, accent: old.cursor)
        for slot in 1..<7 {
            XCTAssertEqual(new.ansi[slot].contrast(new.background), old.ansi[slot].contrast(old.background), accuracy: 0.15, "slot \(slot)")
        }
    }

    func testEveryStyleIsReadableOnDarkAndLight() {
        for background in [0x000000, 0x141a26, 0x3b3b3b, 0xffffff, 0xf8f3fa].map({ RGB(hex: $0) }) {
            for style in PaletteStyle.allCases where style != .own {
                var settings = RecipeSettings()
                (settings.background, settings.style) = (background, style)
                let palette = Palette(Palette(background: background, accent: RGB(hex: 0xff7a4d)), settings, accent: RGB(hex: 0xff7a4d))
                for slot in 1..<7 {
                    XCTAssertGreaterThanOrEqual(palette.ansi[slot].contrast(background), 2.95, "\(style) slot \(slot) on \(background.hex)")
                }
            }
        }
    }

    func testTheOtherAppearanceTurnsTheBackgroundOver() {
        var settings = RecipeSettings()
        (settings.background, settings.text) = (RGB(hex: 0x141a26), RGB.white)
        XCTAssertEqual(settings.turned(light: true).background?.isLight, true)
        XCTAssertNil(settings.turned(light: true).text, "white text is not carried onto a light background")
        XCTAssertEqual(settings.turned(light: true).turned(light: false).background?.isLight, false)
    }

    func testAColourIsReadFromItsHexOnly() {
        XCTAssertEqual(RGB("#ff7a4d")?.hex, "#ff7a4d")
        for text in ["ff7a4d", "#ff7a4", "#ff7a4dd", "#gg0000", ""] { XCTAssertNil(RGB(text), text) }
    }
}
