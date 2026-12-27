import DesignSystem
@testable import SettingsUI
import SwiftUI
import XCTest

/// What a theme card's menu holds (`theme_picker/card.rs:84` `card_menu`), the one list the right-click menu and VoiceOver's
/// actions on the card's radio button are made from. That VoiceOver reads those actions out is for a person to hear.
final class ThemeCardMenuTests: XCTestCase {
    func testThemeSwatchesUseTheSameHexSpellingsAsCore() {
        XCTAssertEqual(Color.accentHex(" #AbC "), "#aabbcc")
        XCTAssertEqual(Color.accentHex("#ABC0"), "#aabbcc")
        XCTAssertEqual(Color.accentHex("aabbcc44"), "#aabbcc")
        XCTAssertNil(Color.accentHex("#abcxy0"))
        XCTAssertNil(Color.accentHex("#12"))
    }

    func testTheMenuHidesAllButThePickAndTrashesOnlyAThemeWithAFile() throws {
        let theme = try XCTUnwrap(ThemeLibrary.bundled.themes.first)
        var builtIn = ThemeCardEntry(theme: theme, value: theme.name)
        XCTAssertFalse(builtIn.matchesPick("another"))
        XCTAssertEqual(builtIn.menu, [.hide])
        XCTAssertTrue(builtIn.matchesPick(theme.id))
        builtIn.isPicked = builtIn.matchesPick(theme.name)
        XCTAssertEqual(builtIn.menu, [], "the pick keeps its place, and a built-in has no file to trash")

        let file = "/tmp/Wormhole-swift-card-menu/themes/mine.json"
        var own = ThemeCardEntry(theme: theme, value: "mine", path: file)
        XCTAssertEqual(own.menu, [.hide, .trash])
        XCTAssertTrue(own.matchesPick("mine"))
        XCTAssertTrue(own.matchesPick(theme.name.uppercased()))
        own.isPicked = own.matchesPick(file)
        XCTAssertEqual(own.menu, [.trash], "picked by its file: not hidden, still its own to trash")
    }
}
