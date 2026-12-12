// text-file: a test driver's replies on the control folder, not interface text
// The control folder's `usage` (the Usage tab as its store holds it, `PanelUI.UsageReadout`) and `recents folders`: the
// folder picker's recent folders as the database keeps them (`FolderPicking`). Replies:
//   recents folders                                 then `json <the stored list>` (`folders: none` for a sample)

import DesignSystem
import Foundation
import PanelUI

extension AppController {
    /// False when `command` is not one of these.
    func runUsageRecents(command: String, argument: String) -> Bool {
        switch command {
        case "usage": reply(UsageReadout.text(hub.panel.usage))
        case "recents":
            guard argument.trimmingCharacters(in: .whitespaces) == "folders" else { reply("error: recents folders"); return true }
            #if WITH_UNIFFI
                reply("recents folders\njson " + (folderPicking.recentFoldersJSON ?? "none"))
            #else
                reply("recents folders: none")
            #endif
        default: return false
        }
        return true
    }
}
