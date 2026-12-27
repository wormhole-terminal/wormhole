// One card of the panel: `card` fill (and on Liquid Glass its `card.edge` outline), rounded as every card of the window
// is, 4 of padding, 10 in from the panel's sides and 8 apart (`style::card_segment` at the regular density). Every tab is a stack of these.

import DesignSystem
import SwiftUI

struct PanelCard<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.tokens) private var tokens
    @Environment(\.columnMargins) private var margins
    @Environment(\.cardGlass) private var glass

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: PanelMetrics.cardRadius, style: .continuous)
        let sides = margins.sides(own: PanelMetrics.cardMargin, in: .panel)
        VStack(spacing: 0) { content }
            .padding(PanelMetrics.cardPad)
            .background {
                if glass { shape.fill(.clear).glassEffect(.regular, in: shape) } else { shape.fill(tokens.card) }
            }
            // As the sidebar's cards: a card is its fill, and keeps its hairline on Liquid Glass only.
            .overlay { if glass { shape.strokeBorder(tokens.cardEdge, lineWidth: tokens.metrics.borderWidth) } }
            .marked("panel.card")
            .padding(.leading, sides.leading)
            .padding(.trailing, sides.trailing)
            .padding(.bottom, PanelMetrics.cardGap)
    }
}

/// The scrolling column of cards, with the room above the first and the tail under the last.
struct PanelScroll<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.walkCursor) private var cursor
    @Environment(\.columnMargins) private var margins

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) { content }
                    .padding(.top, margins.top(own: PanelMetrics.listTop))
                    .padding(.bottom, margins.bottom(own: PanelMetrics.tail - PanelMetrics.cardGap, gap: PanelMetrics.cardGap))
            }
            .scrollIndicators(.automatic)
            .scrollEdge()
            .onChange(of: cursor) { _, now in if let now { proxy.scrollTo(now) } }
        }
    }
}

/// A line of quiet text where a list would be: loading, empty, not a repository (`style::empty_note`).
struct EmptyNote: View {
    let text: String
    @Environment(\.tokens) private var tokens

    var body: some View {
        Text(text)
            .font(tokens.font(.body))
            .foregroundStyle(tokens.textMuted)
            // On the card's content line, where a band's title and a row's icon start.
            .padding(.horizontal, PanelMetrics.inset)
            .padding(.vertical, Space._2)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
