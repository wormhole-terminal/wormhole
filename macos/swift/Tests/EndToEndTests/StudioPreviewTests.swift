import Foundation
import Testing

/// The Theme Studio's preview read from what it draws (`colour-count` over the Studio window's own picture), never from the
/// draft's table (the terminal's own drawing is not in that picture): a setting and a value set by hand show up in the previewed window and leave with Undo, the other
/// appearance follows, and a theme made here is what the app's own window wears once it is saved.
extension EndToEnd {
    /// A colour no bundled theme has, so every pixel of it in the preview comes from the edit.
    static let studioMark = "#13f2a7"
    /// The previewed window in a Studio window of 1344 x 900: beside the inspector (330 wide on the right), whose wells show the
    /// value too, and above the row of backdrops.
    static let studioPreview = "30 80 950 740"

    /// The Studio on a new theme of its own, the pointer's commands acting on its window.
    @MainActor static func studioOnNewTheme(_ app: Instance) async {
        await app.send(["studio"])
        await app.until("studio-select") { !$0.hasPrefix("error") }
        await app.later("studio-open new", answer: "studio-open new")
        await app.send(["studio-resize 1344 900", "pointer-window Theme Studio"])
    }

    @MainActor static func pixels(_ said: String) -> Int { Instance.value("pixels", in: said).flatMap { Int($0) } ?? 0 }

    @Test("the few settings recolour the preview, Undo puts it back, and the theme's other appearance follows")
    @MainActor func studioSettingsRecolourThePreview() async throws {
        try await Instance.with { app in
            await Self.studioOnNewTheme(app)
            let count = "colour-count \(Self.studioMark) \(Self.studioPreview)"
            app.expect(Self.pixels(await app.reply(count)) == 0, "nothing in the preview is that colour before the edit")
            app.expect(await app.reply("studio-setting accent \(Self.studioMark)"), contains: "dirty=true")
            await app.until(count) { Self.pixels($0) > 50 }
            app.expect(await app.reply("studio-appearance light"), contains: "appearance=light")
            // The accent is worked out darker for light, so that it stands out there as well.
            await app.until(count) { Self.pixels($0) == 0 }
            app.expect(await app.reply("studio-appearance dark"), contains: "low=0")
            await app.until(count) { Self.pixels($0) > 50 }
            // Adding the light version was one step, the accent the one before it.
            await app.send(["studio-undo", "studio-undo"])
            await app.until(count) { Self.pixels($0) == 0 }
        }
    }

    @Test("a value set in Fine-Tune is drawn in the preview, keeps its colour when a setting moves, and goes with its reset")
    @MainActor func studioFineTuneShowsInThePreview() async throws {
        try await Instance.with { app in
            await Self.studioOnNewTheme(app)
            let count = "colour-count \(Self.studioMark) \(Self.studioPreview)"
            await app.send(["studio-tab fine", "studio-select git.branch"])
            app.expect(await app.reply("studio-set \(Self.studioMark)"), contains: "byhand=1")
            await app.until(count) { Self.pixels($0) > 50 }
            await app.send(["studio-setting style neon"])
            await app.until(count) { Self.pixels($0) > 50 }
            app.expect(await app.reply("studio-reset"), contains: "byhand=0")
            await app.until(count) { Self.pixels($0) == 0 }
        }
    }

    @Test("New Theme is a sheet on the Studio; a theme made of two colours and saved is what the app's window wears")
    @MainActor func studioNewThemeIsWorn() async throws {
        try await Instance.with { app in
            await Self.studioOnNewTheme(app)
            await app.send(["studio-new-sheet scratch"])
            app.expect(await app.reply("state"), contains: "modal=new")
            await app.until("windows") { $0.contains("sheet=true") }
            await app.send(["studio-new-sheet"])
            await app.until("windows") { !$0.contains("sheet=true") }

            await app.send(["studio-setting accent \(Self.studioMark)"])
            app.expect(await app.later("studio-save Mint", answer: "studio-save Mint"), contains: "name=Mint")
            await app.later("studio-use", answer: "studio-use")
            _ = await app.waitForConfig { $0.contains("themes/Mint.json\"") }
            await app.later("studio-do close", answer: "studio-do")
            await app.until("look-keys") { $0.contains("primary=\(Self.studioMark)") }
        }
    }
}
