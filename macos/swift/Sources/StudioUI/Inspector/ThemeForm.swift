// The few settings a theme is made of.

import DesignSystem
import StudioModel
import SwiftUI

struct ThemeForm: View {
    @Bindable var session: StudioSession
    private var document: StudioDocument { session.document }

    var body: some View {
        Form {
            Section {
                NameField(session: session)
                LabeledContent(StudioWords.basedOn, value: document.origin ?? StudioWords.fromNothing)
            }
            Section(StudioWords.colors) {
                color(.background, \.background, shown: terminal.background)
                color(.accent, \.accent, shown: document.tokens.rgba(named: "primary"))
                color(.text, \.text, shown: terminal.foreground)
                color(.branch, \.branch, shown: document.tokens.rgba(named: "git.branch"))
            }
            Section(StudioWords.terminalColors) {
                Picker(StudioNames.setting(.style), selection: value(.style, \.style)) {
                    ForEach(PaletteStyle.allCases) { Text(StudioWords.style($0)).tag($0) }
                }
                swatches
                WordSlider(StudioNames.setting(.contrast), value(.contrast, \.contrast), StudioWords.soft, StudioWords.strong)
                WordSlider(StudioNames.setting(.vividness), value(.vividness, \.vividness), StudioWords.muted, StudioWords.vivid)
            }
            Section(StudioWords.shape) {
                WordSlider(StudioNames.setting(.corners), value(.corners, \.corners), in: 0...2, StudioWords.square, StudioWords.round, rest: 1)
                Picker(StudioNames.setting(.border), selection: lines) {
                    ForEach(lineWidths, id: \.self) { Text(StudioWords.lines($0)).tag($0) }
                }
            }
            Section {
                LabeledContent(StudioWords.everyColor) { Button(StudioWords.openFineTune) { session.tab = .fine } }
            } footer: {
                Text(document.follows ? StudioWords.followsNote : StudioWords.workedOutNote).font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var terminal: DesignSystem.TerminalPalette { document.tokens.terminal }

    private func value<Value>(_ setting: ThemeSetting, _ key: WritableKeyPath<RecipeSettings, Value>) -> Binding<Value> {
        Binding { document.settings[keyPath: key] } set: { new in document.change(setting) { $0[keyPath: key] = new } }
    }

    private var lines: Binding<Double> {
        Binding { document.tokens.metrics.borderWidth } set: { new in document.change(.border) { $0.border = new } }
    }

    /// The three, and the theme's own width when it is none of them.
    private var lineWidths: [Double] { Set([0, 1, 2, document.tokens.metrics.borderWidth]).sorted() }

    private func color(_ setting: ThemeSetting, _ key: WritableKeyPath<RecipeSettings, RGB?>, shown: RGBA?) -> some View {
        let shown = shown.map { RGB($0) } ?? .black, title = StudioNames.setting(setting)
        // A theme made from scratch was nothing before its two colours: there is nothing to go back to.
        let resets = document.settings[keyPath: key] != nil && !(document.isFromScratch && [.background, .accent].contains(setting))
        return HStack {
            Text(title)
            Spacer()
            if resets { ResetButton { document.change(setting) { $0[keyPath: key] = nil } } }
            ColorPicker(
                title,
                selection: Binding { shown.color } set: { picked in
                    guard let new = RGBA(picked).map({ RGB($0) }), new.hex != shown.hex else { return }
                    document.change(setting) { $0[keyPath: key] = new }
                }, supportsOpacity: false
            ).labelsHidden()
        }
    }

    private var swatches: some View {
        Grid(horizontalSpacing: 4, verticalSpacing: 4) {
            ForEach([0, 8], id: \.self) { row in
                GridRow {
                    ForEach(row..<row + 8, id: \.self) { slot in
                        RoundedRectangle(cornerRadius: 4).fill(terminal.ansi[slot].color).frame(height: 18)
                            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(.separator) }
                    }
                }
            }
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(StudioWords.sixteen)
    }
}

/// The theme's name, taken when Return is pressed or the field is left. Save puts the keyboard here for a theme without one.
private struct NameField: View {
    @Bindable var session: StudioSession
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        TextField(StudioWords.nameField, text: $text)
            .focused($focused)
            .onAppear { text = session.document.name; focused = session.renaming }
            .onDisappear { session.leaveName() }
            .onChange(of: text) { _, text in session.typedName = text }
            .onChange(of: session.document.name) { _, name in text = name }
            .onChange(of: session.renaming) { _, renaming in if renaming { focused = true } }
            .onChange(of: focused) { _, focused in if !focused { leave() } }
            .onSubmit { Task { await session.finishRenaming(text) } }
    }

    private func leave() {
        session.leaveName()
        text = session.document.name
    }
}
