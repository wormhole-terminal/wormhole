// What a terminal carries over its grid, kept with the terminal and not the pane: its find bar, the size chip and
// the bars along the bottom (a program's question, a host's trouble, the shell that ended). One per terminal, made
// with its view, so a terminal moved to another pane or hidden behind a diff keeps its search and its bar.

import DesignSystem
import Observation
import TerminalCore
import TerminalMetal
import TerminalUI
import WorkspaceModel

@MainActor @Observable
final class TerminalOverlay {
    let find: FindModel
    /// The command blocks of the terminal's scrollback (`TerminalOverlay+Blocks`): marks, hover, jumps and actions.
    let blocks: BlockController
    let minimap: CoreMinimap
    /// Bumped after every frame that rebuilt rows: what is drawn from the terminal beside the grid reads it.
    private(set) var revision = 0
    /// The fold markers among the rows (`MetalTerminalView.foldMarkers`), and whether any fold exists: Edit ▸ Show Hidden Lines.
    var markers: [FoldMarkerRow] = []
    var hasFolds = false
    /// The shell has shown its integration (a prompt mark arrived): the command blocks' items in Edit act (`has_blocks`).
    var hasBlocks = false
    /// While ⌘ is held over a link a Probe's rule made: what it says (`LinkReadout`).
    var linkReadout: String?
    @ObservationIgnored private(set) weak var view: MetalTerminalView?
    let size = SizeReadoutModel()
    var bars = PaneOverlayState()
    var exitCode: Int?
    /// What this terminal ran (`shell_name`), for the exited bar; nil falls back to the window's.
    var shell: String?
    /// The shell ended because its session host went away with it (the exited bar says so).
    var hostLost = false
    /// "Wait" was pressed on the bar for a host that does not answer: it stays away until the host answers again.
    var waiting = false
    /// What the bar says of the session host; a program's clipboard question goes over it and gives it back.
    private var hostBar: PaneBar?
    /// The notice said in the bar, kept while a question or a host's trouble is in front of it.
    private var note: PaneBar?
    /// Why ending the host from its bar failed, until something else happens.
    var endFailure: String?
    /// The bars' buttons, over the window's own actions.
    @ObservationIgnored let actions: BarActions

    init(view: MetalTerminalView, actions: BarActions, notices: NoticeCenter) {
        let box = WeakOverlay()
        let find = FindModel(searcher: ScreenSearching(view: view))
        let blocks = BlockController(
            source: CoreBlocks(
                terminal: { [weak view] in view?.source.scrollback },
                snapshot: { [weak view] in view?.snapshotRevision },
                palette: { [weak view] in view?.renderer.palette.slots.map(Self.rgb) ?? [] }),
            // A notice a terminal's own action makes is said in that terminal's bar (`say_in_bar`), not the selected one's.
            say: { notice in
                if !notices.chipOn(), box.overlay?.sayInBar(notice) == true { return }
                notices.post(notice)
            },
            announce: Self.announce)
        (self.find, self.blocks, self.view) = (find, blocks, view)
        minimap = CoreMinimap(
            terminal: { [weak view] in view?.source.scrollback }, palette: { [weak view] in view?.renderer.palette ?? .spike })
        self.actions = actions
        // Only now is every stored property set: the block controller's `say` reaches this overlay through the box.
        box.overlay = self
        view.onPointerRow = { [weak blocks] in blocks?.hover(row: $0) }
        view.onInput = { [weak blocks] in blocks?.forgetCursor() }
        wireClipboard(view: view, notices: notices)
        view.onContentChanged = { [weak self] in self?.contentChanged() }
        // A fold's marker counts the matches inside it: read again when a search's results arrive, output or not.
        find.onOutcome = { [weak self] in self?.syncFolds() }
        view.onLinkReadout = { [weak self] in self?.linkReadout = $0 }
    }

    /// The terminal drew rows: the views beside the grid read again, and a search that the output made stale runs again.
    private func contentChanged() {
        revision &+= 1
        syncFolds()
        blocks.noteView()
        find.outputChanged()
    }

    func exited(code: Int32?, hostLost: Bool, shell: String?) {
        exitCode = code.map(Int.init)
        self.shell = shell
        self.hostLost = hostLost
        bars.exited = true
    }

    /// The bar for a session host's trouble, below a program's question (which stays until it is answered).
    func showHost(_ problem: HostProblem?) {
        if problem != .notResponding { waiting = false }
        switch problem {
        case .unavailable(let why)?: hostBar = .hostUnavailable(HostUnavailableKind(why), endFailure: endFailure)
        case .notResponding? where !waiting: hostBar = .hostNotResponding(endFailure: endFailure)
        default: hostBar = nil
        }
        askEnded()
    }

    /// What the chip would have said, in the bar for a few seconds (`say_in_bar`). A question or a host's trouble holds
    /// it behind them: it shows when they go, until its few seconds are up (`pane_bar`).
    func sayInBar(_ kind: BannerKind, _ text: String) {
        let bar = PaneBar.notice(kind, text)
        note = bar
        if bars.bar == nil { bars.bar = bar }
        Task { [weak self] in
            // one-shot: the bar's few seconds (`say_in_bar`), then it goes unless something else took it.
            try? await Task.sleep(for: .seconds(4))
            guard let self, note == bar else { return }
            note = nil
            if bars.bar == bar { bars.bar = nil }
        }
    }

    /// No program's question is up (or none now): the bar is the host's trouble, else the notice kept behind them.
    func askEnded() {
        if case .ask? = bars.bar { return }
        bars.bar = hostBar ?? note
    }
}

extension HostUnavailableKind {
    init(_ why: HostProblem.Why) {
        switch why {
        case .refused: self = .refused
        case .tooOld: self = .tooOld
        case .tooNew: self = .tooNew
        case .busy: self = .busy
        case .timedOut: self = .timedOut
        case .unreachable: self = .unreachable
        case .failed: self = .failed
        }
    }
}

/// `PaneBarActions` over closures: the session host's buttons, restarting and closing are the window's; the clipboard
/// answer goes to the core (`TerminalOverlay+Clipboard`).
@MainActor
final class BarActions: PaneBarActions {
    var onRestart: () -> Void = {}
    var onClose: () -> Void = {}
    var onReconnect: () -> Void = {}
    var onEndHost: (Bool) -> Void = { _ in }
    var onWait: () -> Void = {}
    var onDismissHostNotice: () -> Void = {}

    /// The person's choice: the core answers the program (`TerminalOverlay+Clipboard`).
    var onAnswer: (ClipboardChoice) -> Void = { _ in }
    func answerClipboard(_ choice: ClipboardChoice) { onAnswer(choice) }
    func tryAttachAgain() { onReconnect() }
    func openNewTerminalHere() { onRestart() }
    func endHost(hard: Bool) { onEndHost(hard) }
    func waitForHost() { onWait() }
    func restart() { onRestart() }
    func closeTerminal() { onClose() }
    func dismissHostNotice() { onDismissHostNotice() }
}

/// The overlay a closure made in its own `init` is for, set at the end of it.
@MainActor private final class WeakOverlay { weak var overlay: TerminalOverlay? }
