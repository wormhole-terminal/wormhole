// Every single value of a theme, as a list to search: what the settings worked out, and a well or a number to set it by hand.

import DesignSystem
import StudioModel
import SwiftUI

struct FineTune: View {
    @Bindable var document: StudioDocument
    @State private var search = ""
    @State private var changedOnly = false

    var body: some View {
        let changed = document.byHand, marked = Set(changed)
        let groups = document.groups.map { group in (group.name, group.tokens.filter { matches($0, in: group.name, changed: marked) }) }.filter { !$0.1.isEmpty }
        VStack(spacing: 0) {
            HStack {
                TextField(StudioWords.searchColors, text: $search, prompt: Text(StudioWords.searchCount(document.groups.reduce(0) { $0 + $1.tokens.count })))
                    .textFieldStyle(.roundedBorder)
                Toggle(StudioWords.changed, isOn: $changedOnly).toggleStyle(.button).help(StudioWords.changedHint)
            }
            .padding(.horizontal, 20).padding(.bottom, 8)
            List {
                ForEach(groups, id: \.0) { name, tokens in
                    Section(name) { ForEach(tokens, id: \.self) { TokenRow(document: document, token: $0, isChanged: marked.contains($0)) } }
                }
            }
            .scrollContentBackground(.hidden)
            .overlay {
                if groups.isEmpty {
                    if changedOnly, search.isEmpty {
                        ContentUnavailableView(StudioWords.nothingChanged, systemImage: "paintpalette", description: Text(StudioWords.nothingChangedNote))
                    } else {
                        ContentUnavailableView.search(text: search)
                    }
                }
            }
            if !changed.isEmpty { Button(StudioWords.resetAll(changed.count)) { document.reset(changed) }.padding(10) }
        }
    }

    private func matches(_ token: String, in group: String, changed: Set<String>) -> Bool {
        (!changedOnly || changed.contains(token))
            && (search.isEmpty || [token, TokenNames.title(token), group, TokenNames.about(token)].contains { $0.localizedCaseInsensitiveContains(search) })
    }
}

private struct TokenRow: View {
    @Bindable var document: StudioDocument
    let token: String
    let isChanged: Bool

    var body: some View {
        let title = TokenNames.title(token), about = TokenNames.about(token)
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).lineLimit(1)
                if !about.isEmpty { Text(about).font(.caption).foregroundStyle(.secondary).lineLimit(2) }
            }
            Spacer(minLength: 0)
            if let fix = document.contrastFix(for: token) {
                Button(StudioWords.lowContrast, systemImage: "exclamationmark.triangle") { document.set(token, to: fix.expression) }
                    .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.orange).help(StudioWords.lowContrast)
            }
            if isChanged { ResetButton { document.reset([token]) } }
            if let metric = document.tokens.metric(token) {
                Text(StudioWords.points(metric)).monospacedDigit()
                Stepper(title, value: Binding { metric } set: { document.set(token, to: String($0)) }, in: 0...40).labelsHidden()
            } else {
                ColorPicker(title, selection: color, supportsOpacity: true).labelsHidden()
            }
        }
        .help(token)
    }

    private var color: Binding<Color> {
        let shown = document.tokens.colorValue(of: token) ?? ThemeTokens.missing
        return Binding { shown.color } set: { picked in
            if let new = RGBA(picked)?.hex, new != shown.hex { document.set(token, to: new) }
        }
    }
}
