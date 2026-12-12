// text-file: a test driver's replies on the control folder, not interface text
// The control folder's `window-look`: what the window the command acts on is drawn with, each from the thing that draws it:
// the theme and the window colour of the theme store its views are given, the status bar's switch of the window look, and the
// selected terminal's own point size and background (`MetalTerminalView`'s renderer). Replies:
//   window-look theme="<name>" window="<#rrggbb, the theme's `surface.window`>" status_bar="<true|false>"
//       font="<pt>" terminal="<#rrggbb, the terminal's background>"       (`font` and `terminal` are `-` with no terminal shown)

import DesignSystem
import Foundation
import WindowUI

extension AppController {
    /// False when `command` is not `window-look`.
    func runWindowLook(command: String) -> Bool {
        guard command == "window-look" else { return false }
        let view = selectedView
        let terminal = view.map { view in
            let colour = view.renderer.palette.background
            return String(format: "#%02x%02x%02x", Int(colour.x), Int(colour.y), Int(colour.z))
        }
        reply(Readout.line(
            "window-look",
            pairs: [
                ("theme", look.themes.theme.name), ("window", look.themes.tokens.rgba(named: "surface.window")?.hex ?? "-"),
                ("status_bar", String(look.statusBar)), ("font", view.map { String($0.pointSize) } ?? "-"), ("terminal", terminal ?? "-"),
            ]))
        return true
    }
}
