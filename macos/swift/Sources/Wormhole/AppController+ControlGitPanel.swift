// The control folder's Changes and History commands that GPUI's devctl has and the first Swift control line had not
// (`devctl/panels.rs`): `comment`, `compare`, `picker`, `commit-details`, `commit-more`, `project-init`. Each does what the
// tab's own button or key does, through the same stores (`ChangesStore`, `HistoryStore`, `ProjectStore`).

import Foundation
import PanelModel
import PanelUI
import WorkspaceModel

extension AppController {
    /// False when `command` is not one of these.
    func runGitPanel(command: String, argument: String) async -> Bool {
        let argument = argument.trimmingCharacters(in: .whitespaces)
        switch command {
        case "comment":
            // The comment being written (a click on a line, `comment-at`): its text set (none: as typed), saved and closed, as
            // its Add Comment does. The dialog is a sheet on the window, put up from `commenting`: without the sheet on screen
            // there is nothing to write in.
            let changes = hub.panel.changes
            guard changes.commenting != nil, window?.attachedSheet != nil else { reply("error: no comment dialog is open"); return true }
            if !argument.isEmpty { changes.commenting?.text = argument }
            changes.saveComment()
            reply(changes.review.summary)
        case "compare":
            hub.panel.changes.setCompare(argument.isEmpty || argument == "HEAD" ? nil : Rev(name: argument))
            reply("compare \(argument.isEmpty ? "HEAD" : argument)")
        case "picker":
            reply(await pickerListing(argument))
        case "commit-details": reply(commitDetails())
        case "commit-more":
            hub.panel.history.bodyWhole.toggle()
            reply("commit-more \(hub.panel.history.bodyWhole ? "whole" : "compact")")
        case "project-init":
            let project = hub.panel.project
            // The folder the tab's button makes it in (a repository's root, as the GPUI app's `active_folder`), not the terminal's own.
            guard let folder = project.target else { reply("error: the terminal has no folder"); return true }
            project.create()
            reply("creating \(folder)/.wormhole")
        default: return false
        }
        return true
    }

    /// `picker [history|compare] <query>`: the revisions the picker offers for what is typed in its box, one a line.
    private func pickerListing(_ argument: String) async -> String {
        let words = argument.split(separator: " ", maxSplits: 1).map(String.init)
        let history = words.first == "history"
        // `picker [history|compare] [query]`: the list's name is not part of what is looked for.
        let named = history || words.first == "compare"
        let query = (named ? words.dropFirst() : words[...]).joined(separator: " ")
        hub.send(.showPanelTab(history ? .history : .changes))
        let revs: () -> [Rev] = { history ? self.hub.panel.history.revs : self.hub.panel.changes.revs }
        let loading: () -> Bool = { history ? self.hub.panel.history.revsLoading : self.hub.panel.changes.revsLoading }
        if history { hub.panel.history.loadRevs() } else { hub.panel.changes.loadRevs() }
        for _ in 0..<60 where loading() { await pause(50) }
        let shown = revs().filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
        return shown.isEmpty ? "picker: nothing" : shown.map { "\($0.kind.rawValue) \($0.name)\($0.detail.isEmpty ? "" : " \($0.detail)")" }.joined(separator: "\n")
    }

    /// `commit-details`: the open commit's block as text, one fact a line (`none` when no commit is open).
    private func commitDetails() -> String {
        let history = hub.panel.history
        guard let sha = history.expanded else { return "none" }
        var lines = ["commit \(sha)"]
        if let error = history.detailsError { lines.append("failed: \(error)") }
        guard let details = history.details else { return (lines + (history.detailsError == nil ? ["loading"] : [])).joined(separator: "\n") }
        let compact = history.compact(lineChars: 40)
        lines.append("subject: \(details.subject)")
        lines.append("message: \(history.bodyWhole ? "whole" : "compact") (toggle \(compact?.more == true ? "offered" : "none"); compact at 40 chars: \(compact?.text.debugDescription ?? "-"))")
        lines.append("body: \(details.whole.replacingOccurrences(of: "\n", with: "\\n"))")
        lines += details.people.map { "\($0.label.lowercased()): \($0.spans.map(\.text).joined())" }
        lines.append("parents: \(details.parents.map(\.sha).joined(separator: " "))")
        lines.append("refs: \(details.refs.map { "\($0.kind) \($0.name)" }.joined(separator: ", "))")
        lines.append("message cut: \(details.tooLong != nil)")
        lines.append("changes: \(details.changes.spans.map(\.text).joined())")
        return lines.joined(separator: "\n")
    }
}
