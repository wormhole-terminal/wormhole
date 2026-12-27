// The theme picker block of Appearance (`theme_picker/`): a filter, then a grid of cards for the themes of each
// appearance, the current pick of each marked. A card is the theme in miniature (its terminal colours and a band
// with its name), so choosing is looking. Picking writes `theme` (dark) or `theme_light`; the window follows
// through `ThemeSync`. A theme that ships several versions has a card per version, on the shelf of its kind: named by the
// family where the shelf holds one version of it, else by the version's own name. Few cards show until "Show all". A theme hidden from the cards (`hidden_themes`: its menu's Hide
// theme) is on no shelf unless it is a pick; "Hidden themes (n)" under the cards lists them, each with Show.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct ThemeCards: View {
    let model: SettingsModel
    @State private var expanded: Set<ThemeAppearance> = []
    @State private var hiddenOpen = false
    @FocusState private var focusedCard: String?
    @Environment(\.tokens) private var tokens

    private typealias Card = ThemeCardEntry

    /// The filter box's text is the model's (`themeFilter`), so `theme-cards` reads the box itself.
    private var filter: String { model.themeFilter }
    private static let collapsed = ThemeShelves.collapsed
    /// Four to a row, as the GPUI shelves are (`COLUMNS`): the arrow keys walk by it.
    private static let columnCount = 4
    private let columns = Array(repeating: GridItem(.flexible(), spacing: Space._3), count: ThemeCards.columnCount)

    var body: some View {
        let listing = ThemeShelves(model: model, filter: filter)
        VStack(alignment: .leading, spacing: Space._3) {
            HStack(spacing: Space._3) {
                Image(Icon.search).foregroundStyle(tokens.textMuted)
                TextField(listing.filterPlaceholder, text: Bindable(model).themeFilter)
                    .textFieldStyle(.plain).textRole(.body)
                    .onKeyPress(.escape) {
                        guard !filter.isEmpty else { return .ignored }
                        model.themeFilter = ""
                        return .handled
                    }
                if !filter.isEmpty {
                    Button { model.themeFilter = "" } label: { Image(Icon.clear).foregroundStyle(tokens.textMuted) }
                        .buttonStyle(.plain)
                        .accessibilityLabel(Words.text("settings-window-clear-search", fallback: "Clear search"))
                        .recordFrame("theme-filter-clear")
                }
            }
            .padding(.horizontal, Space._3).frame(height: Metric.control)
            .background(tokens.inputBackground, in: RoundedRectangle(cornerRadius: tokens.metrics.radius))
            .overlay(RoundedRectangle(cornerRadius: tokens.metrics.radius).strokeBorder(tokens.inputBorder, lineWidth: tokens.metrics.borderWidth))
            ForEach(listing.shelves, id: \.self) { appearance in
                if !listing.cards(appearance: appearance).isEmpty { section(appearance, listing: listing) }
            }
            if !filter.isEmpty, listing.shelves.allSatisfy({ listing.cards(appearance: $0).isEmpty }) {
                Text(Words.text("settings-appearance-no-themes-match-the-filter", fallback: "No themes match the filter."))
                    .textRole(.body).foregroundStyle(tokens.textMuted).padding(.vertical, Space._3)
            }
            ImportThemeButton(model: model)
            if !listing.hidden.isEmpty { hiddenList(listing) }
        }
        .padding(.vertical, Space._3)
    }

    private func setHidden(_ value: String, _ on: Bool) {
        if model.host.setThemeHidden(value, hidden: on) { return }
        let hidden = model.value("hidden_themes").array?.compactMap(\.string) ?? []
        let rest = hidden.filter { $0.localizedCaseInsensitiveCompare(value) != .orderedSame }
        model.set("hidden_themes", .array((on ? rest + [value] : rest).map(JSONValue.string)))
    }

    /// The disclosure under the cards: a row per hidden theme with Show.
    private func hiddenList(_ listing: ThemeShelves) -> some View {
        let hidden = listing.hidden
        return VStack(alignment: .leading, spacing: Space._2) {
            LinkButton(
                title: Words.text(
                    "settings-appearance-hidden-themes", ["count": .whole(hidden.count)], fallback: "Hidden themes (\(hidden.count))")
            ) { hiddenOpen.toggle() }
            if hiddenOpen {
                ForEach(hidden, id: \.self) { value in
                    let known = listing.kind(ofHidden: value)
                    HStack {
                        Text(known.name).textRole(.body).foregroundStyle(tokens.textPrimary)
                        if let kind = known.kind { Text(kind).textRole(.caption).foregroundStyle(tokens.textFaint) }
                        Spacer()
                        LinkButton(title: Words.text("settings-appearance-show-theme", fallback: "Show")) { setHidden(value, false) }
                    }
                }
            }
        }
    }

    private func section(_ appearance: ThemeAppearance, listing: ThemeShelves) -> some View {
        let key = ThemeShelves.key(appearance)
        let showAll = expanded.contains(appearance)
        let all = listing.cards(appearance: appearance)
        let shown = showAll || !filter.isEmpty ? all : Array(all.prefix(Self.collapsed))
        let heading = appearance == .dark
            ? Words.text("settings-appearance-in-dark-mode", fallback: "In Dark Mode") : Words.text("settings-appearance-in-light-mode", fallback: "In Light Mode")
        return VStack(alignment: .leading, spacing: Space._2) {
            HStack {
                Text(heading).textRole(.label).foregroundStyle(tokens.textMuted)
                Spacer()
                if all.count > Self.collapsed, filter.isEmpty {
                    LinkButton(
                        title: showAll
                            ? Words.text("settings-appearance-show-fewer", fallback: "Show fewer")
                            : Words.text("settings-appearance-show-all-themes", ["total": .whole(all.count)], fallback: "Show all \(all.count)")
                    ) {
                        if showAll { expanded.remove(appearance) } else { expanded.insert(appearance) }
                    }
                    .recordFrame("theme-expand.\(appearance.rawValue)")
                }
            }
            LazyVGrid(columns: columns, spacing: Space._3) {
                ForEach(shown) { card in
                    ThemeCard(theme: card.theme, label: listing.label(card.theme), isSelected: card.isPicked, newer: card.newer, focused: focusedCard == card.id) {
                        model.set(key, .string(card.value))
                    }
                        .focused($focusedCard, equals: card.id)
                        .recordFrame("theme-card.\(card.value)")
                        .contextMenu {
                            ForEach(card.menu, id: \.self) { entry in Button(title(entry)) { run(entry, on: card) } }
                        }
                }
            }
            .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow, .home, .end]) { press in walk(press.key, in: shown) }
            // A radio group named by the shelf, a radio button a card (`choice_card`). A card's menu is its radio button's
            // actions, inside the representation (GPUI's card offers Hide theme as a button of its own and the rest in its
            // menu, `theme_picker/card.rs:147-180`); the same entries, named with the theme, stay on the shelf as a whole.
            .radioGroupSpeech(
                heading, titles: shown.map { listing.label($0.theme) }, selected: shown.firstIndex { $0.isPicked },
                actions: { index in shown[index].menu.map { entry in SpokenAction(title(entry)) { run(entry, on: shown[index]) } } }
            ) { index in
                model.set(key, .string(shown[index].value))
            }
            .accessibilityActions {
                ForEach(shown) { card in
                    ForEach(card.menu, id: \.self) { entry in Button(title(entry, of: listing.label(card.theme))) { run(entry, on: card) } }
                }
            }
        }
    }

    private func run(_ entry: Card.MenuEntry, on card: Card) {
        switch entry {
        case .hide: setHidden(card.hideValue, true)
        case .trash: ThemeFiles.trash(card.value, model: model)
        }
    }

    /// A menu entry's words: the menu's own on the card ("Hide theme"), with the theme's name where the element they are on
    /// stands for every card of the shelf ("Hide Nord").
    private func title(_ entry: Card.MenuEntry, of name: String? = nil) -> String {
        switch (entry, name) {
        case (.hide, nil): Words.text("settings-appearance-hide-theme", fallback: "Hide theme")
        case (.hide, let name?): Words.text("settings-appearance-hide-named", ["name": .text(name)], fallback: "Hide \(name)")
        case (.trash, nil): Words.text("settings-appearance-move-to-trash", fallback: "Move to Trash") + "…"
        case (.trash, let name?): Words.text("settings-appearance-trash-named", ["name": .text(name)], fallback: "Move \(name) to Trash") + "…"
        }
    }

    /// The arrow keys walk the cards of a shelf (`neighbor`): by one, by a row, to its first or last.
    private func walk(_ key: KeyEquivalent, in shelf: [Card]) -> KeyPress.Result {
        guard let ix = shelf.firstIndex(where: { $0.id == focusedCard }) else { return .ignored }
        let columns = Self.columnCount
        let next: Int
        switch key {
        case .leftArrow: next = max(ix - 1, 0)
        case .rightArrow: next = min(ix + 1, shelf.count - 1)
        case .upArrow: next = ix >= columns ? ix - columns : ix
        case .downArrow: next = (ix / columns + 1) * columns < shelf.count ? min(ix + columns, shelf.count - 1) : ix
        case .home: next = 0
        case .end: next = shelf.count - 1
        default: return .ignored
        }
        focusedCard = shelf[next].id
        return .handled
    }
}
