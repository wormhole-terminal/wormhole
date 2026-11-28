// text-file: a test driver's replies on the control folder, not interface text
// The control folder's `rulers`: the rulers of the driven window from a script. `rulers` toggles them (as Developer ▸
// Rulers does) and `rulers state` lists the guides; a guide is made, moved and removed with the pointer's `drag`.

import AppKit

extension AppController {
    func runRulers(command: String, argument: String) -> Bool {
        guard command == "rulers" else { return false }
        let target = drivenWindow ?? window
        if argument.isEmpty { Rulers.toggle(in: target) }
        guard argument.isEmpty || argument == "state" else { reply("error: rulers [state]"); return true }
        guard let overlay = Rulers.overlay(in: target) else { reply("rulers off"); return true }
        let guides = overlay.guides.all.map { "\($0.axis == .horizontal ? "y" : "x") \(Int($0.position))" }
        reply((["rulers on"] + guides).joined(separator: "\n"))
        return true
    }
}
