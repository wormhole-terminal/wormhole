// What the menu bar shows for the window in front (`window/menu_state.rs`): which items flip, are checked or
// disabled, the numbered terminals. Pure, so a test reads it without a window. An action the app has no
// implementation for yet is greyed, never left out; a hidden one is an action whose feature is off.

import DesignSystem
import Foundation
import PlatformModel
import WorkspaceModel

struct MenuFacts {
    var state: WorkspaceState
    var statusBar: Bool
    var isFullScreen: Bool
    var isSplit: Bool
    var isZoomed: Bool
    var canSplitRight: Bool
    var canSplitDown: Bool
    var minimap = false
    var zen = false
    /// The actions the dispatcher can run.
    var implemented: Set<ActionID>
    /// The feature flags that are on: an action whose flag is off is not in the menus.
    var flagsOn: Set<String> = []
    /// The selected terminal has a fold: Show Hidden Lines has something to show.
    var hasFolds = false
    /// The selected terminal's shell has integration: the command blocks' items have blocks to act on.
    var hasBlocks = false
    /// The profiles' names, in the order of the list, and the one Wormhole is in.
    var profiles: [String] = []
    var currentProfile: Int?
    /// The one this window is in (the odd window of another profile is not the one Wormhole is in).
    var windowProfile: Int?
    /// The panel's tabs on offer now (nil: all); a Show action of one that is not is hidden or greyed, as the GPUI app binds a
    /// tab's action only while the tab is offered.
    var offeredTabs: [PanelTab]?
}

enum MenuStateMaker {
    static func make(_ facts: MenuFacts, keymap: Keymap = .bundled) -> MenuState {
        var menu = MenuState()
        let state = facts.state
        let selected = state.selectedTerminal
        // The ones that flip their title by what they would do (their thing is off now).
        if !state.sidebarVisible { menu.off.insert("toggleSidebar") }
        if !state.panelVisible { menu.off.insert("toggleRightPanel") }
        if !facts.statusBar { menu.off.insert("toggleStatusBar") }
        if !facts.isFullScreen { menu.off.insert("fullScreen") }
        if !facts.isZoomed { menu.off.insert("zoomPane") }
        // Zen mode hides the status bar, the minimap and the panel whatever they are set to: their toggles have nothing to
        // do until it ends (and the menu says which way Zen mode itself goes).
        if facts.zen {
            menu.disabled.formUnion(["toggleStatusBar", "toggleMinimap", "toggleRightPanel"])
        } else {
            menu.off.insert("toggleZenMode")
        }
        if !facts.minimap { menu.off.insert("toggleMinimap") }
        // The terminals are the sidebar's list here: the core's switch to a tab bar has nothing to turn on.
        menu.hidden.insert("toggleTerminalTabs")
        // There is no welcome to show: a first launch plays the start animation, and that is all of it.
        menu.hidden.formUnion(["showIntro", "playWelcomeCursor", "playWelcomePortal", "playWelcomeLogo"])
        // No list here has rows a key moves (the core's Move Up and Move Down were the notes' and next steps').
        menu.hidden.formUnion(["moveItemUp", "moveItemDown"])
        menu.checked.insert(tabAction(state.panelTab))
        if selected?.isPinned == true { menu.checked.insert("pinTerminal") }
        // Hide from Agents is offered with the Automation flag on, or while the terminal is hidden (to show it again).
        if selected?.isAgentHidden == true {
            menu.checked.insert("hideFromAgents")
        } else if !facts.flagsOn.contains("automation") {
            menu.hidden.insert("hideFromAgents")
        }
        menu.split = facts.isSplit
        // Quit and End All Terminals and Session Hosts are for persistent terminals (`persistent_only`).
        menu.persistent = facts.flagsOn.contains("persistent_terminals")
        // The Developer menu (Inspector, Rulers) is a build's that has the developer's tools.
        menu.debug = DeveloperTools.isOn

        menu.disabled.formUnion(keymap.entries.filter { $0.isLive && !facts.implemented.contains($0.id) }.map(\.id))
        if selected == nil { menu.disabled.formUnion(["closeTerminal", "pinTerminal", "splitRight", "splitDown"]) }
        if selected?.folder == nil { menu.disabled.formUnion(["revealInFinder", "copyPath"]) }
        // A worktree needs a repository.
        if selected?.repo == nil { menu.disabled.insert("newTerminalInWorktree") }
        if !facts.canSplitRight { menu.disabled.insert("splitRight") }
        if !facts.canSplitDown { menu.disabled.insert("splitDown") }
        if !facts.isSplit { menu.disabled.formUnion(["zoomPane", "leaveSplit", "focusPaneLeft", "focusPaneRight", "focusPaneUp", "focusPaneDown"]) }
        // View > Layout: the layouts the area has room for, the one in use ticked.
        for preset in state.layout?.menu.presets ?? [] {
            let id = preset.id.actionID
            if preset.current { menu.checked.insert(id) }
            if !preset.enabled { menu.disabled.insert(id) }
        }
        // A tab's action only while the tab is offered: Show Usage is hidden without an agent, Show Project is greyed without a
        // folder, and a tab whose feature is off is not in the menu at all.
        if let offered = facts.offeredTabs {
            for tab in PanelTab.allCases where !offered.contains(tab) {
                let featureOff = state.layout?.tabs.first { $0.tab == tab }.map { !$0.enabled } ?? false
                if featureOff || tab == .usage { menu.hidden.insert(tabAction(tab)) } else { menu.disabled.insert(tabAction(tab)) }
            }
        }
        // Actions whose feature flag is off are not in the menus at all.
        menu.hidden.formUnion(keymap.entries.filter { $0.flag.map { !facts.flagsOn.contains($0) } ?? false }.map(\.id))
        if !facts.hasFolds { menu.disabled.insert("showHiddenLines") }
        // Without blocks (no shell integration yet) their items are greyed, as GPUI binds them only then (`has_blocks`).
        if !facts.hasBlocks { menu.disabled.formUnion(blockActions) }

        let numbered = SidebarNumbering.numbered(state)
        menu.terminals = numbered.map(\.title)
        menu.currentTerminal = numbered.firstIndex { $0.id == state.selected }
        (menu.profiles, menu.currentProfile, menu.windowProfile) = (facts.profiles, facts.currentProfile, facts.windowProfile)
        return menu
    }

    /// Edit's command block items: they act on the blocks a shell's integration marks.
    private static let blockActions: Set<ActionID> = ["previousPrompt", "nextPrompt", "selectOutput", "copyOutput", "copyCommand", "rerunCommand"]

    static func tabAction(_ tab: PanelTab) -> ActionID {
        switch tab {
        case .changes: "showChanges"
        case .history: "showHistory"
        case .usage: "showUsage"
        case .project: "showProject"
        case .files: "showFiles"
        }
    }
}

extension LayoutPresetID {
    /// The keymap's id of View > Layout's item for it.
    var actionID: ActionID {
        switch self {
        case .single: "layoutSingle"
        case .twoColumns: "layoutColumns"
        case .twoRows: "layoutRows"
        case .grid: "layoutGrid"
        }
    }
}

/// The terminals ⌘1–9 reach: the numbers the core gave the list's rows, in order.
enum SidebarNumbering {
    static func numbered(_ state: WorkspaceState) -> [TerminalSummary] {
        state.sections.flatMap(\.rows).compactMap { row in row.number.map { ($0, row.terminal) } }
            .sorted { $0.0 < $1.0 }.map(\.1)
    }
}
