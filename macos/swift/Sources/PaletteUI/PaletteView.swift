import DesignSystem
import PaletteModel
import SwiftUI
import WorkspaceModel

public struct PaletteView: View {
    public let state: WorkspaceState
    public let send: @MainActor (WorkspaceAction) -> Void
    public let dismiss: @MainActor () -> Void
    /// What the window lists and does for it: the keymap's actions, settings, commits (`PaletteSources`).
    let sources: PaletteSources

    @State var scope: PaletteScope
    @State var text: String
    /// The selected result, by id (rows come and go while typing); nil is the first one.
    @State var chosen: String?
    @State var hovered: String?
    /// The actions as the window offered them when the palette opened (the core's list for this window).
    @State var actions: ActionList
    /// What the settings index found for the query typed: looked up once, not on every redraw (hovering a row redraws the
    /// palette).
    @State var hits: [PaletteSetting] = []

    public init(
        state: WorkspaceState, send: @escaping @MainActor (WorkspaceAction) -> Void,
        sources: PaletteSources = PaletteSources(), dismiss: @escaping @MainActor () -> Void
    ) {
        self.init(state: state, send: send, sources: sources, dismiss: dismiss, query: "")
    }

    init(
        state: WorkspaceState, send: @escaping @MainActor (WorkspaceAction) -> Void,
        sources: PaletteSources = PaletteSources(), dismiss: @escaping @MainActor () -> Void, query: String,
        chosen: String? = nil, hovered: String? = nil
    ) {
        self.state = state
        self.send = send
        self.dismiss = dismiss
        self.sources = sources
        _actions = State(initialValue: sources.actions())
        let (scope, rest) = PaletteScope.parse(query)
        _scope = State(initialValue: scope)
        _text = State(initialValue: rest)
        _chosen = State(initialValue: chosen)
        _hovered = State(initialValue: hovered)
    }

    /// The rows at `now`, which the palette's own clock moves on every second while it is open (core `gather`).
    func rows(now: Date) -> [PaletteRow] {
        let recent = RecentStore.shared.ids
        let commands = CommandCatalog.commands(
            for: state, sources: sources, actions: actions, hits: hits, scope: scope, query: text, recent: recent, now: now)
        return PaletteRows.rows(
            scope: scope, query: text, commands: commands, recent: recent, suggested: actions.suggested)
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { clock in content(now: clock.date) }
            .onAppear { sources.opened() }
    }

    private func content(now: Date) -> some View {
        let rows = rows(now: now)
        let selection = PaletteSelection.current(chosen: chosen, in: rows)
        let selected = rows.first { $0.id == selection }?.result?.command
        return VStack(spacing: 0) {
            SearchRow(scope: scope, text: $text) { [query = text, current = scope] key in
                // Return can arrive in the same event batch as the last edit, before SwiftUI redraws.
                if query != text || current != scope {
                    if query != text { typed(text) } else { findSettings() }
                    return handle(key, rows: self.rows(now: .now))
                }
                return handle(key, rows: rows)
            }
            ScopeRow(scope: scope, choose: setScope)
            Divider()
            ResultList(rows: rows, scope: scope, selection: selection, hovered: $hovered) { run($0.command) }
            Divider()
            PaletteFooterView(
                hints: PaletteFooter.hints(scope: scope, selected: selected),
                trailing: PaletteFooter.trailing(scope: scope, query: text, rows: rows))
        }
        .background(CommandBackground())
        .onChange(of: text) { _, new in typed(new) }
        .onChange(of: scope) { findSettings() }
        .onAppear { findSettings() }
    }
}
