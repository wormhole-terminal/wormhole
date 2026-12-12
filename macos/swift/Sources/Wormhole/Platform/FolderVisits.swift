// Which of the terminals' folders are visits for the folder picker's recent folders (`app_state/recent_folders.rs`): a
// terminal's folder the first time it is seen and every time it changes, while the Folder picker flag is on; with the flag
// off, the list is forgotten the first time a terminal has a folder. Plain values in and out, so the rule is tested without
// a window or the core.

import WorkspaceModel

struct FolderVisits {
    /// What a look at the terminals comes to: the folders visited, in order, and whether the list is forgotten.
    struct Outcome: Equatable {
        var visits: [String] = []
        var forget = false
    }

    private var visited: [TerminalID: String] = [:]
    private var forgotten = false

    /// Every window's terminals as they are now, looked at after every change of a terminal's folder and of the windows
    /// themselves. `recorded`: the flag is on.
    mutating func take(_ folders: [(terminal: TerminalID, folder: String?)], recorded: Bool) -> Outcome {
        var outcome = Outcome()
        guard recorded else {
            if !forgotten, folders.contains(where: { $0.folder != nil }) {
                forgotten = true
                outcome.forget = true
            }
            return outcome
        }
        for (terminal, folder) in folders {
            guard let folder, visited[terminal] != folder else { continue }
            visited[terminal] = folder
            outcome.visits.append(folder)
        }
        return outcome
    }
}
