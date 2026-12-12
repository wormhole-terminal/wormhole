// What VoiceOver says of a panel tab in the strip: core's words with the count the store holds ("Changes, 3 changed files"),
// as the GPUI app's tabs say them.

import PanelModel
import PanelUI

extension WindowHub {
    public func spokenTab(named name: String) -> String {
        TabSpeech.tab(name, panel.changes.phase == .loaded ? panel.changes.files.count : nil)
    }
}
