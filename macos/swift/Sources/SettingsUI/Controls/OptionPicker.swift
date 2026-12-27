// The schema's choices as the system's pop-up button (many) or segmented control (a few, `segmented`). A value the list
// lacks (a hand-written one) is shown as written rather than as an empty pop-up.

import DesignSystem
import SettingsModel
import SwiftUI

struct OptionPicker: View {
    let options: [SettingOption]
    let selected: JSONValue
    let label: String
    var segmented = false
    var width: CGFloat = SettingsMetric.controlWidth
    /// What a value the list lacks is called (a number written by hand); nil shows it as written.
    var unknown: ((JSONValue) -> String?)?
    let onSelect: (JSONValue) -> Void

    var body: some View {
        let known = options.contains { $0.value == selected } || selected == .null
        let shown = known ? options : options + [SettingOption(value: selected, label: unknown?(selected) ?? selected.string ?? "")]
        if !segmented, shown.contains(where: { $0.detail != nil }) {
            SubtitledPicker(options: shown, selected: selected, label: label, width: width, onSelect: onSelect).marked("select")
        } else {
            plain(shown)
        }
    }

    /// Longer words than these make segments that push the row's own name aside: a pop-up button shows them.
    private static let segmentedLetters = 32

    private func plain(_ shown: [SettingOption]) -> some View {
        let segmented = segmented && shown.map(\.label.count).reduce(0, +) <= Self.segmentedLetters
        let picker = Picker(label, selection: Binding(get: { selected }, set: onSelect)) {
            ForEach(shown) { option in
                if segmented, let icon = option.icon { Label(option.label, systemImage: icon).tag(option.value) } else { Text(option.label).tag(option.value) }
            }
        }
        .labelsHidden()
        return Group {
            if segmented { picker.pickerStyle(.segmented).fixedSize().marked("segmented") } else { picker.pickerStyle(.menu).frame(maxWidth: width, alignment: .trailing).marked("select") }
        }
    }
}
