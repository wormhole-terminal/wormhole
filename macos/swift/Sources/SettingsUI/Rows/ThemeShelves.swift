// What the theme picker of Appearance lists (`theme_picker/`), apart from how it is drawn: the shelves the mode asks for,
// each shelf's cards (built-in themes then the person's own, the pick first, the hidden ones left out unless picked,
// narrowed by the filter), what a card's band says, and the hidden themes with their kind. `ThemeCards` draws it; the
// control folder's `theme-cards` reads the same.

import DesignSystem
import Foundation
import SettingsModel
import WordsModel

/// A theme on a card and the value picking it writes (a built-in's name, a file's slug).
struct ThemeCardEntry: Identifiable {
    let theme: Theme
    let value: String
    /// The file `theme` holds for it, when it was imported or saved from the Studio.
    var path: String?
    /// How many entries a file made with a newer Wormhole had that this version skipped.
    var newer: Int?
    /// What `hidden_themes` holds for it (core's `ThemeEntry::value`): a built-in's name, a file's path.
    var hideValue: String { path ?? value }
    var id: String { path.map { $0 + "#" + value } ?? theme.id }

    func matchesPick(_ pick: String) -> Bool {
        path == pick || value == pick || theme.id == pick || theme.name.caseInsensitiveCompare(pick) == .orderedSame
    }

    var isPicked = false

    /// What the card's menu holds (`theme_picker/card.rs:84` `card_menu`): Hide theme unless the card is the pick, which
    /// keeps its place, and Move to Trash… for a theme with a file. The right-click menu and VoiceOver's actions are both
    /// made from it.
    enum MenuEntry: Hashable { case hide, trash }

    var menu: [MenuEntry] { (isPicked ? [] : [.hide]) + (path == nil ? [] : [.trash]) }
}

@MainActor
struct ThemeShelves {
    nonisolated static let collapsed = 4
    let hidden: [String]
    let shelves: [ThemeAppearance]
    private let count: Int
    private let listed: [ThemeAppearance: [ThemeCardEntry]]
    private let known: [ThemeCardEntry]

    private static let builtIns = ThemeLibrary.bundled.themes.map { ThemeCardEntry(theme: $0, value: $0.name) }

    /// Build a single snapshot for the filter count, visible cards, keyboard navigation and VoiceOver.
    init(model: SettingsModel, filter: String) {
        let hidden = model.value("hidden_themes").array?.compactMap(\.string) ?? []
        self.hidden = hidden
        switch model.value("theme_mode").string {
        case "dark": shelves = [.dark]
        case "light": shelves = [.light]
        default: shelves = [.dark, .light]
        }
        let store = ThemeStore.shared
        let kinds = shelves
        let picks = Dictionary(uniqueKeysWithValues: kinds.map { kind in
            let raw = model.value(Self.key(kind)).string?.trimmingCharacters(in: .whitespaces) ?? ""
            return (kind, raw.hasPrefix("~/") ? (raw as NSString).expandingTildeInPath : raw)
        })
        let yours = store.userThemes.compactMap { summary -> ThemeCardEntry? in
            guard let kind = summary.appearance else { return nil }
            // In a fixed mode an import can be the pick even when its own appearance differs.
            guard kinds.contains(kind) || !hidden.isEmpty || picks.values.contains(where: {
                $0 == summary.path || $0 == summary.id || summary.name.caseInsensitiveCompare($0) == .orderedSame
            }), let theme = store.userTheme(summary) else { return nil }
            return ThemeCardEntry(theme: theme, value: summary.id, path: summary.path, newer: summary.newer)
        }
        known = Self.builtIns + yours
        var count = 0
        var listed: [ThemeAppearance: [ThemeCardEntry]] = [:]
        for kind in shelves {
            let pick = picks[kind] ?? ""
            // A path may hold several variants. Only the first matching card is the pick.
            let selected = yours.first { $0.matchesPick(pick) } ?? Self.builtIns.first { $0.matchesPick(pick) }
            var cards: [ThemeCardEntry] = []
            for var card in known {
                card.isPicked = card.id == selected?.id
                guard card.theme.appearance == kind || (card.isPicked && kinds.count == 1) else { continue }
                if !hidden.isEmpty, !card.isPicked,
                    model.host.themeHidden(card.hideValue) ?? hidden.contains(where: card.matchesPick) { continue }
                count += 1
                guard filter.isEmpty || card.theme.name.localizedCaseInsensitiveContains(filter)
                    || card.theme.family?.name.localizedCaseInsensitiveContains(filter) == true else { continue }
                if card.isPicked { cards.insert(card, at: 0) } else { cards.append(card) }
            }
            listed[kind] = cards
        }
        self.listed = listed
        self.count = count
    }

    func cards(appearance: ThemeAppearance) -> [ThemeCardEntry] { listed[appearance] ?? [] }

    /// "Filter 60 themes": how many there are to filter, the hidden ones apart.
    var filterPlaceholder: String {
        count == 0
            ? Words.text("settings-appearance-filter-themes", fallback: "Filter themes")
            : Words.text("settings-appearance-filter-themes-count", ["count": .whole(count)], fallback: "Filter \(count) theme\(count == 1 ? "" : "s")")
    }

    /// The setting a shelf's pick is written to.
    static func key(_ appearance: ThemeAppearance) -> String { appearance == .dark ? "theme" : "theme_light" }

    /// Shorten a family name only when there is one version of its kind.
    private static let labels: [String: String] = {
        let groups = Dictionary(grouping: builtIns, by: { $0.theme.family?.name })
        var labels: [String: String] = [:]
        for (family, cards) in groups {
            guard let family else { continue }
            for group in Dictionary(grouping: cards, by: { $0.theme.appearance }).values where group.count == 1 {
                labels[group[0].theme.id] = family
            }
        }
        return labels
    }()

    func label(_ theme: Theme) -> String { Self.labels[theme.id] ?? theme.name }

    func kind(ofHidden value: String) -> (name: String, kind: String?) {
        guard let card = known.first(where: { $0.matchesPick(value) }) else { return (value, nil) }
        let kind = card.theme.appearance == .dark
            ? Words.text("settings-appearance-dark", fallback: "Dark") : Words.text("settings-appearance-light", fallback: "Light")
        return (label(card.theme), kind)
    }
}
