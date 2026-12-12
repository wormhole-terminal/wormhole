// The secondary windows, opened from the menus, the status item and the control folder: About, Licenses, Updates, Session
// Hosts and the agent access sheet, and the start animation. Their backends are
// `AuxBackends`'s (the core's where the window is real); the windows are AuxWindows'.

import AppKit
import AuxModel
import AuxWindows
#if WITH_UNIFFI
    import AuxBridge
#endif

@MainActor
final class AuxController {
    private let dataDirectory: URL
    private var updates: (any UpdateBackend)?
    /// The run a first launch and Play Intro start (one plays at a time).
    let introPlayer = IntroPlayer()
    /// Watches for the key or click that cuts a first launch's run short (`playFirstLaunch`).
    var skipWatch: Any?
    /// The agent-access questions, as sheets (the control folder's `agent-ask` answers them too).
    private(set) var accessDriver: AccessDriver?
    /// The agent-access desk, shared with the hook socket; nil in the sample.
    private(set) var accessBackend: (any AccessBackend)?
    unowned let app: AppController
    var backends: AuxBackends { AuxBackends(app: app) }

    init(app: AppController, dataDirectory: URL) {
        self.app = app
        self.dataDirectory = dataDirectory
    }

    func showAbout() { AboutPanel.show() }
    func showLicenses() { Licenses.show(source: backends.licenses()) }
    func showHosts() { HostsWindow.show(backend: backends.hosts()) }

    /// The one updater the Updates window and the Settings page share.
    func updateBackend() -> any UpdateBackend {
        let backend = updates ?? backends.updates()
        updates = backend
        return backend
    }

    /// Whether this run has an updater (a feed from the build or a fixture's), so the schedule and the chip follow it.
    var hasUpdater: Bool {
        #if WITH_UNIFFI
            backends.updateSetup() != nil
        #else
            false
        #endif
    }

    /// Check for Updates…: Settings on its Updates page, and a manual check started at once when nothing is in progress (`app/handlers.rs`).
    func showUpdates() {
        // Settings' Updates page, as GPUI's handler opens it, then the check.
        app.showSettings()
        app.settingsController?.show(section: "updates")
        let backend = updateBackend()
        if backend.phase == .idle || backend.phase == .upToDate { Task { await backend.check() } }
    }

    /// Agents' questions (the control API's approval) as sheets on a window, one at a time, as they arrive. The window is
    /// the one in front, else any (`agent_access/ask.rs` `window_for`); with none open the question counts as not answered.
    func startAccess() {
        guard accessDriver == nil, let backend = backends.access(profile: app.windowsHost.profile) else { return }
        accessBackend = backend
        let driver = AccessDriver(backend: backend) { [weak app] in
            guard let app else { return nil }
            let sessions = app.sessions
            return (sessions.first { $0.window?.isKeyWindow == true } ?? sessions.first { $0 === app.lastFront } ?? sessions.first)?.window
        }
        accessDriver = driver
        driver.start()
    }

    /// A sample of the question, for the control folder's `access`: nothing real asks until the control socket serves one.
    func showAccess() {
        let request = AccessRequest(
            label: "claude", capability: .run, kind: .developerID,
            program: .init(path: "/usr/local/bin/claude", pid: 4242, signer: .init(kind: .developerID, subject: "Anthropic PBC"))) // text: a sample signer
        let sheet = AccessSheet(request)
        Task { _ = await sheet.ask(in: app.window) }
    }
}
