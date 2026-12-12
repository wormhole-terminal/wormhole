// The title row's own menu (a right-click on the row, ⌃↩ on it) changes the setting, as GPUI's does (`title/parts.rs`
// `update_settings`): `title_row`, so every window, Settings' list and the next launch follow. Where a part shown again goes is the core's rule (`Settings::show_title_part`, which Settings' list asks
// too). The window's row changes when the setting comes back to it (`HubSettings.applyTitleRow`), never before.

import PanesModel
import SettingsModel

@MainActor
enum TitleRowSetting {
    /// Shows or hides `part` (its stored name): through the core's rule where there is a core; the same place worked out here
    /// where there is none (a sample's settings), as Settings' list does.
    static func show(_ part: String, _ shown: Bool, backend: any SettingsBackend, host: any SettingsHost) {
        if host.showTitlePart(part, shown: shown) { return }
        guard let named = TitlePart(rawValue: part) else { return }
        var row = TitleRow(stored(backend).compactMap(TitlePart.init(rawValue:)))
        guard row.setShown(named, shown) else { return }
        backend.set("title_row", to: .array(row.parts.map { .string($0.rawValue) }))
    }

    /// The row as it is stored, its parts' names in order.
    static func stored(_ backend: any SettingsBackend) -> [String] {
        backend.values["title_row"]?.array?.compactMap(\.string) ?? TitleRow.default.parts.map(\.rawValue)
    }
}

extension AppController {
    /// The title row's menu of `session`'s window: what it ticks under Zen mode, and what choosing a part or Reset writes.
    func connectTitleRow(of session: WindowSession) {
        let hub = session.hub
        hub.actions.showTitlePart = { [weak self] part, shown in
            if let self { TitleRowSetting.show(part, shown, backend: settingsModel.backend, host: settingsModel.host) }
        }
        // The row put back as it comes: the key at its default, the core's.
        hub.actions.resetTitleRow = { [weak self] in self?.settingsModel.backend.reset(["title_row"]) }
        hub.actions.ownTitleRow = { [weak self] in (self?.settingsModel.backend).map(TitleRowSetting.stored) }
    }
}
