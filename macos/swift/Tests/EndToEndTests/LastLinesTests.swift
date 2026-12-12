import Foundation
import Testing

/// The last lines the wave-8 lists waited for that a test instance can reach: the palette's ⌘⌫ on a running terminal, a block
/// out of range and ⌘C on a commit in History's list. TO-VERIFY.md lines 58, 682, 773.
extension EndToEnd {
    @Test("⌘⌫ on a running terminal in the palette asks before closing it (58)")
    @MainActor func paletteCloseAsks() async throws {
        try await Instance.with(shell: .zsh) { app in
            await app.shell("sleep 300")
            // The row is named after the command once the look at its process has seen it; the palette finds it by that name.
            await app.until("rows") { $0.contains("sleep") }
            await app.send(["key cmd-t"])
            await app.until("rows") { Listing($0).live.count == 2 }
            await app.send(["palette", "wait-idle 3000", "text sleep", "wait-idle 3000", "key cmd-backspace"])
            app.expect(await app.asked(), contains: "title=")
            await app.send(["question cancel", "key esc"])
            app.expect((await app.rows()).live.count == 2, "nothing closed without the answer")
        }
    }

    @Test("a block that is not there says so (682)")
    @MainActor func blockOutOfRange() async throws {
        try await Instance.with(shell: .zsh) { app in
            await app.markPrompts()
            await app.shell("echo only-block")
            await app.until("blocks") { $0.contains("echo only-block") }
            app.expect(await app.reply("block 9 select"), contains: "no block 9")
        }
    }

    @Test("⌘C on a commit in History's list copies its hash (773)")
    @MainActor func historyListCopy() async throws {
        try await Instance.with { app in
            let repo = try app.scratch.repository("list-copy")
            await app.terminal(in: repo)
            await app.send(["tab history"])
            await app.until("history-state") { $0.contains("commits=1") }
            let hash = try app.scratch.git(repo, "rev-parse", "HEAD").trimmingCharacters(in: .whitespacesAndNewlines)
            for _ in 0..<8 {
                if (await app.reply("keys")).hasPrefix("focus=panel-content") { break }
                await app.send(["key f6"])
            }
            await app.send(["key down", "key cmd-c"])
            await app.until("pasteboard") { $0.contains(hash) }
        }
    }
}
