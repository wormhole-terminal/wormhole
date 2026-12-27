@testable import DesignSystem
@testable import StudioModel
@testable import StudioUI
import XCTest

/// The few settings on a document: what they write, how they go together with values set by hand, and undo.
@MainActor
final class SettingsTests: XCTestCase {
    private var fixtures: StudioFixtures!
    private let orange = RGB(hex: 0xff7a4d)

    override func setUpWithError() throws { fixtures = try StudioFixtures() }
    override func tearDown() { fixtures.remove() }

    func testASettingIsPreviewedAndPutBackLeavesTheFileAsItWas() throws {
        let doc = try fixtures.opening("Nord")
        let before = doc.file
        doc.change(.accent) { $0.accent = self.orange }
        XCTAssertEqual(fixtures.store.tokens.rgba(named: "primary")?.hex, "#ff7a4d")
        XCTAssertEqual(doc.tokens.terminal.cursor.hex, "#ff7a4d")
        XCTAssertEqual(doc.byHand, [], "what a setting decides was not set by hand")
        doc.change(.accent) { $0.accent = nil }
        XCTAssertEqual(doc.file, before)
        XCTAssertFalse(doc.isDirty)
    }

    func testDraggingASliderIsOneUndoStep() throws {
        let doc = try fixtures.opening("Nord")
        for step in 1...5 { doc.change(.contrast) { $0.contrast = Double(step) / 5 } }
        XCTAssertEqual(doc.undoDepth, 1)
        doc.undo()
        XCTAssertEqual(doc.settings.contrast, 0)
    }

    func testAValueSetByHandStaysWhenAnotherSettingMovesAndGivesWayToItsOwn() throws {
        let doc = try fixtures.opening("Nord")
        doc.set("terminal.ansi.1", to: "#123456")
        doc.set("terminal.background", to: "#000001")
        doc.change(.vividness) { $0.vividness = 1 }
        XCTAssertEqual(doc.tokens.terminal.ansi[1].hex, "#123456")
        doc.change(.background) { $0.background = RGB(hex: 0x101010) }
        XCTAssertEqual(doc.tokens.terminal.background.hex, "#101010")
        doc.reset(["terminal.ansi.1"])
        XCTAssertNotEqual(doc.tokens.terminal.ansi[1].hex, "#123456")
    }

    func testAThemeFromScratchStartsWithNothingToUndo() throws {
        let doc = try StudioDocument.new(background: RGB(hex: 0xfaf6ee), accent: orange, name: "Paper", environment: fixtures.environment, store: fixtures.store)
        XCTAssertEqual(doc.name, "Paper")
        XCTAssertEqual(doc.tokens.terminal.background.hex, "#faf6ee")
        XCTAssertNil(doc.undoLabel)
        XCTAssertTrue(doc.isFromScratch)
    }

    func testANameBeingTypedIsAnEditAndSaveTakesIt() async throws {
        let fixtures = try StudioFixtures(themes: ["Mine.json": "{ \"name\": \"Mine\", \"extends\": \"Nord\" }"])
        defer { fixtures.remove() }
        let session = try StudioSession(theme: "Mine", environment: fixtures.environment, store: fixtures.store)
        session.typedName = "Mine"
        XCTAssertFalse(session.hasEdits)
        session.typedName = "Dawn"
        XCTAssertTrue(session.hasEdits)
        await session.save()
        XCTAssertEqual(session.document.name, "Dawn")
        XCTAssertFalse(session.hasEdits)
    }
}
