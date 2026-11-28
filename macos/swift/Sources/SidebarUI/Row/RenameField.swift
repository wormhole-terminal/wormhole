// A terminal's (or a group's) name as a field in its row or head (`rename.rs`): the whole name selected, ↩ or a click elsewhere keeps what was
// typed, ⎋ keeps the old name, and an empty name goes back to what runs in the terminal.

import AppKit
import DesignSystem
import SwiftUI
import WordsModel

/// What a name field reports: the typed name, or nil to leave the old one.
struct RowRename {
    let finish: @MainActor (String?) -> Void
}

struct RenameField: View {
    let name: String
    /// The field's font; nil is the row's own (body, medium) in the window's theme.
    var font: Font?
    let rename: RowRename
    @State private var text = ""
    @State private var done = false
    /// When the field came up, and whether it has taken the keys back since.
    @State private var shown = Date()
    @State private var reclaimed = false
    @FocusState private var focused: Bool
    @Environment(\.tokens) private var tokens

    /// For how long after the field came up a loss of the keys is a closing menu's doing, not the person's.
    private static let settle = 0.5

    var body: some View {
        TextField("", text: $text)
            .textFieldStyle(.plain)
            .font(font ?? tokens.font(.body).weight(.medium))
            .foregroundStyle(tokens.textPrimary)
            .focused($focused)
            .onSubmit { finish(text) }
            .onKeyPress(.escape) { finish(nil); return .handled }
            // The field editor turns ⎋ into cancelOperation before a key press is offered: this is where it arrives.
            .onExitCommand { finish(nil) }
            .onChange(of: focused) { _, now in if !now { lostKeys() } }
            .onAppear {
                text = name
                shown = Date()
                focused = true
                // The whole name is selected, so typing replaces it.
                FieldEditing.selectAll()
            }
            .accessibilityLabel(Words.text("sidebar-rename-field", fallback: "Name"))
    }

    /// The keys left the field: a click elsewhere keeps what was typed. But the menu whose "Rename…" brought the field up
    /// closes after the field has the keys, and hands them back to what had them before it opened: the field was gone
    /// again before a letter could be typed. Losing them that early, with nothing typed, it takes them back, once.
    private func lostKeys() {
        guard !reclaimed, text == name, Date().timeIntervalSince(shown) < Self.settle else { return finish(text) }
        reclaimed = true
        DispatchQueue.main.async {
            focused = true
            FieldEditing.selectAll()
        }
    }

    /// The field ends once, whichever of ↩, ⎋ and losing the keyboard comes first.
    private func finish(_ typed: String?) {
        guard !done else { return }
        done = true
        rename.finish(typed)
    }
}
