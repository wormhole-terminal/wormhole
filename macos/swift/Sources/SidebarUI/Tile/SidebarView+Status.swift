// A terminal's status changing in the list: which tiles went from one state to another, counted per terminal so the row's
// wash (and anything else that plays once per change) runs from its start each time. A list at rest compares one
// dictionary and nothing else; Reduce Motion and Classic play nothing, which the rows decide from the count.

import SwiftUI
import WorkspaceModel

extension SidebarView {
    var statuses: [TerminalID: TileState] {
        var result: [TerminalID: TileState] = [:]
        result.reserveCapacity(state.live.count)
        for section in state.sections {
            for row in section.rows {
                result[row.id] = appearance.showsStatus ? TileState(row.terminal) : .shell
            }
        }
        return result
    }

    func noteStatusChanges(from old: [TerminalID: TileState], to new: [TerminalID: TileState]) {
        for (id, status) in new {
            guard let was = old[id], was != status else { continue }
            shifts[id] = StatusShift(count: (shifts[id]?.count ?? 0) + 1, from: was, to: status)
        }
    }
}
