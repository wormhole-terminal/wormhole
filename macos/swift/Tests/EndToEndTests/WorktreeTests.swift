import Foundation
import Testing

/// Worktrees: a terminal's port, the folder setting, a refusal for an untrusted project.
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

    @Test("a worktree asked for from the command line in an untrusted project is refused with the trust words, and nothing is made")
    @MainActor func worktreeRefusedUntrusted() async throws {
        let config = #"{"feature_flags": {"unlocked": true, "automation": true, "project_folders": true}, "agent_access": "open"}"#
        try await Instance.with(config: config) { app in
            let repo = try app.scratch.repository("guarded-repo")
            try app.scratch.project(repo, files: ["config.json": #"{"font_size": 19}"#])
            guard let terminal = (await app.terminal(in: repo)).selected else { return }
            let said = await app.reply("control --from \(terminal) new-terminal --worktree wt-b")
            app.expect(said, contains: "Trust the project first")
            app.expect((await app.reply("windows")).contains("sheet=true") == false, "no sheet was put up")
            let made = app.scratch.home.appendingPathComponent("guarded-repo-worktrees/wt-b")
            app.expect(!FileManager.default.fileExists(atPath: made.path), "no worktree was made")
        }
    }
}
