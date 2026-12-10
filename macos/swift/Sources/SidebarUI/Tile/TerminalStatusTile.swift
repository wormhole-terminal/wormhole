// A terminal's tile away from the list: the title row's and a pane header's are the row's own tile (`terminal_tile`), with
// the agent's logo and the status light and badge, at the size the place asks for.

import DesignSystem
import SwiftUI
import WorkspaceModel

public struct TerminalStatusTile: View {
    let terminal: TerminalSummary
    let size: CGFloat
    let appearance: SidebarAppearance
    @Environment(\.tokens) private var tokens

    public init(terminal: TerminalSummary, size: CGFloat, appearance: SidebarAppearance) {
        (self.terminal, self.size, self.appearance) = (terminal, size, appearance)
    }

    public var body: some View {
        StatusTile(
            // With Status dot off every tile is the quiet one, as in the list.
            state: appearance.showsStatus ? TileState(terminal) : .shell, agent: terminal.agent, size: size,
            phase: StatusTile.phase(of: terminal.id), surface: tokens.surfacePanel)
            .environment(\.sidebarLook, appearance)
    }
}
