// The palette's own keys, which the field hands over first (F-70): ↑↓ stop at the ends, Tab and ⇧Tab walk the scope
// row, ↩ runs, Esc clears, then goes back to everything, then closes, ⌫ in an empty narrowed field goes back to
// all and ⌘⌫ closes the selected terminal.

import PaletteModel
import SwiftUI
import WorkspaceModel

extension PaletteView {
    func handle(_ key: FieldKey, rows: [PaletteRow]) -> Bool {
        let selection = PaletteSelection.current(chosen: chosen, in: rows)
        let selected = rows.first { $0.id == selection }?.result?.command
        switch key {
        case .escape:
            if !text.isEmpty { text = "" } else if scope != .all { setScope(.all) } else { dismiss() }
        case .backspaceWhenEmpty:
            guard scope != .all else { return false }
            setScope(.all)
        case .up: chosen = PaletteSelection.step(-1, from: chosen, in: rows)
        case .down: chosen = PaletteSelection.step(1, from: chosen, in: rows)
        case .tab(let forward): setScope(scope.step(forward: forward))
        case .enter:
            if let selected { run(selected) }
        case .commandCopy:
            guard let selected, case .setting(let id)? = selected.target else { return false }
            sources.copySettingKey(id)
        case .commandEnter:
            guard let selected else { return false }
            openInNewWindow(selected)
        case .commandDelete:
            guard let selected, selected.group == .terminals, case .terminal(let id)? = selected.target else { return false }
            dismiss()
            sources.closeTerminal(id)
        }
        return true
    }

    func setScope(_ new: PaletteScope) {
        scope = new
        chosen = nil
    }

    /// A prefix typed into an unnarrowed palette narrows it and leaves the field.
    func typed(_ input: String) {
        chosen = nil
        defer { findSettings() }
        guard scope == .all else { return }
        let (found, rest) = PaletteScope.parse(input)
        guard found != .all else { return }
        scope = found
        text = rest
    }

    /// The settings the query finds, once per query or scope change.
    func findSettings() {
        let searching = scope == .all || scope == .settings
        hits = searching && !text.trimmingCharacters(in: .whitespaces).isEmpty ? sources.settings(text) : []
    }

    /// ⌘↩: a new window where the result is. A setting, an action and a shell are not places:
    /// they run as ↩ does (core `run_in_new_window`).
    func openInNewWindow(_ command: Command) {
        switch command.target {
        case .terminal?, .folder?, .commit?:
            RecentStore.shared.remember(command)
            dismiss()
            if let target = command.target { sources.openInNewWindow(target) }
        default: run(command)
        }
    }

    /// Dismiss first so an action can present another panel or change the frontmost window.
    func run(_ command: Command) {
        RecentStore.shared.remember(command)
        dismiss()
        if let id = command.appAction { sources.perform(id) }
        else if let target = command.target { sources.reveal(target) }
        else if let action = command.action { send(action) }
    }
}
