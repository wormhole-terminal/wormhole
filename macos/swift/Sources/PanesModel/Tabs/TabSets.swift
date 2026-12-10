// The groups as the keys step through them (`view/sidebar/tabs.rs`, where the core calls them tab sets): a set is what a
// group is in the list, with the terminals in no group as the last one. ⌃⌥[ and ⌃⌥] go a set on, ⌃⌥1–9 to the one with
// that number, and ← → on the title strip walk the selected terminal's set.

import Foundation
import Synchronization
import WordsModel
import WorkspaceModel

public struct TabSet: Sendable, Equatable {
    /// Nil for the terminals in no group.
    public var groupID: GroupID?
    public var label: String
    /// Its terminals in the list's order, folded ones too.
    public var members: [Int]

    public init(groupID: GroupID?, label: String, members: [Int]) { (self.groupID, self.label, self.members) = (groupID, label, members) }
}

/// The sets' rules, the core's (`view::sidebar::tabs`): which set a terminal is in and the one a step or a number reaches.
/// `WorkspaceBridge` installs them; without the core (no FFI) no set is reached by a key, so a build without it is inert,
/// never different.
public protocol TabSetRules: Sendable {
    func current(_ sets: [TabSet], containing terminal: Int) -> Int?
    func step(_ sets: [TabSet], from current: Int, forward: Bool) -> Int?
    func numbered(_ sets: [TabSet], _ number: Int) -> Int?
}

public enum TabSets {
    private static let installed = Mutex<(any TabSetRules)?>(nil)

    public static func install(_ rules: (any TabSetRules)?) { installed.withLock { $0 = rules } }

    private static var rules: any TabSetRules { installed.withLock { $0 } ?? Inert() }

    private struct Inert: TabSetRules {
        func current(_ sets: [TabSet], containing terminal: Int) -> Int? { nil }
        func step(_ sets: [TabSet], from current: Int, forward: Bool) -> Int? { nil }
        func numbered(_ sets: [TabSet], _ number: Int) -> Int? { nil }
    }

    /// What the terminals in no group are called as a set.
    public static var ungrouped: String { Words.text("tab-switcher-ungrouped", fallback: "Ungrouped") }

    /// Every group (an empty pinned one is somewhere to put a new terminal), then the loose terminals: the core's listing
    /// of them (`tab_sets`) from the groups and terminals the window already has, whose label is the language's.
    public static func of(groups: [TabSet], loose: [Int]) -> [TabSet] {
        loose.isEmpty ? groups : groups + [TabSet(groupID: nil, label: ungrouped, members: loose)]
    }

    public static func current(_ sets: [TabSet], containing terminal: Int) -> Int? { rules.current(sets, containing: terminal) }

    /// The set one step from `current`, wrapping; empty sets are passed over. Nil when no other set has a terminal.
    public static func step(_ sets: [TabSet], from current: Int, forward: Bool) -> Int? {
        rules.step(sets, from: current, forward: forward)
    }

    /// The set with this number (1 to 9, in the list's order, empty ones included).
    public static func numbered(_ sets: [TabSet], _ number: Int) -> Int? { rules.numbered(sets, number) }
}
