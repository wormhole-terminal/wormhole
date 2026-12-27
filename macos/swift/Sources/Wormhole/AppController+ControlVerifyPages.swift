// The control folder's commands for what a button on a page or window does, for a driver with no pointer: the Updates
// window's check and install, the Extensions page's switch and sheet, and the Theme Studio's draft. Each calls the page's own model, so the core answers as it does for a click.

import AuxModel
import Foundation
import SettingsModel
#if WITH_UNIFFI
    import AuxBridge
#endif

extension AppController {
    func runVerifyPages(command: String, argument: String) -> Bool {
        switch command {
        case "update": runUpdate(argument)
        case "probe": return runProbe(argument)
        case "studio-do": runStudio(argument)
        case "studio-out": runStudioOutputs(argument)
        case "intro": runIntro(argument)
        default: return false
        }
        return true
    }

    /// `update check`, `update install`, `update restart` (what a click on the chip does: asks first when something would end),
    /// `update auto-check` (the schedule's check), `update restart-now`, `update restart-idle` (waits until every terminal has been idle); `update` alone says the phase.
    private func runUpdate(_ argument: String) {
        let backend = aux.updateBackend()
        Task { @MainActor in
            switch argument {
            case "check": await backend.check()
            case "install": if case .available(let release) = backend.phase { await backend.install(release) }
            case "restart": self.updateFollower?.requestRestart()
            case "restart-now": backend.restart(whenIdle: false)
            case "restart-idle": backend.restart(whenIdle: true)
            // The schedule's own check, run now (the six-hourly one cannot be waited for).
            case "auto-check":
                #if WITH_UNIFFI
                    (backend as? FFIUpdateBackend)?.checkAutomatically()
                #endif
            default: break
            }
            self.reply("update \(argument) phase=\(backend.phase) channel=\(backend.channel)")
        }
    }

    /// `probe list`, `probe sheet|approve|off <id>`.
    private func runProbe(_ argument: String) -> Bool {
        guard let probes = settingsModel.probesModel else { reply("error: the probes flag is off"); return true }
        let words = argument.split(separator: " ").map(String.init)
        Task { @MainActor in
            await probes.refresh()
            if words.count > 1 {
                switch words[0] {
                case "sheet": await probes.openSheet(words[1])
                case "approve": await probes.openSheet(words[1]); await probes.approve()
                case "off": await probes.turnOff(words[1])
                default: break
                }
            }
            self.reply("probe \(argument): rows=\(probes.list?.rows.map { "\($0.id):\($0.state)" } ?? []) sheet=\(probes.open.map { "\($0.sheet)" } ?? "none") notice=\(probes.notice ?? "-")")
        }
        return true
    }
}
