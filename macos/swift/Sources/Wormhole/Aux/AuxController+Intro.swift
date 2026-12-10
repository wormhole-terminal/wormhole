// The start animation around the window in front: a first launch plays it once, and the developer actions play each
// style again (Play Intro: Emerge … Voyage). A run plays whatever Reduce Motion says is asked, except that the glow
// stands in for every style under it, as it does everywhere.

import AppKit
import AuxModel
import AuxWindows
import DesignSystem

extension AuxController {
    /// Whether this data folder has not had its first launch (a test instance never plays the start animation by itself).
    var isFirstLaunch: Bool { !app.policy.background && backends.isFirstLaunch() }

    /// The first launch: the window arrives out of the wormhole, once per data folder. No ship flies: the window has no
    /// logo for it to dock on. A key or a click cuts the run short and goes no further, so nothing is typed into a
    /// terminal that is not on screen yet; a key with ⌘, ⌃ or ⌥ is left to the menus.
    func playFirstLaunch() {
        backends.firstLaunchSeen()
        var options = IntroOptions()
        options.start = .hidden
        options.ship = false
        play(.firstLaunch, options)
        guard introPlayer.isPlaying else { return }
        skipWatch = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { [weak self] event in
            let forMenus = event.type == .keyDown && !event.modifierFlags.isDisjoint(with: [.command, .control, .option])
            if forMenus { return event }
            MainActor.assumeIsolated { self?.introPlayer.skip() }
            return nil
        }
        introPlayer.onFinish = { [weak self] in
            if let watch = self?.skipWatch { NSEvent.removeMonitor(watch) }
            self?.skipWatch = nil
            self?.introPlayer.onFinish = nil
        }
    }

    /// Plays `style` over the front window as a replay: the window leaves into the wormhole and comes back.
    func playIntro(_ style: IntroStyle) {
        var options = IntroOptions()
        options.lights = true
        play(style, options)
    }

    private func play(_ style: IntroStyle, _ options: IntroOptions) {
        var options = options
        // A test instance keeps the effect above the window instead of taking the screen.
        options.immersive = !app.policy.background
        introPlayer.play(style, over: app.window, options: options, colors: IntroColors(tokens: ThemeStore.shared.tokens))
    }

    /// The control folder's `intro-support`: what the intro needs, and what the last play came to (see `IntroSupport`).
    func introSupport() -> String {
        IntroSupport.report(window: app.window, background: app.policy.background, player: introPlayer)
    }
}

extension AppController {
    /// `intro <style>`, the developer action's control verb.
    func runIntro(_ argument: String) {
        guard let style = IntroStyle(rawValue: argument) else {
            return reply("error: intro takes \(IntroStyle.allCases.map(\.rawValue).joined(separator: "|"))") // text: a control reply
        }
        aux.playIntro(style)
        // The reply says what came of it: an overlay that is not on screen, or none at all, is not "intro ftl" and nothing more.
        let play = aux.introPlayer.lastPlay
        reply("intro \(argument)" + (play == .opened(shown: true) ? "" : ": \(play.line)")) // text: a control reply
    }
}
