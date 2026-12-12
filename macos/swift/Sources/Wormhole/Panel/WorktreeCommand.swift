// What a new worktree's `--command` asks of the window: a terminal in the worktree's folder with the line pasted
// (bracketed, so it is one line whatever it holds) and submitted. The window owns the terminals, so it is done here.

import Foundation
import TerminalMetal
import WindowUI
import WorkspaceModel

@MainActor
final class WorktreeCommand {
    /// Set once the window exists; a command before that has nowhere to go.
    weak var hub: WindowHub?

    func run(_ line: String, in folder: String) async {
        guard let source = await newTerminal(in: folder)?.source else { return }
        source.paste(line)
        // one-shot: the program takes the paste first; Return a moment later is what the person would press.
        try? await Task.sleep(for: .milliseconds(120))
        source.write(Data("\r".utf8))
    }

    /// The view of a terminal made in `folder`, once there is one: a terminal made a moment ago has its view drawn a frame
    /// later, and what is pasted into it waits for that (up to a second) instead of going nowhere.
    private func newTerminal(in folder: String) async -> MetalTerminalView? {
        guard let hub else { return nil }
        hub.send(.newTerminalIn(folder))
        guard let id = hub.state.selected else { return nil }
        for _ in 0..<20 {
            if let view = hub.terminals.view(for: id) { return view }
            // one-shot: the new terminal's view, which is drawn a frame after the terminal is made (bounded, a second)
            try? await Task.sleep(for: .milliseconds(50))
        }
        return nil
    }
}
