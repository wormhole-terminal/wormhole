import Foundation
import Testing

/// Project folders are the core's feature, which this app does not have. Whatever the core's flag for it says, the window
/// tells the core's workspace the feature is off and leaves its actions out of the menus (`featuresOff`): a terminal in a
/// folder with a `.wormhole/` gets no Project tab, its settings are not laid over the person's, and Settings has no page
/// for it.
extension EndToEnd {
    @Test("with the core's project folders flag on a .wormhole folder brings no Project tab, sets nothing and is on no Settings page")
    @MainActor func projectFoldersAreAbsentWithTheirFlagOn() async throws {
        try await Instance.with { app in
            await app.flags(["project_folders": true])
            let repo = try app.scratch.repository("with-project")
            try app.scratch.project(repo, files: ["config.json": #"{"font_size": 19}"#])
            let size = await app.reply("get font_size")
            guard (await app.terminal(in: repo)).selected != nil else { return }

            let tabs = await app.reply("panel-tabs")
            app.expect(!tabs.contains("tab project"), "no Project tab:\n\(tabs)")
            app.expect(await app.reply("tab project"), contains: "error:")
            let menus = await app.reply("menus")
            app.expect(!menus.contains("Show Project") && !menus.contains("Project Actions") && !menus.contains("Open Recent"), "the menus have nothing of it:\n\(menus)")
            app.expect(await app.reply("get font_size") == size, "the project's settings are not laid over the person's")

            var unlocked = await app.reply("flags-unlock")
            if unlocked.contains("unlocked=false") { unlocked = await app.reply("flags-unlock") }
            let page = await app.until("settings-page") { Readout($0).first("settings-page")?.words.first == "featureFlags" }
            app.expect(Readout(page).line("nav", "projects") == nil, "no Project folders page in the nav:\n\(page)")
        }
    }
}
