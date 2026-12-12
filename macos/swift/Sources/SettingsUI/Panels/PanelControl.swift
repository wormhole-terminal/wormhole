// The control of a row panel (`ControlSpec.isRowPanel`): the start folder, the environment, the git identity and the
// agents' logins as fields, a status line for the rest.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct PanelControl: View {
    let model: SettingsModel
    let entry: SettingsSchema.Entry
    let name: String
    @Environment(\.tokens) private var tokens

    var body: some View {
        switch name {
        case "profile-start", "profile-env", "profile-git", "profile-logins": ProfileControl(draft: model.profile, name: name)
        case "cliTool": CommandLineControl(model: model)
        case "agent-mcp": McpControl(command: model.host.panelRecords().mcpCommand)
        // Who may drive Wormhole from outside: nothing beyond listing, a question the first time, or everything while it runs.
        case "agentAccess":
            OptionPicker(
                options: [("off", SettingsText.accessOff), ("ask", SettingsText.accessAsk), ("open", SettingsText.accessOpen)]
                    .map { SettingOption(value: .string($0.0), label: $0.1) },
                selected: model.value("agent_access") == .null ? .string("ask") : model.value("agent_access"), label: entry.label,
                segmented: true
            ) { model.set("agent_access", $0) }
        case "notify-permission", "notify-test": NotifyControl(model: model, name: name)
        default: Text(SettingsText.notBuilt).textRole(.label).foregroundStyle(tokens.textFaint)
        }
    }
}
