import Foundation
import Testing

/// Two windows of one profile on the same project: what one does to the project's trust and its switches the other neither
/// undoes nor misses (one project store per profile, `wormhole-ffi` `files_panel/project/stores.rs`). Read through each
/// window's `project-state`; the owner's question is answered by `WORMHOLE_AUTH=allow`.
extension EndToEnd {
    @Test("two windows of one profile on one project: a revoke in one holds in the other, also after it approves another project; a switch made in one stays")
    @MainActor func projectInTwoWindows() async throws {
        try await Instance.with(auth: "allow") { app in
            let repo = try app.scratch.repository("shared-project")
            try app.scratch.project(repo, files: ["actions.json": Self.sayAction, "prompts/review.md": "# Review\nLook at the diff.\n"])
            let other = try app.scratch.repository("other-project")
            try app.scratch.project(other, files: ["actions.json": Self.sayAction])
            await app.flags(["project_folders": true])
            await app.send(["new-window"])
            await app.until("sessions") { $0.split(separator: "\n").count == 2 }
            guard await openTerminal(repo, in: 1, of: app) != nil, let shared = await openTerminal(repo, in: 2, of: app) else { return }

            // Trusted in the first window: the second reads the same approval.
            await app.send(["tab project"], window: 1)
            await app.until("project-state", window: 1) { $0.contains("status=untrusted") }
            await app.send(["project-approve"], window: 1)
            await app.until("project-state", window: 1) { $0.contains("status=trusted") }
            await app.send(["tab project"], window: 2)
            await app.until("project-state", window: 2) { $0.contains("status=trusted") && $0.contains("actions=[\"say\"]") }

            // Revoked in the first window: the second reads it at once, offers no action and runs none.
            await app.send(["tab project", "project-revoke"], window: 1)
            await app.until("project-state", window: 1) { $0.contains("status=untrusted") }
            await app.send(["tab project"], window: 2)
            let revoked = await app.until("project-state", window: 2) { $0.contains("status=untrusted") }
            app.expect(revoked, contains: "actions=[]")
            app.expect(await app.reply("project-run say", window: 2), contains: "no such id say")

            // The second window approves another project: the revoked one stays revoked in both windows.
            guard await openTerminal(other, in: 2, of: app) != nil else { return }
            await app.send(["tab project"], window: 2)
            await app.until("project-state", window: 2) { $0.contains("other-project") && $0.contains("status=untrusted") }
            await app.send(["project-approve"], window: 2)
            await app.until("project-state", window: 2) { $0.contains("other-project") && $0.contains("status=trusted") }
            let first = await app.until("project-state", window: 1) { $0.contains("shared-project") }
            app.expect(first, contains: "status=untrusted")
            app.expect(first, contains: "actions=[]")
            await app.send(["select \(shared)", "tab project"], window: 2)
            let second = await app.until("project-state", window: 2) { $0.contains("shared-project") }
            app.expect(second, contains: "status=untrusted")
            app.expect(second, contains: "actions=[]")

            // A switch turned off in each window: both stay off, in both windows, after the other one saved.
            await app.send(["project-feature prompts off"], window: 1)
            await app.until("project-state", window: 1) { $0.contains("prompts=false") }
            await app.send(["project-feature notes off"], window: 2)
            for window in [1, 2] {
                let state = await app.until("project-state", window: window) { $0.contains("notes=false") }
                app.expect(state, contains: "prompts=false")
            }
        }
    }

    /// A new terminal in `folder` in the n-th window, selected there; its id.
    @MainActor private func openTerminal(_ folder: URL, in window: Int, of app: Instance) async -> Int? {
        let before = (await app.rows(window: window)).live
        await app.send(["new \(folder.path)"], window: window)
        let listed = Listing(await app.until("rows", window: window) { Listing($0).live.count == before.count + 1 })
        let added = listed.live.first { !before.contains($0) }
        app.expect(added != nil, "a terminal in \(folder.lastPathComponent) in window \(window):\n\(listed.text)")
        return added
    }
}
