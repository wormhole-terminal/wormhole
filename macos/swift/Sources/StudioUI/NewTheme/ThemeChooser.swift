// The themes a new one can start from, as cards to search: the person's own first, then the app's, dark and light.

import DesignSystem
import StudioModel
import SwiftUI

/// A theme to start from, resolved for its card.
struct StartingTheme: Identifiable {
    let choice: ThemeChoice
    let theme: Theme
    let isOwn: Bool
    var id: String { choice.value }
    /// What a copy is called after: the family, not one of its versions.
    var family: String { theme.family?.name ?? choice.name }

    static let preferred = "Wormhole Dark"  // text: a bundled theme's name, which selects it
    /// The ones most people look for come first.
    static let known = [preferred, "Tokyo Night", "Dracula", "Nord", "Catppuccin Mocha", "Gruvbox Dark", "One Dark", "GitHub Dark", "Wormhole Light", "GitHub Light", "Catppuccin Latte"]  // text: bundled themes' names
}

struct ThemeChooser: View {
    let themes: [StartingTheme]
    @Binding var picked: StartingTheme.ID
    @State private var search = ""

    var body: some View {
        let shown = themes.filter { search.isEmpty || $0.choice.name.localizedCaseInsensitiveContains(search) }
        VStack(alignment: .leading, spacing: 12) {
            Text(StudioWords.copyNote).foregroundStyle(.secondary)
            TextField(StudioWords.searchThemes, text: $search, prompt: Text(StudioWords.searchThemes)).textFieldStyle(.roundedBorder)
            ScrollView {
                section(StudioWords.yourThemes, shown.filter(\.isOwn))
                section(StudioWords.dark, shown.filter { !$0.isOwn && $0.theme.appearance == .dark })
                section(StudioWords.light, shown.filter { !$0.isOwn && $0.theme.appearance == .light })
            }
            .overlay { if shown.isEmpty { ContentUnavailableView.search(text: search) } }
        }
    }

    @ViewBuilder private func section(_ title: String, _ themes: [StartingTheme]) -> some View {
        if !themes.isEmpty {
            Text(title).font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                ForEach(themes) { theme in
                    Button { picked = theme.id } label: { ThemeCard(name: theme.choice.name, theme: theme.theme, picked: theme.id == picked) }.buttonStyle(.plain)
                }
            }
            .padding(2)
        }
    }
}
