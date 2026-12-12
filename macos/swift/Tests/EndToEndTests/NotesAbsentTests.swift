import Foundation
import Testing

/// Notes and tasks are the core's feature, which this app does not have. Whatever the core's flag for it says, the window
/// tells the core's workspace the feature is off and leaves its actions out of the menus (`featuresOff`), so the panel has
/// no Notes tab and the core's keys for it (⌃⌘3 Show Notes, ⌥⌘S Stash Prompt) are nobody's. The terminal does not take
/// ⌥⌘S either: some row of the keymap uses the key, so it is not ⌘S's stand-in (`platform_command`).
extension EndToEnd {
    @Test("with the core's notes flag on there is still no Notes tab, and ⌃⌘3 and ⌥⌘S run nothing and type nothing")
    @MainActor func notesAreAbsentWithTheirFlagOn() async throws {
        try await Instance.with { app in
            await app.flags(["notes_and_tasks": true])
            let tabs = await app.reply("panel-tabs")
            app.expect(!tabs.contains("tab notes"), "no Notes tab:\n\(tabs)")
            app.expect(!(await app.reply("menus")).contains("Stash Prompt"), "the menus have no Stash Prompt")
            await app.send(["text stash-me", "key return"])
            let screen = await app.screen(showing: "stash-me")
            let lines = screen.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
            guard let row = lines.firstIndex(where: { $0.hasPrefix("stash-me") }) else { return app.fail("on screen:\n\(screen)") }
            let shown = Instance.value("tab", in: await app.reply("state")) ?? ""

            let pressed = await app.send(["select-cells \(row) 0 \(row) 7", "key alt-cmd-s", "key ctrl-cmd-3"])
            app.expect(!pressed.contains { $0.contains("stashPrompt") || $0.contains("showNotes") }, "the keys ran no action: \(pressed)")
            // What is typed next arrives alone: the keys wrote nothing to the program.
            await app.send(["text after-the-key", "key return"])
            let after = await app.screen(showing: "after-the-key")
            let typed = after.split(separator: "\n").map(String.init).filter { $0.contains("after-the-key") }
            app.expect(typed.allSatisfy { $0.hasPrefix("after-the-key") }, "nothing was typed before it:\n\(after)")
            app.expect(Instance.value("tab", in: await app.reply("state")) == shown, "the panel's tab did not change from \(shown)")
        }
    }
}
