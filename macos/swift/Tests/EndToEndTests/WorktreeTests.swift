import Foundation
import Testing

/// Worktrees: a terminal's port and the folder setting.
extension EndToEnd {
    @Test("a worktree is made under the Worktrees folder setting, and its terminal has a port the repository's terminal has not")
    @MainActor func worktreePort() async throws {
        try await Instance.with(shell: .zsh) { app in
            let repo = try app.scratch.repository("port-repo")
            await app.send(["set worktree_base=\"~/wt\""])
            _ = await app.waitForConfig { $0.contains("\"worktree_base\"") }
            await app.terminal(in: repo)
            await app.send(["type echo \"port=[$WORMHOLE_PORT]\"\\n"])
            await app.screen(showing: "port=[]")

            await app.send(["action newTerminalInWorktree"])
            await app.until("windows") { $0.contains("sheet=true") }
            await app.send(["text wt-a", "key return"])
            let opened = Listing(await app.until("rows") { Listing($0).rows.contains { $0.folder.contains("wt-a") } })
            guard let row = opened.rows.first(where: { $0.folder.contains("wt-a") }) else { return }
            app.expect(row.folder.contains("wt/"), "the worktree is under the setting's folder: \(row.folder)")
            await app.send(["select \(row.id)", "type echo \"port=[$WORMHOLE_PORT]\"\\n"])
            await app.until("screen") { $0.range(of: #"port=\[[0-9]+\]"#, options: .regularExpression) != nil }
        }
    }
}
