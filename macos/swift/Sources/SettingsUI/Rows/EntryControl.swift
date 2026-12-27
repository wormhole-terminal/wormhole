// The control of one row, drawn from its `ControlSpec` and the model's values: stateless pieces wired to
// `model.set`. This is the one place that knows which key a control reads and writes.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct EntryControl: View {
    let model: SettingsModel
    let entry: SettingsSchema.Entry

    private var key: String { entry.keys.first ?? "" }

    var body: some View {
        switch entry.control {
        case .toggle:
            SettingToggle(label: entry.label, isOn: model.value(key).bool ?? false) { model.set(key, .bool($0)) }
                .disabled(RowCaptions.inactiveReason(entry, model) != nil)
        case .segmented(let options, let fallback, _):
            OptionPicker(options: options, selected: current(fallback), label: entry.label, segmented: true) { model.set(key, $0) }
        case .select(let options, let fallback):
            OptionPicker(options: options, selected: current(fallback), label: entry.label, unknown: { RowCaptions.handWritten(key, $0) }) { model.set(key, $0) }
        case .dynamicSelect(.openIn): OpenInControl(model: model, key: key, label: entry.label)
        case .dynamicSelect(let source):
            OptionPicker(options: model.host.options(for: source), selected: model.value(key), label: entry.label) {
                model.set(key, $0)
            }
        case .stepper(let spec):
            NumberStepper(model: model, key: key, label: entry.label, spec: spec)
        case .slider(let spec):
            SettingSlider(spec: spec, value: model.value(key).number ?? spec.min, label: entry.label, offWhenOpaque: entry.id == "opacity") {
                model.set(key, .number($0))
            }
        case .checkboxes(let items):
            HStack(spacing: Space._4) {
                ForEach(items, id: \.key) { item in
                    SettingToggle(label: item.label, isOn: model.value(item.key).bool ?? false, isCheckbox: true) { model.set(item.key, .bool($0)) }
                }
            }
            .disabled(RowCaptions.inactiveReason(entry, model) != nil)
        case .font(let slot): FontControl(model: model, entry: entry, slot: slot)
        case .partsList(let parts): PartsList(model: model, key: key, parts: parts)
        case .recorder:
            ShortcutRecorder(spec: model.value(key).string ?? "", label: entry.label, problem: shortcutProblem(), check: { model.shortcuts?.check(key: key, spec: $0) }, onRecording: { model.onRecording?($0) }) {
                model.set(key, .string($0))
            }
        case .colorToggle: PrimaryColorControl(model: model, entry: entry)
        case .link(let section, let label): LinkButton(title: label, goes: true) { model.show(section) }
        case .action(.makeDefaultTerminal, let label, let icon): defaultTerminal(label, icon)
        case .action(.resetAll, let label, let icon): ResetAllButton(model: model, label: label, icon: icon)
        case .action(.resetTips, let label, let icon):
            let none = model.host.dismissedTips == 0
            ActionButton(title: label, symbol: icon, frameId: "reset-tips") { model.host.perform(.resetTips) }.disabled(none)
                .help(none
                    ? Words.text("settings-advanced-no-tip-was-closed-for-good", fallback: "No tip was closed for good")
                    : Words.text("settings-advanced-they-show-again-where-they-belong", fallback: "They show again where they belong"))
        case .action(let action, let label, let icon):
            ActionButton(title: label, symbol: icon) { model.host.perform(action) }
        case .info(let name): InfoValue(name: name)
        case .toggleStepper(let stepKey, let steps): CommandDoneControl(model: model, entry: entry, stepKey: stepKey, steps: steps)
        case .panel(let name): PanelControl(model: model, entry: entry, name: name)
        case .themeCards, .preview: EmptyView()
        }
    }

    /// Make default, or that Wormhole already is (disabled, as GPUI's); disabled too where this build cannot be.
    private func defaultTerminal(_ label: String, _ icon: String) -> some View {
        let state = model.host.isDefaultTerminal()
        return ActionButton(
            title: state == true ? Words.text("settings-terminal-wormhole-is-the-default", fallback: "Wormhole is the default") : label,
            symbol: state == true ? Icon.check.rawValue : icon
        ) { model.host.perform(.makeDefaultTerminal) }
        .disabled(state != false)
        .help(state == true
            ? Words.text("settings-terminal-to-change-it-pick-another-app", fallback: "To change it, pick another app for a .command file in Finder's Get Info")
            : state == false
                ? Words.text("settings-terminal-instead-of-terminal", fallback: "Instead of Terminal")
                : Words.text("settings-terminal-default-only-app", fallback: "Only Wormhole.app can be the default terminal"))
    }

    /// Why the global hotkey set now does not work (`hotkey_problem`): macOS, the app or the shell has the keys (set by hand in
    /// config.json: the recorder refuses them), or the system did not register it. The jump key has none.
    private func shortcutProblem() -> String? { Self.shortcutProblem(key: key, model: model) }

    /// The same, for the control folder's `settings-page`.
    static func shortcutProblem(key: String, model: SettingsModel) -> String? {
        let spec = model.value(key).string ?? ""
        guard key == "hotkey", !spec.isEmpty else { return nil }
        if case .refused(let reason)? = model.shortcuts?.check(key: key, spec: spec) { return reason }
        return model.hotkeyError?()
    }

    /// The stored value, or what the row shows while the file says nothing.
    private func current(_ fallback: JSONValue?) -> JSONValue {
        let value = model.value(key)
        return value == .null ? (fallback ?? .null) : value
    }
}
