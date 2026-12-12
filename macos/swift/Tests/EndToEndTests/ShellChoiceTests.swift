import Foundation
import Testing

/// Which shell a terminal runs when the instance does not force one (`Instance.with(shell: .configured)`: no
/// `WORMHOLE_SHELL`, a system shell named in `config.json` first). TO-VERIFY.md lines 86, 87, 90.
extension EndToEnd {
    @Test("default_shell /bin/bash: ⌘T runs bash as a login shell (86)")
    @MainActor func defaultShellHonoured() async throws {
        try await Instance.with(shell: .configured, config: #"{"default_shell": "/bin/bash"}"#) { app in
            await app.send(["key cmd-t"])
            await app.until("rows") { Listing($0).live.count == 2 }
            await app.shell("shopt -q login_shell && echo LOGIN-$((1+1)); echo \"shell=$0\"")
            let screen = await app.screen(showing: "LOGIN-2")
            app.expect(screen, contains: "shell=")
            app.expect(screen.contains("bash"), "bash runs:\n\(screen)")
        }
    }

    @Test("a terminal opened with zsh runs zsh again after a relaunch, the others the default shell (87)")
    @MainActor func chosenShellKept() async throws {
        try await Instance.with(shell: .configured, config: #"{"default_shell": "/bin/bash"}"#) { app in
            let shells = await app.reply("shells")
            guard let zsh = shells.split(separator: "\n").first(where: { $0.contains("zsh") })?.split(separator: "\t").first.map(String.init) else {
                return app.fail("a zsh choice:\n\(shells)")
            }
            await app.send(["new-shell \(zsh)"])
            let listing = Listing(await app.until("rows") { Listing($0).live.count == 2 })
            guard let chosen = listing.selected else { return }
            await app.send(["save-windows"])
            try await app.restart()
            await app.send(["select \(chosen)"])
            await app.shell("echo \"zsh-version=${ZSH_VERSION:-none}\"")
            let screen = await app.screen { $0.contains("zsh-version=5") || $0.contains("zsh-version=none") }
            app.expect(screen.contains("zsh-version=5"), "zsh again:\n\(screen)")
        }
    }

    // A forced shell (`WORMHOLE_SHELL`, which a test instance runs under) replaces everything, a terminal's own choice too
    // (core `terminal::process::shell`): this is what keeps typed text from ever being executed in a test instance.
    @Test("under a forced shell a terminal opened with a chosen shell still runs the forced one (90)")
    @MainActor func forcedShellLeavesAChoice() async throws {
        try await Instance.with(shell: .cat) { app in
            let shells = await app.reply("shells")
            guard let zsh = shells.split(separator: "\n").first(where: { $0.contains("zsh") })?.split(separator: "\t").first.map(String.init) else {
                return app.fail("a zsh choice:\n\(shells)")
            }
            await app.send(["new-shell \(zsh)"])
            await app.until("rows") { Listing($0).live.count == 2 }
            // cat gives the line back as typed (it is on the screen twice: the terminal's echo and cat's); a shell would have
            // answered 42.
            await app.shell("echo $((40+2))")
            let screen = await app.screen { $0.components(separatedBy: "echo $((40+2))").count >= 3 || $0.contains("\n42") }
            app.expect(!screen.contains("\n42") && !screen.hasPrefix("42"), "nothing ran the typed line:\n\(screen)")
            app.expect(screen.components(separatedBy: "echo $((40+2))").count == 3, "cat wrote the line back:\n\(screen)")
            // And the program that ends is named as cat.
            await app.send(["type \u{04}"])
            let said = await app.until("exited-words") { $0 != "exited-words none" }
            app.expect(said, contains: "cat")
        }
    }
}
