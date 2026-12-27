import Testing

extension EndToEnd {
    @Test("The palette hands off to a nonmodal Shortcuts window even when Return follows the query immediately")
    @MainActor func paletteToShortcuts() async throws {
        try await Instance.with { app in
            let before = await app.rows().live
            await app.send(["key cmd-shift-p", "wait-idle 5000"])
            app.expect(await app.reply("windows"), contains: "Command palette visible=true sheet=false")
            await app.send(["text >keyboard shortcuts", "key return", "wait-idle 5000"])
            let windows = await app.reply("windows")
            app.expect(windows, contains: "Keyboard Shortcuts visible=true sheet=false")
            app.expect(!windows.contains("Command palette visible=true"), "the old panel closed")
            await app.send(["key cmd-w", "wait-idle 5000"])
            app.expect(await app.reply("overlay"), contains: "overlay none")
            app.expect(await app.rows().live == before, "the terminal stayed open")
        }
    }

    @Test("Shortcuts filters within a category, accepts a key combination, and clears before dismissing")
    @MainActor func shortcutPanelFilter() async throws {
        try await Instance.with { app in
            await app.send(["shortcuts", "wait-idle 5000"])
            let tree = await app.reply("a11y Keyboard Shortcuts")
            guard let line = tree.split(separator: "\n").first(where: { $0.contains("Button \"App,") }),
                let frame = line.split(separator: "@").last?.split(separator: " ").first?.split(separator: ","),
                frame.count == 2, let x = Int(frame[0]), let y = Int(frame[1])
            else { return app.fail("the App category was missing:\n\(tree)") }
            await app.send(["pointer-window Keyboard Shortcuts", "click \(x + 25) \(y + 15)", "pointer-window", "wait-idle 5000"])
            let category = await app.reply("a11y Keyboard Shortcuts")
            app.expect(category, contains: "Heading \"App\"")
            app.expect(category, contains: "6 of ")
            app.expect(category, contains: "Button \"Done\"")
            await app.send(["text ⌘S", "wait-idle 5000"])
            let filtered = await app.reply("a11y Keyboard Shortcuts")
            app.expect(filtered, contains: "Save theme (in the Studio)")
            app.expect(filtered, contains: "1 of ")
            await app.send(["key esc", "wait-idle 5000"])
            app.expect(await app.reply("a11y Keyboard Shortcuts"), contains: "6 of ")
            await app.send(["key esc", "wait-idle 5000"])
            app.expect(await app.reply("overlay"), contains: "overlay none")
        }
    }
}
