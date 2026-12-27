// text-file: a test driver's replies on the control folder, not interface text
// The `studio-*` commands over the open Studio's session and document (the model a click reaches). The settings:
// `studio-setting <background|accent|text|branch|style|contrast|vividness|corners|border> <value>`, `studio-tab
// theme|window|fine`. Fine-Tune: `studio-select <token>`, then `studio-set <value>` or `studio-reset`. The theme:
// `studio-save [name]`, `studio-rename <name>`, `studio-undo`, `studio-redo`, `studio-revert`, `studio-appearance light|dark`,
// `studio-add-appearance [light|dark]`, `studio-update-from [apply|cancel]`, `studio-versions [select <n>|restore [<n>]|close]`,
// `studio-use`, `studio-menu [save|duplicate|json]`, `studio-theme-menu`, `studio-open own:<stem>|builtin:<name>|from:<name>|new`.
// The window: `studio-new-sheet [scratch|theme]` (nothing: closed), `studio-backdrop <name>`, `studio-resize <w> <h>`,
// `studio-shot <name>` (the sheet, while one is up). `state` ends with the Studio's own line (`studioStateLine`).
//
// What may ask a question (saving over a file, opening another theme over unsaved edits) runs beside the batch and replies
// when it is done: the question is held for `question confirm|cancel`, which must be able to run meanwhile.

import AppKit
import DesignSystem
import StudioModel
import StudioUI

extension AppController {
    func runStudioFamily(command: String, argument: String) async -> Bool {
        guard command.hasPrefix("studio-"), command != "studio-do", command != "studio-out" else { return false }
        guard let session = studio.session else { reply("error: the Studio is not open (`studio`)"); return true }
        let document = session.document
        let words = argument.split(separator: " ").map(String.init)
        var said = ""
        switch command {
        case "studio-select": studio.drivenToken = words.first
        case "studio-set", "studio-reset":
            guard let token = studio.drivenToken else { reply("error: no token is selected (studio-select <token>)"); return true }
            let ok = command == "studio-set" ? document.set(token, to: argument) : document.reset([token])
            said = " ok=\(ok) field=\(document.problem ?? "-")"
        case "studio-setting":
            guard let setting = words.first.flatMap(ThemeSetting.init(rawValue:)), let value = words.dropFirst().first else {
                reply("error: studio-setting \(ThemeSetting.allCases.map(\.rawValue).joined(separator: "|")) <value>")
                return true
            }
            document.change(setting) { Self.put(value, in: setting, of: &$0) }
        case "studio-tab": session.tab = StudioTab(rawValue: argument) ?? .theme
        case "studio-backdrop": studio.stage?.backdrop = Backdrop(rawValue: argument) ?? .grey
        case "studio-new-sheet": session.making = ["scratch": NewThemeStart.scratch, "theme": .theme][argument]
        case "studio-rename": document.rename(argument)
        case "studio-undo": document.undo()
        case "studio-redo": document.redo()
        case "studio-revert": document.revertToSaved()
        case "studio-appearance": document.show(argument == "light" ? .light : .dark)
        case "studio-add-appearance":
            // The one the theme lacks, unless one is named.
            guard let wanted = ["light": ThemeAppearance.light, "dark": .dark][argument] ?? document.missingAppearance else {
                reply("error: the theme has both appearances")
                return true
            }
            document.addAppearance(wanted)
        case "studio-update-from":
            if argument == "cancel" { session.showsUpdate = false } else { session.askUpdate() }
            if argument == "apply" { session.applyUpdate() }
            said = " sheet=\(session.showsUpdate) update=\(document.update.state) changes=\(document.update.changes.count)"
        case "studio-versions": said = studioVersions(words, session)
        case "studio-theme-menu": reply(studioMenu(session)); return true
        case "studio-save", "studio-use", "studio-menu", "studio-open": return studioAsking(command, words, session)
        default: return await studioWindow(command, words, session)
        }
        reply(studioState(command, argument, said, session))
        return true
    }

    /// `value` as `setting` holds it: a colour, a style's name or a number.
    private static func put(_ value: String, in setting: ThemeSetting, of settings: inout RecipeSettings) {
        let number = Double(value)
        switch setting {
        case .background: settings.background = RGB(value)
        case .accent: settings.accent = RGB(value)
        case .text: settings.text = RGB(value)
        case .branch: settings.branch = RGB(value)
        case .style: settings.style = PaletteStyle(rawValue: value) ?? .own
        case .contrast: settings.contrast = number ?? 0
        case .vividness: settings.vividness = number ?? 0
        case .corners: settings.corners = number ?? 1
        case .border: settings.border = number
        }
    }

