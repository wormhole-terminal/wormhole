// The way in: a new theme from two colours, or a copy of a theme there is. Either gets a name of its own.

import DesignSystem
import StudioModel
import SwiftUI

public enum NewThemeStart: CaseIterable, Identifiable, Sendable {
    case scratch, theme
    public var id: Self { self }
}

struct NewThemeSheet: View {
    let session: StudioSession
    @State var start: NewThemeStart
    @State private var name = ""
    @State private var pair = StarterColors.first(.dark)
    @State private var picked = StartingTheme.preferred
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(StudioWords.newTheme).font(.title2.bold())
            Picker(StudioWords.newTheme, selection: $start) { ForEach(NewThemeStart.allCases) { Text(StudioWords.start($0)).tag($0) } }
                .pickerStyle(.segmented).labelsHidden()
            Group {
                switch start {
                case .scratch: StarterColors(pair: $pair)
                case .theme: ThemeChooser(themes: session.startingThemes, picked: $picked)
                }
            }
            .frame(height: 350, alignment: .top)
            HStack {
                Text(StudioWords.nameField)
                TextField(StudioWords.nameField, text: $name, prompt: Text(suggested)).textFieldStyle(.roundedBorder)
                Button(StudioWords.cancel, role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Button(StudioWords.create) { create() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 600)
    }

    private var theme: StartingTheme? { session.startingThemes.first { $0.id == picked } }

    private var suggested: String {
        session.freeName(start == .theme ? theme.map { StudioNames.copy(of: $0.family) } ?? StudioWords.myTheme : StudioWords.myTheme)
    }

    private func create() {
        let typed = name.trimmingCharacters(in: .whitespaces)
        let name = typed.isEmpty ? suggested : typed
        dismiss()
        Task {
            switch (start, theme) {
            case (.theme, let theme?): await session.newFrom(theme.choice, name: name)
            default: await session.openNew(background: pair.background, accent: pair.accent, name: name)
            }
        }
    }
}
