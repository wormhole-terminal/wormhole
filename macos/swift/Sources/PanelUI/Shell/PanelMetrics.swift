// What the right panel's cards and rows measure, one number each, from `style/scale.rs`, `style/metrics.rs`
// (the panel's cards are the sidebar's regular ones) and `style/bands.rs`. Colours and corner radii of the
// theme come from the tokens; only what the GPUI app fixes in code is here.

import CoreGraphics
import DesignSystem

enum PanelMetrics {
    /// The room between the tab bar and the first card (`PANEL_LIST_TOP`).
    static let listTop: CGFloat = 4
    /// A card: its distance from the panel's sides, its padding, its corner and the gap under it.
    static let cardMargin: CGFloat = 10
    static let cardPad: CGFloat = 4
    static var cardRadius: CGFloat { Metric.cardRadius }
    static let cardGap: CGFloat = 8
    /// How far in a band's or row's content starts inside the card's padding (`CARD_INSET`).
    static let inset: CGFloat = 8
    /// The gap between the parts of a row (`gap_2`).
    static let gap: CGFloat = 8
    /// The face of a band's icon button, and of a row's hover action (`BAND_BUTTON`, `ROW_BUTTON`).
    static let bandButton: CGFloat = 24
    static let rowButton: CGFloat = 22
    static let bandGlyph: CGFloat = 16
    /// The kind letter's column, so the line counts above each other line up (`KIND_LETTER_W`).
    static let kindLetter: CGFloat = 12
    /// Space left under the last card so its last row can scroll clear of the edge.
    static let tail: CGFloat = 16
    /// A line of body text in an editor: 14 pt on 20 (the review comment's box is four of them).
    static let editorLine: CGFloat = 20
    /// A two-line commit row's lines (`NAME_LINE`, `META_LINE`) and the pad above and below.
    static let nameLine: CGFloat = 20
    static let metaLine: CGFloat = 16
}
