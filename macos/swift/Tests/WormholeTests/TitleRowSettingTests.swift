import Foundation
import SettingsModel
import Testing

@testable import Wormhole

/// The title row's menu writes `title_row` in the settings (`title/parts.rs` `update_settings`).
@MainActor
struct TitleRowSettingTests {
    /// A host with the core behind it, as `RustSettingsHost` is: `show_title_part` writes through the handle it shares with
    /// the backend (here: that backend), and says whether the list changed. Only hiding is needed here.
    @MainActor final class CoreHost: SettingsHost {
        let backend: MockSettingsBackend
        private(set) var asked: [String] = []

        init(_ backend: MockSettingsBackend) { self.backend = backend }

        func options(for source: OptionSource) -> [SettingOption] { [] }
        func perform(_ action: SettingsAction) {}
        func panelRecords() -> PanelRecords { .sample }

        func showTitlePart(_ part: String, shown: Bool) -> Bool {
            asked.append(part)
            let row = TitleRowSetting.stored(backend)
            guard !shown, row.contains(part) else { return false }
            backend.set("title_row", to: .array(row.filter { $0 != part }.map(JSONValue.string)))
            return true
        }
    }

    @Test func aPartChosenInTheMenuGoesThroughTheCoresRule() {
        let backend = MockSettingsBackend()
        let host = CoreHost(backend)
        TitleRowSetting.show("ports", false, backend: backend, host: host)
        #expect(!TitleRowSetting.stored(backend).contains("ports"))
        #expect(host.asked == ["ports"])
        #expect(backend.writes == ["title_row"], "written once, by the core's rule and not again here")
    }

    @Test func withoutTheCoreThePartsPlaceIsWorkedOutAndWritten() {
        let backend = MockSettingsBackend()
        let host = MockSettingsHost()
        TitleRowSetting.show("ports", false, backend: backend, host: host)
        #expect(!TitleRowSetting.stored(backend).contains("ports"))
        // Shown again, it goes back where it is by default: after the agent's gauge.
        TitleRowSetting.show("ports", true, backend: backend, host: host)
        let row = TitleRowSetting.stored(backend)
        #expect(row.firstIndex(of: "ports") == row.firstIndex(of: "agent_gauge").map { $0 + 1 })
        #expect(backend.writes == ["title_row", "title_row"])
    }
}
