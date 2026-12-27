@testable import DesignSystem
import Foundation
@testable import StudioModel
import XCTest

@MainActor
final class ListTests: XCTestCase {
    func testEveryTokenIsInExactlyOneGroupTheTerminalsFirst() throws {
        let theme = ThemeLibrary.bundled.themes[0]
        let groups = TokenGroup.all(syntaxKeys: Array(theme.tokens().syntaxKeys))
        let listed = groups.flatMap(\.tokens)
        for info in ThemeLibrary.bundled.catalog { XCTAssertEqual(listed.filter { $0 == info.name }.count, 1, info.name) }
        XCTAssertEqual(Set(groups.map(\.id)).count, groups.count)
        XCTAssertEqual(groups.first?.name, "Terminal")
        XCTAssertEqual(groups.last?.name, "Syntax")
    }

    func testFileNames() {
        XCTAssertEqual(ThemeFileNames.fileName(for: "Soltari / Night"), "Soltari  Night.json")
        XCTAssertEqual(ThemeFileNames.exportName("Tokyo Night Custom"), "tokyo-night-custom.json")
        XCTAssertEqual(ThemeFileNames.exportName("  Dusk / 2 "), "dusk-2.json")
        XCTAssertEqual(ThemeFileNames.exportName("…"), "theme.json")
        XCTAssertEqual(ThemeFileNames.copyName("Dusk") { _ in false }, "Dusk copy")
        XCTAssertEqual(ThemeFileNames.copyName("Dusk") { $0 == "Dusk copy" || $0 == "Dusk copy 2" }, "Dusk copy 3")
    }
}
