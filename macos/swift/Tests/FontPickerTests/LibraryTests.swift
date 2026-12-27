import XCTest

@testable import FontPickerModel

/// What the library does with the system's answers, in the two steps GPUI shows ("Loading…", "Finding monospace…").
@MainActor
final class LibraryTests: XCTestCase {
    private struct Rules: FontRules {
        let bundledFamily = "JetBrains Mono"
        let bundledFiles: [URL] = []
        var custom = CustomFonts(files: [URL(fileURLWithPath: "/tmp/Wormhole-swift-x/Iosevka.ttf")], families: [CustomFamily(name: "Iosevka", monospace: true)])
        func scanCustomFonts() -> CustomFonts { custom }
        func choices(in catalog: FontCatalog, query: String, monospaceOnly: Bool) -> [FontChoice] {
            LocalFontRules().choices(in: catalog, query: query, monospaceOnly: monospaceOnly)
        }
    }

    func testLoadingListsFamiliesThenClassifiesThem() async {
        let system = StubSystemFonts(installed: [
            "Menlo": FontTraits(monospace: true, symbolic: false), "Arial": FontTraits(monospace: false, symbolic: false),
            "Zapfino": FontTraits(monospace: false, symbolic: true),
        ])
        let library = FontLibrary(rules: Rules(), system: system)
        XCTAssertTrue(library.catalog.isLoading)
        await library.load()
        let catalog = library.catalog
        XCTAssertEqual(catalog.installed, ["Arial", "Menlo", "Zapfino"])
        XCTAssertEqual(catalog.monospace, ["Menlo", "Iosevka", "JetBrains Mono"], "the bundled and custom monospace families are known without asking")
        XCTAssertEqual(catalog.symbolic, ["Zapfino"])
        XCTAssertEqual(catalog.customNames, ["Iosevka"])
        XCTAssertFalse(catalog.drawsOwnName("Zapfino"))
    }

    func testACustomFontOfTheBundledNameReplacesTheBundledOne() async {
        var rules = Rules()
        rules.custom = CustomFonts(families: [CustomFamily(name: "JetBrains Mono", monospace: true)])
        let library = FontLibrary(rules: rules, system: StubSystemFonts())
        await library.load()
        XCTAssertEqual(library.catalog.bundled, [])
        let listed = rules.choices(in: library.catalog, query: "", monospaceOnly: false)
        XCTAssertEqual(listed, [FontChoice(source: .custom, name: "JetBrains Mono")])
    }

    /// A system whose fonts change while the app runs, as when a person installs one.
    private final class ChangingFonts: SystemFonts, @unchecked Sendable {
        private let lock = NSLock()
        private var stub: StubSystemFonts
        private(set) var classified = 0
        /// Run once while a read is classifying: a font installed in the middle of it.
        var during: (@Sendable () -> Void)?
        init(_ names: [String]) { stub = Self.of(names) }
        private static func of(_ names: [String]) -> StubSystemFonts {
            StubSystemFonts(installed: Dictionary(uniqueKeysWithValues: names.map { ($0, FontTraits(monospace: true, symbolic: false)) }))
        }
        func install(_ names: [String]) { lock.withLock { stub = Self.of(names) } }
        func families() -> [String] { lock.withLock { stub.families() } }
        func traits(of families: [String]) -> [String: FontTraits] { let answer = lock.withLock { classified += 1; return stub.traits(of: families) }
            let hook = lock.withLock { defer { during = nil }; return during }
            hook?()
            return answer
        }
        func register(_ files: [URL]) {}
        func styles(of family: String) -> [String] { [] }
        func covers(_ family: String, _ scalars: [Unicode.Scalar]) -> Bool { false }
        func hasLigatures(_ family: String) -> Bool { false }
    }

    /// The first load counts as a read too: the font that arrives during it is listed, with what it is.
    func testAFontInstalledDuringAReadIsReadToo() async {
        let system = ChangingFonts(["Menlo"])
        let library = FontLibrary(rules: Rules(), system: system)
        let told = expectation(description: "the system's word of it arrives during the read")
        system.during = {
            system.install(["Hack", "Menlo"])
            let sent = DispatchSemaphore(value: 0)
            Task { @MainActor in
                await library.refreshInstalled()
                told.fulfill()
                sent.signal()
            }
            sent.wait()
        }
        await library.load()
        await fulfillment(of: [told], timeout: 5)
        XCTAssertEqual(library.catalog.installed, ["Hack", "Menlo"])
        XCTAssertTrue(library.catalog.monospace?.contains("Hack") ?? false)
        XCTAssertFalse(library.isReloading)
    }

    func testReloadListsAFontInstalledSinceAndDropsOneThatIsGone() async {
        let system = ChangingFonts(["Menlo", "Monaco"])
        let library = FontLibrary(rules: Rules(), system: system)
        await library.load()
        system.install(["Hack", "Menlo"])
        await library.load()
        XCTAssertEqual(library.catalog.installed, ["Menlo", "Monaco"], "loading is once")
        await library.reload()
        XCTAssertEqual(library.catalog.installed, ["Hack", "Menlo"])
        XCTAssertTrue(library.catalog.isMonospace("Hack"))
        XCTAssertFalse(library.isReloading)
    }

    func testTheSystemsNoteReadsAgainOnlyWhenTheFamiliesChanged() async {
        let system = ChangingFonts(["Menlo"])
        let library = FontLibrary(rules: Rules(), system: system)
        await library.refreshInstalled()
        XCTAssertTrue(library.catalog.installed.isEmpty, "nothing was listed yet, so nothing is out of date")
        await library.load()
        await library.refreshInstalled()
        XCTAssertEqual(system.classified, 1)
        system.install(["Hack", "Menlo"])
        await library.refreshInstalled()
        XCTAssertEqual(library.catalog.installed, ["Hack", "Menlo"])
    }
}
