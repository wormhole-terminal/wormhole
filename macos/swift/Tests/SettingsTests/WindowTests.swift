import AppKit
import DesignSystem
import FontPickerModel
import Observation
import SettingsModel
@testable import SettingsUI
import XCTest

@MainActor
final class WindowTests: XCTestCase {
    func testAChangeOfTheFontsFolderIsSeenWithEveryValueTheSame() {
        let backend = MockSettingsBackend()
        let model = SettingsModel(backend: backend, host: MockSettingsHost())
        let seen = expectation(description: "what reads the folder is drawn again")
        withObservationTracking { _ = model.fontFolder } onChange: { seen.fulfill() }
        backend.fontFolder = FontFolderState(revision: 1, families: ["Lilex"])
        wait(for: [seen], timeout: 1)
        XCTAssertEqual(model.fontFolder.families, ["Lilex"])
    }

    func testAPartOfTheTitleRowMovesToWhereItIsLetGoAndStaysInsideTheList() {
        let row = ["folder", "branch", "space", "ports"]
        XCTAssertEqual(PartsList.moved(row, from: 0, to: 1), ["branch", "folder", "space", "ports"])
        XCTAssertEqual(PartsList.moved(row, from: 3, to: 1), ["folder", "ports", "branch", "space"], "across the space, to the left side")
        XCTAssertEqual(PartsList.moved(row, from: 1, to: 9), ["folder", "space", "ports", "branch"])
        XCTAssertEqual(PartsList.moved(row, from: 2, to: -4), ["space", "folder", "branch", "ports"])
        XCTAssertEqual(PartsList.moved(row, from: 7, to: 0), row, "a part that is not there moves nothing")
    }

    func testTheControllerOpensOnTheSectionAskedAndFollowsTheThemeSettings() throws {
        let store = ThemeStore(follows: false)
        let backend = MockSettingsBackend(overrides: ["theme": "Nord", "theme_mode": "dark"])
        let controller = SettingsWindowController(model: SettingsModel(backend: backend, host: MockSettingsHost()), themeStore: store)
        XCTAssertEqual(store.theme.name, "Nord", "the stored pick is applied when the window is made")
        controller.show(section: "fonts")
        XCTAssertEqual(controller.model.selection, "fonts")
        XCTAssertNotNil(controller.window?.contentView)
        backend.set("theme", to: "Dracula")
        XCTAssertEqual(store.theme.name, "Dracula", "a change anywhere re-colours the window")
        controller.close()
    }

    func testThemeModeIsTheStoredOneEvenWhenAPickIsOfTheOtherAppearance() {
        let store = ThemeStore(follows: false)
        ThemeSync.apply(["theme": "Nord", "theme_light": "Wormhole Light", "theme_mode": "dark"], to: store)
        XCTAssertEqual(store.mode, .dark)
        XCTAssertEqual(store.theme.name, "Nord")
    }

    func testF6WalksTheAreasBothWays() {
        XCTAssertEqual(SettingsFocus.search.next(backwards: false), .nav)
        XCTAssertEqual(SettingsFocus.content.next(backwards: false), .search)
        XCTAssertEqual(SettingsFocus.search.next(backwards: true), .content)
    }

    func testEveryNavSectionHasAnIconAndNoneRepeats() {
        let ids = SettingsSchema.bundled.sections.map(\.id)
        XCTAssertEqual(Set(ids.map { Icon(section: $0).rawValue }).count, ids.count)
    }

    /// A symbol name that is not on this macOS draws nothing; the schema's own icons come from Rust, so they are held to it too.
    func testEverySymbolResolves() {
        var names = Icon.allCases.map(\.rawValue)
        for section in SettingsSchema.bundled.sections {
            for group in section.groups {
                for entry in group.entries {
                    switch entry.control {
                    case .action(_, _, let icon): names.append(icon)
                    case .segmented(let options, _, _): names += options.compactMap(\.icon)
                    default: break
                    }
                }
            }
        }
        XCTAssertFalse(names.isEmpty)
        for name in names { XCTAssertNotNil(NSImage(systemSymbolName: name, accessibilityDescription: nil), name) }
    }
}
