// A run of the list as cards (`sidebar/card.rs`). A group is one card holding its head and its rows, washed in the
// group's colour; a terminal in no group is a card of its own, and the terminals of one split that sit together share one.
// Cards stand `marginLeading` and `marginTrailing` in from the sidebar's sides with `cardGap` between them. A group folding closes its card's
// height while its rows fade. With cards off the same lines stand in by the margin with no fill.

import DesignSystem
import SwiftUI
import WorkspaceModel

struct SidebarSectionView: View {
    let section: SidebarSection
    let context: SidebarContext
    @Environment(\.tokens) private var tokens
    @Environment(\.sidebarMetrics) private var metrics
    @Environment(\.sidebarLook) private var look
    @Environment(\.reduceMotion) private var reduceMotion

    var body: some View {
        if let head = section.head {
            groupCard(head)
        } else {
            // The outer list already split a headless section into cards, one per lazy stack item.
            card(section.rows)
                .padding(.leading, metrics.marginLeading).padding(.trailing, metrics.marginTrailing).padding(.bottom, metrics.cardGap)
                .transition(.listRow(look.insertMotion, reduceMotion: reduceMotion))
        }
    }

    private func groupCard(_ head: GroupHead) -> some View {
        // A colour of the person's own fills the card as it is, and the card's text follows it. Fading it out across the
        // card leaves no one ground to read on, so with "Fade group colours" it washes the card as a named one does.
        let own = look.fadesGroupColours ? nil : head.ownFill
        return CardSurface(wash: own == nil ? head.wash(tokens)?.color : nil, fill: own?.color) {
            VStack(spacing: 0) {
                GroupHeadView(section: section, head: head, mark: head.mark(tokens)?.color, context: context)
                    .id(SidebarStop.group(head.id))
                GroupRows(section: section, head: head) { row in rowView(row, solo: false).id(SidebarStop.row(row.id)) }
            }
            .environment(\.tokens, own.map { GroupWash.tokens(on: $0, tokens) } ?? tokens)
            .environment(\.ownCard, own.map { OwnCard(fill: $0, window: tokens) })
        }
        .dropFrame(.card(head.id))
        .popover(isPresented: popoverBinding(head.id), arrowEdge: .bottom) {
            GroupPopover(head: head, rows: section.rows, context: context) { dismissPopover() }
        }
        .padding(.leading, metrics.marginLeading).padding(.trailing, metrics.marginTrailing).padding(.bottom, metrics.cardGap)
        // Under Classic the card closes on the timed curve (a cut under Reduce Motion); Drawer and Tuck close it by the rows'
        // own height (`GroupRows`).
        .animation(look.foldMotion == "classic" && !reduceMotion ? SidebarMotion.fold : nil, value: head.isFolded)
    }

    /// The list's cards, each with a key that stays its own: a group's section as the core keys it, and a run of terminals
    /// in no group cut into its cards, each keyed by its first terminal. The core keys a run by where it starts, so a run
    /// that lost its first terminal to a new group, or was moved, was a new run to SwiftUI: every card of it was taken out
    /// and faded in again, though none of them had changed.
    nonisolated static func cards(in sections: [SidebarSection]) -> [SidebarSection] {
        sections.flatMap { section -> [SidebarSection] in
            guard section.head == nil else { return [section] }
            return cards(of: section.rows).map { rows in
                var card = section
                card.id = "card-\(rows[0].id)"
                card.rows = rows
                return card
            }
        }
    }

    /// One card per terminal in no group, but the members of a split that sit together in one.
    nonisolated static func cards(of rows: [SidebarRow]) -> [[SidebarRow]] {
        var cards: [[SidebarRow]] = []
        for row in rows {
            if let part = row.splitMarks.bracket, part != .start, !cards.isEmpty { cards[cards.count - 1].append(row) } else { cards.append([row]) }
        }
        return cards
    }

    @ViewBuilder private func card(_ rows: [SidebarRow]) -> some View {
        if rows.count == 1 {
            rowView(rows[0], solo: metrics.cards).id(SidebarStop.row(rows[0].id))
        } else {
            CardSurface { VStack(spacing: 0) { ForEach(rows) { rowView($0, solo: false).id(SidebarStop.row($0.id)) } } }
        }
    }

    private func rowView(_ row: SidebarRow, solo: Bool) -> some View {
        TerminalRowView(row: row, isSelected: row.id == context.selected, solo: solo, context: context)
    }
}

/// A card filled with a colour of the person's own, as its rows see it: the colour, and the window's tokens the card's
/// own were made from.
struct OwnCard {
    let fill: RGBA
    let window: ThemeTokens

    /// The tokens of the picked row in the card: it lies on the list's bright fill over the card's colour (white on a
    /// light theme, a veil the colour shows through on a dark one), and its text reads on that.
    var picked: ThemeTokens {
        guard let bright = window.rgba(named: "control.selected") else { return window }
        return GroupWash.tokens(on: bright.over(fill), window)
    }
}

extension EnvironmentValues {
    /// Set inside a card that is filled with a colour of the person's own (`GroupWash.tokens(on:)`).
    @Entry var ownCard: OwnCard?
}

extension SidebarSectionView {

    private func popoverBinding(_ group: GroupID) -> Binding<Bool> {
        Binding(get: { context.popover == group }, set: { if !$0 { dismissPopover() } })
    }

    /// Closing the popover gives the keyboard back to the terminal (`group_popover.rs` `on_close`).
    private func dismissPopover() {
        context.openPopover(nil)
        context.hooks.focusTerminal()
    }
}
