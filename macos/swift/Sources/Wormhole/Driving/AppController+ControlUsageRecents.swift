// text-file: a test driver's replies on the control folder, not interface text
// The control folder's `usage` (the Usage tab as its store holds it, `PanelUI.UsageReadout`) and `recents folders`: the
// folder picker's recent folders as the window's own profile's database keeps them (`FolderPicking`). Replies:
//   recents folders profile="<id>"                  then `json <the stored list>` (`folders: none` for a sample)

import DesignSystem
import Foundation
import PanelUI

extension AppController {
    /// False when `command` is not one of these.
    func runUsageRecents(command: String, argument: String) -> Bool {
        switch command {
        case "usage": reply(UsageReadout.text(hub.panel.usage))
        case "recents":
            // The window the command acts on: its own profile's list, whichever profile Wormhole is in.
            let profile = sessions.first { $0.hub === hub }?.windows.profile ?? windowsHost.profile
            guard argument.trimmingCharacters(in: .whitespaces) == "folders" else { reply("error: recents folders"); return true }
            #if WITH_UNIFFI
                reply(Readout.line("recents", ["folders"], pairs: [("profile", profile)]) + "\njson " + (folderPicking.recentFoldersJSON(of: profile) ?? "none"))
            #else
                reply("recents folders: none")
            #endif
        default: return false
        }
        return true
    }
}
