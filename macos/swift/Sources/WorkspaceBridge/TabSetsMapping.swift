// The core's tab sets (`Workspace.tab_sets`) as the window's values.

import WorkspaceModel
import WormholeBindings

extension TabSetFacts {
    init(_ core: TabSetsView) {
        self.init(sets: core.sets.map { TabSetFacts.Entry(group: $0.group, label: $0.label, members: $0.members.map(Int.init)) })
    }
}
