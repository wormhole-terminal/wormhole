// The backends the right panel reads through. Where the FFI is linked and the window is real (a program was asked for), git,
// worktrees, files and the usage reports are the core's, over the selected terminal's folder; everywhere else (`--mock`, an
// unlinked build) they are the sample.

import Foundation
import PanelModel
import PanelUI
import WorkspaceModel

#if WITH_UNIFFI
    import FilesBridge
    import GitBridge
#endif

private extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}

@MainActor
enum PanelBackendsFactory {
    struct Made {
        var backends = PanelUI.PanelBackends.mock()
        /// The core's usage service, which the hook socket feeds (a `UsageService`).
        var usage: AnyObject?
    }

    #if WITH_UNIFFI
        private static var usage: RustUsageBackend?
    #endif

    /// `command` runs a new worktree's `--command` in the window; it is given the hub once that exists.
    static func make(_ options: Options, store: WorkspaceStore, command: WorktreeCommand, profile: String) -> Made {
        var made = Made()
        var backends: PanelUI.PanelBackends {
            get { made.backends }
            set { made.backends = newValue }
        }
        #if WITH_UNIFFI
            guard options.isReal else { return made }
            // The viewer's colours are the core's (tree-sitter); a diff's lines arrive coloured.
            backends.syntax = CoreSyntaxHighlighter()
            do {
                let files = try FilesBridge.makeBackends(profile: profile, usage: usage)
                // The first window's is everyone's: a second window's tab moves with it, and it outlives that window.
                usage = files.usage
                (backends.files, backends.usage) = (files.files, files.usage)
                made.usage = files.usage.service
            } catch {
                FileHandle.standardError.write(Data("panel: files and usage are the sample (\(error))\n".utf8)) // text: a line on stderr for whoever launched the app
            }
            let real = try? GitBridge.makeBackends(
                // A worktree was made: its folder gets a terminal. Its ports (`WORMHOLE_PORT`, `WORMHOLE_PORTS`) are in the
                // shell's environment: the FFI's `spawn_options` reads them from the worktrees Wormhole made, for any terminal
                // started in or under the folder (as the GPUI spawn hook does).
                worktreeCreated: { made, _, asked in
                    guard let line = asked?.trimmingCharacters(in: .whitespacesAndNewlines).nilIfEmpty else {
                        await MainActor.run { _ = store.send(.newTerminalIn(made.folder)) }
                        return
                    }
                    // Into the terminal made for it, not into whichever terminal is selected by then.
                    await command.run(line, in: made.folder)
                }, profile: profile)
            if let real {
                backends.git = real.git
                backends.worktrees = real.worktrees
            }
        #endif
        return made
    }
}
