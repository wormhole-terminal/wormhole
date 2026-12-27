// What the palette can list for the window as it is now. Actions are the core's keymap as `KeymapLists` gives it for
// this window (its words, order, groups and keys), settings and commits come from the sources the window hands in, and
// terminals and the folders they are in are results of their own.

import Foundation
import WordsModel
import WorkspaceModel

/// A setting the settings index found (or a recent one): where it is, what it is now.
public struct PaletteSetting: Sendable, Equatable {
    public var id: String
    /// The config key the row sets: what ⌘C copies.
    public var key: String
    public var label: String
    public var section: String
    /// An SF Symbol's name: the section's icon.
    public var icon: String
    /// Its value in the words of its row ("On", "80 %"); nil says nothing.
    public var value: String?
    /// The index's own match (it also reads keywords and descriptions); nil for a recent one, which nothing found.
    public var match: Match?

    public init(id: String, key: String, label: String, section: String, icon: String, value: String?, match: Match? = nil) {
        (self.id, self.key, self.label, self.section, self.icon, self.value, self.match) = (id, key, label, section, icon, value, match)
    }
}

/// A commit of the selected terminal's branch.
public struct PaletteCommit: Sendable, Equatable {
    public var sha: String
    public var short: String
    public var subject: String
    public var author: String

    public init(sha: String, short: String, subject: String, author: String) {
        (self.sha, self.short, self.subject, self.author) = (sha, short, subject, author)
    }
}

public enum CommandCatalog {
    public static func commands(
        for state: WorkspaceState, actions: ActionList = ActionList(), settings: [PaletteSetting] = [],
        commits: [PaletteCommit] = [], terminals: [PaletteTerminal] = [],
        shells: [PaletteShell] = [], now: Date = Date(), scope: PaletteScope = .all
    ) -> [Command] {
        switch scope {
        case .actions: return self.actions(actions, for: state) + shells.map(command)
        case .settings: return settings.map(command)
        case .commits: return commits.map(command)
        case .all, .terminals, .folders: break
        }
        let listed = terminals.isEmpty ? state.all.enumerated().map { PaletteTerminal($1, number: $0 < 9 ? $0 + 1 : nil) } : terminals
        if scope == .terminals { return self.terminals(listed, now: now) }
        if scope == .folders { return folders(of: listed) }
        // The Actions group in core's order: the table's, then the shells'.
        return self.actions(actions, for: state) + shells.map(command)
            + settings.map(command) + commits.map(command) + self.terminals(listed, now: now)
            + folders(of: listed)
    }

    /// A terminal with another shell: named like New terminal, found by what it runs too.
    private static func command(_ shell: PaletteShell) -> Command {
        var command = Command(
            id: "shell-\(shell.key)", title: Words.text("palette-new-terminal-with", ["shell": .text(shell.name)], fallback: "New terminal: \(shell.name)"), detail: shell.commandLine, lead: .symbol("plus"),
            target: .newTerminalWith(shell.key), searchText: [shell.commandLine], section: .terminal)
        command.detailIsCode = true
        return command
    }

    static func actions(_ list: ActionList, for state: WorkspaceState) -> [Command] {
        let selected = state.all.first { $0.id == state.selected }
        return list.rows.map { row in
            Command(
                id: "action-\(row.id)", title: row.label, detail: detail(of: row.id, selected: selected),
                lead: .symbol(ActionIcon.symbol(row.id)), shortcut: row.key, appAction: row.id, section: row.section)
        }
    }

    /// The line after an action's name, where the window knows more (core's palette view): where a new terminal opens,
    /// how many files changed.
    private static func detail(of action: String, selected: TerminalSummary?) -> String? {
        switch action {
        case "newTerminal": selected?.folder.map { Words.text("palette-detail-new-terminal-in", ["folder": .text($0)], fallback: "in \($0)") }
        case "openFolder": Words.text("palette-detail-open-folder", fallback: "start a terminal in another folder")
        case "showChanges":
            selected.flatMap {
                $0.repo == nil
                    ? nil
                    : Words.text(
                        "palette-detail-files-changed", ["count": .whole($0.changeCount)],
                        fallback: "\($0.changeCount) file\($0.changeCount == 1 ? "" : "s") changed")
            }
        default: nil
        }
    }

    private static func command(_ setting: PaletteSetting) -> Command {
        Command(
            id: "setting-\(setting.id)", title: setting.label, detail: Words.text("palette-detail-setting", ["section": .text(setting.section)], fallback: "Settings › \(setting.section)"), group: .settings,
            lead: .symbol(setting.icon), trailing: setting.value, target: .setting(setting.id), match: setting.match)
    }

    private static func command(_ commit: PaletteCommit) -> Command {
        var command = Command(
            id: "commit-\(commit.sha)", title: commit.subject, group: .commits, lead: .symbol("smallcircle.filled.circle"),
            trailing: commit.short, target: .commit(commit.sha), searchText: [commit.short, commit.author])
        command.trailingIsCode = true
        return command
    }

    private static func terminals(_ listed: [PaletteTerminal], now: Date) -> [Command] {
        listed.map { item in
            Command(
                id: "terminal-\(item.id)", title: item.name, detail: item.detail(scoped: false, now: now),
                scopedDetail: item.detail(scoped: true, now: now), second: item.question, group: .terminals,
                lead: .status(item.activity, told: item.told), shortcut: item.number.map { Shortcut(.command, String($0)) },
                target: .terminal(item.id), isStrong: true,
                searchText: [item.folder, item.branch, item.command, item.who, item.message].compactMap { $0 })
        }
    }

    /// The folders terminals are in, with how many each holds. A folder that is a program, not a path, is not one.
    private static func folders(of listed: [PaletteTerminal]) -> [Command] {
        var order: [String] = []
        var counts: [String: Int] = [:]
        for item in listed {
            guard let path = item.path, path.hasPrefix("~") || path.hasPrefix("/") else { continue }
            if counts[path] == nil { order.append(path) }
            counts[path, default: 0] += 1
        }
        return order.map { path in
            let name = path.split(separator: "/").last.map(String.init) ?? path
            let parent = path.split(separator: "/").dropLast().joined(separator: "/")
            let count = counts[path, default: 0]
            let origin = parent.isEmpty ? nil : (path.hasPrefix("/") ? "/" : "") + parent
            return Command(
                id: "folder-\(path)", title: name,
                detail: [origin, Words.text("palette-detail-terminals", ["count": .whole(count)], fallback: "\(count) terminal\(count == 1 ? "" : "s")")].compactMap { $0 }.joined(separator: " · "),
                group: .folders, lead: .symbol("folder"), target: .folder(path))
        }
    }
}
