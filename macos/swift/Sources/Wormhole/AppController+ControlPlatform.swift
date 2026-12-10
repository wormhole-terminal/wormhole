// The control folder's commands for the platform surfaces that a test instance never puts on the screen, so a driver can reach
// everything up to the last system call:
//   `question` says what a test instance holds instead of a sheet (`PendingQuestions`); `question confirm|cancel|also [n]|<place>`
//   presses a button. Only the control folder does this; the control socket (`wh`) cannot answer a question.
//   `ambient-run <row>` runs what choosing a row of the menu bar extra or the Dock does; `type-reply <terminal> <text>` is a
//   banner's Reply to that terminal, without the banner.
//   `hotkey` says what the global key is (spec, held off, error, what the menus show); `hotkey-press` presses it; `hotkey-pause
//   on|off` is the Settings recorder holding it off.
//   `open-url <file URL>...` is what macOS does for a double-clicked `.command`, Open With or a folder on the Dock icon; `second-launch
//   [hide]` a second launch's Activate; `welcome-dock [cursor|logo]` where the welcome's ship docks; `launches` what the instance
//   would have opened (an advisory link in the browser, say).

import AppKit
import AuxWindows
import DesignSystem
import PlatformModel
import PlatformUI
#if WITH_UNIFFI
    import WormholeBindings
#endif

extension AppController {
    /// For the state dump: the question held, when this is a test instance.
    var pendingQuestionState: String { PendingQuestions.current.map { " question=\($0.brief)" } ?? "" }

    func runPlatform(command: String, argument: String) -> Bool {
        switch command {
        case "question":
            guard let pending = PendingQuestions.current else { reply("error: this instance shows its questions as sheets"); return true }
            reply(argument.isEmpty ? pending.summary : pending.answer(argument))
        case "row-menu":
            // ⌃↩ on a sidebar row, as the list's key handler calls it (`row-menu [terminal]`, the selected one by default): the
            // menu is kept unshown for `menu` and `menu-pick`. The keys themselves never reach a SwiftUI list from outside.
            guard let id = argument.isEmpty ? hub.state.selected : Int(argument), let session = session(holding: id) else {
                reply("error: row-menu [terminal]")
                return true
            }
            openRowMenu(id, at: .zero, in: session)
            reply("row-menu \(id)\n" + (injector.menu.map(Self.rows) ?? "no menu"))
        case "group-menu":
            // ⌃↩ on a sidebar group's head (`group-menu <group>`), kept unshown like the row's.
            guard let id = UInt32(argument), let session = sessions.first(where: { $0.hub.state.groups.contains { $0.id == id } }) else {
                reply("error: group-menu <group>")
                return true
            }
            openGroupMenu(id, at: .zero, in: session)
            reply("group-menu \(id)\n" + (injector.menu.map(Self.rows) ?? "no menu"))
        case "open-folder":
            // Answers Open folder… (⌘O, the palette, the status item) as the system panel's choice would.
            guard let pending = pendingFolder else { reply("error: no Open folder… is waiting"); return true }
            pendingFolder = nil
            pending(argument)
            reply("open-folder \(argument)")
        case "pasteboard":
            // What the instance "copied": its clipboard is a file in its data folder, never the person's (`DesignSystem.Pasteboard`).
            reply(Pasteboard.isDiverted ? (Pasteboard.text().map { "pasteboard \($0.debugDescription)" } ?? "pasteboard empty") : "error: this instance uses the system clipboard")
        case "launches":
            // What the instance would have opened (an address, Finder, an editor at a line): a file in its data folder, never launched.
            reply(options.background ? "launches\n" + ((try? String(contentsOf: dataDirectory.appendingPathComponent("opened.txt"), encoding: .utf8)) ?? "") : "error: this instance launches for real")
        case "pasteboard-set":
            guard Pasteboard.isDiverted else { reply("error: this instance uses the system clipboard"); return true }
            Pasteboard.setText(argument.replacingOccurrences(of: "\\n", with: "\n").replacingOccurrences(of: "\\e", with: "\u{1b}"))
            reply("pasteboard-set")
        case "welcome-dock":
            // Where the welcome's ship docks now (`welcome-dock [cursor|logo]`): core's cell in the grid of the terminal in front, as a
            // point of the window and the size the landing gives the logo, to compare with a `shot` of the program's `>`.
            #if WITH_UNIFFI
                let word = argument.isEmpty ? "cursor" : argument
                guard let dock = welcomeDock(handover: word), let (point, height) = aux.chevron(of: dock), let landing = aux.landing(of: dock) else {
                    reply("error: welcome-dock cursor|logo, with a terminal in front")
                    return true
                }
                reply("welcome-dock \(word) cell=(row \(dock.row), col \(dock.col)) chevron=(\(point.x), \(point.y)) height=\(height) landing=\(landing)")
            #else
                reply("error: the core is not linked")
            #endif
        case "hotkey":
            guard let key = hotkey else { reply("error: no hotkey in this instance"); return true }
            reply("hotkey spec=\(key.applied ?? "-") paused=\(key.paused) error=\(key.error ?? "-") shown=\(key.shown ?? "-")")
        case "hotkey-press":
            guard let key = hotkey else { reply("error: no hotkey in this instance"); return true }
            key.press()
            reply("hotkey-press")
        case "hotkey-pause":
            hotkey?.pause(argument == "on")
            reply("hotkey-pause \(argument)")
        case "ambient-run":
            // A row of the menu bar extra or the Dock's menu, run as choosing it would (a test instance makes none).
            let words = argument.split(separator: " ", maxSplits: 1).map(String.init)
            let rest = words.count > 1 ? words[1] : ""
            let parts = rest.split(separator: " ", maxSplits: 1).map(String.init)
            let command: AmbientCommand? =
                switch words.first ?? "" {
                case "new-terminal": .newTerminal
                case "new-window": .newWindow
                case "open-tab": Int64(rest).map { .openTab($0) }
                case "jump-to-waiting": .jumpToWaiting
                case "open-project": rest.isEmpty ? nil : .openProject(path: rest)
                case "run-action": parts.count == 2 ? .runAction(root: parts[0], id: parts[1]) : nil
                default: nil
                }
            guard let command else { reply("error: ambient-run new-terminal|new-window|open-tab <id>|jump-to-waiting|open-project <path>|run-action <root> <id>"); return true }
            run(ambient: command)
            reply("ambient-run \(argument)")
        case "type-reply":
            let words = argument.split(separator: " ", maxSplits: 1).map(String.init)
            guard words.count == 2, let tab = Int64(words[0]) else { reply("error: type-reply <terminal> <text>"); return true }
            typeReply(words[1], into: tab)
            reply("type-reply \(tab)")
        case "open-url":
            // What macOS does for a double-clicked `.command`, Open With or a folder on the Dock icon: `application(_:open:)`.
            let urls = argument.split(separator: " ").compactMap { URL(string: String($0)) }
            guard !urls.isEmpty else { reply("error: open-url <file URL>..."); return true }
            application(NSApp, open: urls)
            reply("open-url \(urls.count)")
        case "second-launch":
            // A second launch of this data folder asks the first to come forward (`second-launch hide` has the windows out of
            // sight first, as when none is open).
            if argument == "hide" { shown.forEach { $0.window?.orderOut(nil) } }
            activateFromSecondLaunch()
            reply("second-launch windows=\(shown.filter { $0.window?.isVisible == true }.count)")
        default: return false
        }
        return true
    }
}
