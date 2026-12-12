import Foundation
import Testing

/// The warning that stays until it is closed, posted by what causes it instead of by `notice sticky`: a session host
/// that cannot be started. (An installed update's is `UpdateFeedTests/updateReadyChipAndPage`.) Read from the chip the
/// window shows (`notice chip`).
extension EndToEnd {
    @Test(
        "a session host that cannot start: the terminal runs in the app, and a warning that stays says so once, with why",
        .enabled(if: Instance.hostProgram() != nil, "no session host is built: cargo build -p wormhole-host"))
    @MainActor func hostFallbackWarns() async throws {
        try await Instance.with(hosts: true) { app in
            let hosts = Instance.hostIDs(in: await app.until("sessions") { Instance.hostIDs(in: $0).count == 1 })
            app.expect(await app.reply("notice chip"), contains: "shown=none")

            // The helper goes missing (the scratch's own link to it): the next terminal has no host to start in.
            try FileManager.default.removeItem(at: app.scratch.bin.appendingPathComponent("wormhole-host"))
            await app.send(["key cmd-t"])
            await app.until("rows") { Listing($0).live.count == 2 }
            let chip = Instance.plain(await app.until("notice chip") { $0.contains("ends when") })
            app.expect(chip, contains: "shown=This terminal ends when Wormhole quits")
            app.expect(chip, contains: "sticky=true")
            app.expect(!chip.contains("detail=-"), "the warning carries why the helper did not start: \(chip)")

            // The terminal runs all the same, in the app: it echoes, and no second host exists.
            await app.send(["type runs-in-the-app\\n"])
            await app.screen(showing: "runs-in-the-app")
            app.expect(Set(app.scratch.liveHosts().keys) == Set(hosts), "no host was started for it: \(app.scratch.liveHosts())")
            app.expect(Instance.hostIDs(in: await app.reply("sessions")) == hosts, "only the first terminal is hosted")

            // It stays until closed: still there after other things happened; its ⓘ opens the explanation; × closes it.
            await app.send(["delay 2500"])
            app.expect(await app.reply("notice chip"), contains: "ends when")
            await app.send(["notice-click info"])
            await app.until("notice chip") { $0.contains("info=true") }
            await app.send(["notice-click close"])
            await app.until("notice chip") { $0.contains("shown=none") }

            // Said once a run: the next terminal that falls back does not say it again.
            await app.send(["key cmd-t"])
            await app.until("rows") { Listing($0).live.count == 3 }
            await app.send(["type third-runs-too\\n"])
            await app.screen(showing: "third-runs-too")
            app.expect(await app.reply("notice chip"), contains: "shown=none")
        }
    }
}
