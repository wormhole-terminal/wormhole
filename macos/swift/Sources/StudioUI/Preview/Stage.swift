// The preview: the app's own window as the person has it set up, on sample terminals that are nobody's, over a backdrop.

import Observation
import WindowUI
import WorkspaceModel

@MainActor @Observable
public final class Stage {
    let hub: WindowHub
    let look: WindowLook
    public var terminals: TerminalViews { hub.terminals }
    public var backdrop = Backdrop.grey

    /// `terminals` draws the sample's terminals; whoever made it dresses it in the person's fonts and shuts it down.
    init(look: WindowLook, terminals: TerminalViews) {
        self.look = look
        hub = WindowHub(store: WorkspaceStore(backend: MockWorkspaceBackend(selected: 1)), terminals: terminals)
        hub.launchesApps = false
    }
}
