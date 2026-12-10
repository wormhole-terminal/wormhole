// What the window gives the sidebar (its hooks), and the groups as the sets the keys step through. A group's own edits
// (rename, pin, ungroup, close) are the core's actions, sent by the sidebar itself.

import AppKit
import DesignSystem
import PanesModel
import PanesUI
import PlatformModel
import SidebarUI
import SwiftUI
import WordsModel
import WorkspaceModel

extension WindowHub {
    /// What the list asks of the window: the close questions, the keyboard going between the list and the terminal, and a
    /// folder's copy (with the "Copied" notice) and reveal.
    var sidebarHooks: SidebarHooks {
        var hooks = SidebarHooks()
        hooks.closeTerminal = { [unowned self] in actions.closeTerminal($0) }
        hooks.closeGroup = { [unowned self] in actions.closeGroup($0) }
        hooks.focusTerminal = { [unowned self] in focus.focusTerminal() }
        hooks.browse = { [unowned self] in terminals.keepKeys() }
        hooks.copyPath = { [unowned self] in copyFolder($0) }
        hooks.revealFolder = { [unowned self] in revealFolder($0) }
        hooks.groupMenu = actions.groupMenu
        return hooks
    }

    /// "Copy path": the folder is copied and the chip says so (as the title row's does).
    public func copyFolder(_ path: String) {
        Pasteboard.setText(path)
        notices.post(.copied(.path))
    }

    /// "Reveal in Finder" (a test instance reveals nothing: `launchesApps`).
    public func revealFolder(_ path: String) {
        guard launchesApps else { return }
        NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
    }

    /// The groups as sets, for the keys that step through them (⌃⌥[ ], ⌃⌥1–9, ← → on the title strip): each group with all
    /// its terminals, then the terminals in no group, as the core lists them (`view::sidebar::tabs`).
    var tabSets: [TabSet] {
        let state = state
        // Without the core (the sample) the window lists them itself: the groups' terminals from `all` (a folded group lists
        // no rows in the sidebar), then the loose ones.
        return store.tabSets().map { facts in
            facts.sets.map { TabSet(groupID: $0.group, label: $0.group == nil ? TabSets.ungrouped : $0.label, members: $0.members) }
        } ?? TabSets.of(
            groups: state.groups.map { head in
                TabSet(groupID: head.id, label: head.name, members: state.all.filter { $0.group == head.id }.map(\.id))
            },
            loose: state.all.filter { $0.group == nil }.map(\.id))
    }

    /// "New terminal with ▸" under a right-click of the title row's +.
    var newTerminalMenu: AnyView {
        AnyView(ShellsMenu(shells: actions.shells()) { [unowned self] in actions.newTerminalWith($0) })
    }

    /// Go to a set: the terminal last selected in it, else its first; an empty group gets a new terminal
    /// (`tab_bar.rs` `open_set`).
    func openSet(at index: Int) {
        let sets = tabSets
        guard sets.indices.contains(index) else { return }
        let set = sets[index]
        if let target = store.lastSelected(in: set.groupID).flatMap { set.members.contains($0) ? $0 : nil } ?? set.members.first {
            send(.select(target))
        } else if let group = set.groupID {
            newTerminal(inGroup: group)
        }
    }

    /// A terminal in `group` for an empty set the keys went to (also the keys' Ctrl-Opt-N): the group's folder is
    /// asked about first, as the sidebar's + does (`group_folder.rs` `new_session_in_group`: every way a terminal is made in a group).
    public func newTerminal(inGroup group: GroupID) {
        let name = state.groups.first { $0.id == group }?.name ?? ""
        Task { @MainActor in
            await GroupFolderQuestion.openTerminal(inGroup: group, name: name, planner: store, send: send)
        }
    }
}
