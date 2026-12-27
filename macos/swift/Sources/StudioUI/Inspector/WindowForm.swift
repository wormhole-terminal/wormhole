// How the person's windows look, as Settings has it and with Settings' own words: kept with every theme and no part of a
// theme's file. The preview is drawn with the same look, so it follows as the app's windows do.

import DesignSystem
import SettingsModel
import StudioModel
import SwiftUI

struct WindowForm: View {
    let settings: SettingsModel

    private static let groups: [(title: @MainActor () -> String, entries: [String])] = [
        ({ StudioWords.windowBackground }, ["opacity", "blur", "liquid-glass", "one-background"]),
        ({ StudioWords.windowSidebar }, ["density", "cards", "fade-group-colors", "show-group-folders"]),
        ({ StudioWords.windowTerminal }, ["font-terminal", "line-height", "font-ligatures", "minimap"]),
        ({ StudioWords.windowMore }, ["borders", "status-bar"]),
    ]

    var body: some View {
        Form {
            ForEach(Self.groups, id: \.entries) { group in
                Section(group.title()) {
                    ForEach(group.entries.compactMap { settings.schema.entry($0)?.entry }) { SettingControl(entry: $0, settings: settings) }
                }
            }
            Section {} footer: { Text(StudioWords.windowNote).font(.caption).foregroundStyle(.secondary) }
        }
        .formStyle(.grouped)
    }
}

/// One of Settings' rows as the inspector's native control: its name and its value, the description on the pointer.
private struct SettingControl: View {
    let entry: SettingsSchema.Entry
    let settings: SettingsModel
    @State private var paced = Paced<Double>()
    private var key: String { entry.keys[0] }

    var body: some View {
        control.help(entry.description)
    }

    @ViewBuilder private var control: some View {
        switch entry.control {
        case .toggle:
            // Blur shows only through a window that lets something through.
            Toggle(entry.label, isOn: Binding { settings.value(key).bool == true } set: { settings.set(key, .bool($0)) })
                .disabled(key == "blur" && settings.value("opacity").number == 1)
        case .segmented(let options, _, _):
            Picker(entry.label, selection: Binding { settings.value(key) } set: { settings.set(key, $0) }) {
                ForEach(options) { Text($0.label).tag($0.value) }
            }
        case .slider(let spec):
            let value = paced.held ?? settings.value(key).number ?? spec.max
            VStack(alignment: .leading, spacing: 4) {
                LabeledContent(entry.label) { Text(spec.format(value)).monospacedDigit() }
                Slider(value: Binding { value } set: { raw in
                    let snapped = spec.min + ((raw - spec.min) / spec.step).rounded() * spec.step
                    if abs(snapped - value) > spec.step / 2 { paced.offer(snapped) { settings.set(key, .number($0)) } }
                }, in: spec.min...spec.max) { Text(entry.label) }.labelsHidden()
            }
        case .font(let slot):
            let key = entry.keys[1], size = settings.value(key).number ?? slot.min
            LabeledContent(StudioWords.textSize) {
                Text(StudioWords.points(size)).monospacedDigit()
                Stepper(StudioWords.textSize, value: Binding { size } set: { settings.set(key, .number($0)) }, in: slot.min...slot.max).labelsHidden()
            }
        default: EmptyView()
        }
    }
}
