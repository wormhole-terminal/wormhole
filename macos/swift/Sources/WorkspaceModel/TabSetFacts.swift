// The groups as sets, as the core lists them (`view::sidebar::tabs`, `Workspace.tab_sets`): every group, a folded one with
// all its terminals, then the terminals in no group. The window words "Ungrouped" in its language.

public struct TabSetFacts: Sendable, Equatable {
    public struct Entry: Sendable, Equatable {
        /// Nil for the terminals in no group.
        public var group: GroupID?
        public var label: String
        public var members: [TerminalID]

        public init(group: GroupID?, label: String, members: [TerminalID]) {
            (self.group, self.label, self.members) = (group, label, members)
        }
    }

    public var sets: [Entry]

    public init(sets: [Entry]) { self.sets = sets }
}