    /// The Versions sheet opened (as Browse All Versions… does) and its list: the rows (row 0 is the file as it is now), a row
    /// previewed in every window as selecting it does, a row restored as unsaved edits, or closed as its Done does (the draft
    /// back).
    private func studioVersions(_ words: [String], _ session: StudioSession) -> String {
        let document = session.document
        // Browse All Versions… is off for a theme without a file of its own.
        guard words.first == "close" || document.subject.url != nil else { return " error=the theme has no file" }
        session.showsVersions = words.first != "close"
        let rows = document.versionRows()
        let index = words.count > 1 ? Int(words[1]) : nil
        switch words.first {
        case "select":
            guard let index, rows.indices.contains(index) else { return " error=no such row" }
            document.preview(rows[index])
        case "restore":
            // Without a number: the newest save behind the file.
            guard rows.indices.contains(index ?? 1) else { return " error=no such row" }
            document.restore(rows[index ?? 1])
        case "close": document.refresh()
        default: break
        }
        return " versions=\(rows.count)\n" + rows.enumerated().map { "  \($0.offset): \($0.element.id?.lastPathComponent ?? "now") \($0.element.summary)\($0.element.pinned ? " pinned" : "")" }.joined(separator: "\n")
    }

    /// The commands that may ask: they run beside the batch and reply when done.
    private func studioAsking(_ command: String, _ words: [String], _ session: StudioSession) -> Bool {
        let argument = words.joined(separator: " ")
        if command == "studio-menu", words.isEmpty { reply(studioMenu(session)); return true }
        // Copy JSON goes to the scratch folder's file, never the person's clipboard (`studio-out`).
        if command == "studio-menu", argument == "json" { runStudioOutputs("copy-json"); return true }
        Task { @MainActor in
            switch (command, words.first) {
            case ("studio-save", nil), ("studio-menu", "save"): await session.save()
            case ("studio-save", _):
                // A name: a copy without a file takes it and is saved; a theme with a file is renamed, then saved.
                await session.save()
                if session.renaming { await session.finishRenaming(argument) } else {
                    session.document.rename(argument)
                    await session.save()
                }
            case ("studio-use", _): await session.use()
            case ("studio-menu", "duplicate"): session.duplicate()
            case ("studio-open", "new"): await session.openNew(background: Self.newBackground, accent: Self.newAccent)
            case ("studio-open", let target?): await studioOpen(target, session)
            default: break
            }
            reply(studioState(command, argument, session.renaming ? " renaming=true (name it: studio-save <name>)" : "", session))
        }
        return true
    }

    /// `own:<file stem>` and `builtin:<name>` open that theme; `from:<name>` starts a new one from it (one of the person's
    /// by its file stem or name, else a built-in).
    private func studioOpen(_ target: String, _ session: StudioSession) async {
        let parts = target.split(separator: ":", maxSplits: 1).map(String.init)
        guard parts.count == 2 else { return }
        let own = session.ownThemes.first {
            URL(fileURLWithPath: $0.value).deletingPathExtension().lastPathComponent == parts[1] || $0.name == parts[1]
        }
        let builtin = ThemeChoice(name: parts[1], value: parts[1])
        switch (parts[0], own) {
        case ("own", let choice?): await session.open(choice)
        case ("builtin", _): await session.open(parts[1])
        case ("from", _): await session.newFrom(own ?? builtin)
        default: session.document.fail("no theme \(target)")
        }
    }

    /// The window's own: its size and a picture of it.
    private func studioWindow(_ command: String, _ words: [String], _ session: StudioSession) async -> Bool {
        guard let window = session.window, let content = window.contentView else { reply("error: the Studio has no window"); return true }
        switch command {
        case "studio-resize":
            let numbers = words.compactMap(Double.init)
            guard numbers.count == 2 else { reply("error: studio-resize W H"); return true }
            window.setContentSize(NSSize(width: numbers[0], height: numbers[1]))
            reply("studio-resize \(Int(content.bounds.width))x\(Int(content.bounds.height))")
        case "studio-shot":
            guard let folder = options.devctl else { reply("error: no control folder"); return true }
            let name = Self.fileName(words.first, default: "studio")
            reply(windowShot(to: folder.appendingPathComponent("\(name).png").path, titled: window.title, sheet: true))
        default:
            reply("error: no command \(command)")
        }
        return true
    }

    /// A file name of the control folder: letters, digits, `.`, `_` and `-` only (GPUI's `file_name`), else the default.
    static func fileName(_ wanted: String?, default fallback: String) -> String {
        guard let wanted, !wanted.isEmpty, wanted.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || "._-".contains($0)) }), !wanted.hasPrefix(".") else {
            return fallback
        }
        return wanted
    }

    private func studioState(_ command: String, _ argument: String, _ said: String, _ session: StudioSession) -> String {
        let document = session.document
        return "\(command)\(argument.isEmpty ? "" : " \(argument)")\(said): name=\(document.name) selected=\(studio.drivenToken ?? "-") shown=\(document.shown ?? "-") dirty=\(document.isDirty) "
            + "byhand=\(document.byHand.count) low=\(document.contrast.issues.count) appearance=\(document.appearance.rawValue) inuse=\(document.inUse) "
            + "undo=\(document.undoLabel ?? "-") redo=\(document.redoLabel ?? "-") notice=\(document.notice.map { "\($0)" } ?? "-")"
    }
}
