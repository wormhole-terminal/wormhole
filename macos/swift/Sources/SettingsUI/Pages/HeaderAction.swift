// What sits at the right of a page's title (`header_action`): Coding agents' Rescan PATH, Import's Scan again and Fonts' Reload.
// They ask the host, which refreshes the page's records.

import DesignSystem
import FontPickerModel
import SettingsModel
import SwiftUI

struct HeaderAction: View {
    let model: SettingsModel
    let section: String
    @Environment(\.fontLibrary) private var fonts

    var body: some View {
        switch section {
        case "agents": button(SettingsText.rescanPath, Icon.refresh.rawValue, .rescanAgents)
        case "fonts": reloadFonts
        case "import": ActionButton(title: SettingsText.scanAgain, symbol: Icon.refresh.rawValue, frameId: "header.scan-again") { model.importDraft.reset(); model.host.perform(.scanImports) }
        case "extensions":
            if let probes = model.probesModel {
                IconButton(symbol: Icon.refresh.rawValue, label: ExtensionsText.refresh) { Task { await probes.refresh() } }
            }
        default: EmptyView()
        }
    }

    /// The installed families and the fonts folder, read again: for a font that was only just installed.
    @ViewBuilder private var reloadFonts: some View {
        if let fonts {
            ActionButton(title: SettingsText.reloadFonts, symbol: Icon.refresh.rawValue, isSpinning: fonts.isReloading, frameId: "header.fonts") {
                model.host.perform(.reloadFonts)
                Task { await fonts.reload() }
            }
            .disabled(fonts.isReloading)
        }
    }

    private func button(_ title: String, _ symbol: String, _ action: SettingsAction) -> some View {
        ActionButton(title: title, symbol: symbol, frameId: "header.\(section)") { model.host.perform(action) }
    }
}
