// What the settings window shows and does, as one observable value: the schema, the values the backend holds,
// which page is open and what is searched. Views read it and call back; nothing in it draws. A write goes to the
// backend, which answers through its observation, so a change made anywhere (the file, another window) lands
// the same way as one made here.

import FontPickerModel
import Observation

@MainActor @Observable
public final class SettingsModel {
    /// The page Changed shows is not a section of the schema: it lists the others' rows.
    public static let changedID = "changed"
    /// The core's id of the page of what terminals start with (the start folder, environment, git identity, agent logins).
    public static let startID = "profile"
    /// The Components page is not in the schema either: it is drawn from the controls themselves.
    public static let componentsID = "components"

    public let schema: SettingsSchema
    public let backend: any SettingsBackend
    public let host: any SettingsHost
    /// Every value at once, for what depends on all of them (the search, Changed). A row reads `value(_:)`, so that a
    /// change draws the rows that show it again and not the whole page.
    public private(set) var values: [String: JSONValue]
    @ObservationIgnored private var cells: [String: SettingCell] = [:]
    /// The pages the nav lists (nil: all) and how many rows Changed counts: kept, so the nav is drawn again when they move.
    private var shownSections: Set<String>?
    public private(set) var changedCount = 0
    /// What the fonts folder holds, kept here so that what is drawn with a custom font, or names one, is drawn again when it changes.
    public private(set) var fontFolder: FontFolderState
    /// The first page's fields and the Import page's open card: pages with state of their own.
    public let profile: ProfileDraft
    public let importDraft: ImportDraft
    /// The open page: a section id or `changed`.
    public var selection: String
    public var query = ""
    /// What the Appearance page's theme filter box holds. The window's, not the page's: it stays through a visit to another
    /// page, as GPUI's does (`settings_window/mod.rs:177`, `sections/theme_picker/mod.rs:57`), and the control folder's
    /// `theme-cards` reads the box the cards are narrowed by, not a filter of its own.
    public var themeFilter = ""
    /// The query a section was opened under: the page shows that section, its matches still marked, until the query changes.
    public private(set) var browsing: String?
    /// The font an open font picker is looking at; the Fonts page's scene shows it instead of the settings' own.
    public var fontPreview: FontPreview?
    /// A row to bring into view and mark for a moment, after a search result was chosen.
    public private(set) var revealed: String?
    /// The Extensions page's state, made once the first time the page asks (nil where the host has none).
    @ObservationIgnored public private(set) lazy var probesModel = host.probes.map { ProbesModel(backend: $0) }
    @ObservationIgnored private var observation: SettingsObservation?
    @ObservationIgnored private let searcher: any SettingsSearching
    /// Core's rules for a recorded shortcut; `nil` leaves the recorder to its own plain rule.
    @ObservationIgnored public let shortcuts: (any ShortcutChecking)?
    /// A recorder row started or stopped recording: the global hotkey is held off while it has the keys.
    @ObservationIgnored public var onRecording: ((Bool) -> Void)?
    /// Why the global hotkey set now did not register with the system (`hotkey::error`); nil when it did or none is set.
    /// Opens the Theme Studio (the button beside Import theme).
    @ObservationIgnored public var openStudio: (() -> Void)?
    @ObservationIgnored public var hotkeyError: (() -> String?)?
    /// What macOS allows for notifications and what the last test came to; the app keeps it and `refreshNotify` reads it again.
    public var notifyStatus = NotifyStatus()
    @ObservationIgnored public var refreshNotify: (() -> Void)?
    /// Zen mode is on: the windows show less than these settings say, and a page with a row it overrides says so.
    public var zenOn = false
    /// The Settings window is on screen (true where there is no window: a test, a specimen). The window is kept when it
    /// closes, so a page's watches follow this, not the page's own life: they end when it closes and start when it opens.
    public var windowShown = true
    /// Leaves Zen mode (the note's button).
    @ObservationIgnored public var leaveZen: (() -> Void)?

    public init(
        schema: SettingsSchema = .bundled, backend: any SettingsBackend, host: any SettingsHost,
        searcher: (any SettingsSearching)? = nil, shortcuts: (any ShortcutChecking)? = nil,
        selection: String = "appearance"
    ) {
        (self.schema, self.backend, self.host, self.selection) = (schema, backend, host, selection)
        self.shortcuts = shortcuts
        profile = ProfileDraft(host: host)
        importDraft = ImportDraft(host: host)
        self.searcher = searcher ?? SchemaSearch(schema: schema)
        values = backend.values
        fontFolder = backend.fontFolder
        observation = backend.observe { [weak self] in self?.take() }
        takeDerived()
    }

    /// Takes what the backend holds now, touching only what moved.
    private func take() {
        let fresh = backend.values
        if fresh == values {
            // Something the values go with moved (a theme file, the feature switches): every reader looks again.
            values = fresh
            cells.values.forEach { $0.revision += 1 }
        } else {
            values = fresh
            for (key, cell) in cells where cell.value != fresh[key] { cell.value = fresh[key] }
        }
        if fontFolder != backend.fontFolder { fontFolder = backend.fontFolder }
        takeDerived()
    }

    private func takeDerived() {
        let sections = host.shownSections()
        if sections != shownSections { shownSections = sections }
        let count = changedEntries.count
        if count != changedCount { changedCount = count }
    }

    // MARK: Values

    public func value(_ key: String) -> JSONValue { held(key) ?? schema.defaults[key] ?? .null }

    private func held(_ key: String) -> JSONValue? {
        if let cell = cells[key] {
            _ = cell.revision
            return cell.value
        }
        let cell = SettingCell(backend.values[key])
        cells[key] = cell
        return cell.value
    }

    /// Whether the row shows now (`visibleWhen`).
    public func isShown(_ entry: SettingsSchema.Entry) -> Bool { entry.isShown { held($0) } }

    public func set(_ key: String, _ value: JSONValue) { backend.set(key, to: value) }

    public func isChanged(_ key: String) -> Bool { value(key) != (schema.defaults[key] ?? .null) }

    public func isChanged(_ entry: SettingsSchema.Entry) -> Bool { entry.keys.contains(where: isChanged) }

    public func reset(_ entry: SettingsSchema.Entry) { backend.reset(entry.keys) }

    public func resetAll() { backend.reset(changedKeys) }

    /// Every key that differs from its default: what Reset all puts back, and what its question counts.
    public var changedKeys: [String] { changedEntries.flatMap(\.entry.keys).filter(isChanged) }
    public var changedKeyCount: Int { changedKeys.count }

    // MARK: Pages

    public struct Located: Identifiable, Equatable {
        public let section: SettingsSchema.Section
        public let group: SettingsSchema.Group
        public let entry: SettingsSchema.Entry
        public var id: String { entry.id }
    }

    /// The rows that differ from their default and show now, in page order: what the Changed page lists.
    public var changedEntries: [Located] {
        // Core decides which rows differ and show (`Values::changed_rows`); the model's own rule is for a build without it.
        if let rows = backend.changedRows() {
            _ = values
            return rows.compactMap { row in
                guard let section = schema.sections.first(where: { $0.id == row.section }) else { return nil }
                return section.groups.lazy.compactMap { group in
                    group.entries.first { $0.id == row.entry }.map { Located(section: section, group: group, entry: $0) }
                }.first
            }
        }
        return schema.sections.flatMap { section in
            section.groups.flatMap { group in
                group.entries.filter { isChanged($0) && $0.isShown(values: values) && !isBlock($0) }
                    .map { Located(section: section, group: group, entry: $0) }
            }
        }
    }

    /// A row that is a scene or a record list, never "changed".
    private func isBlock(_ entry: SettingsSchema.Entry) -> Bool {
        switch entry.control {
        case .preview, .panel: true
        default: false
        }
    }

    /// Sections in nav order, the first page (above the list, with no heading) apart.
    public var navSections: [SettingsSchema.Section] {
        schema.sections.filter { $0.id != Self.startID && $0.id != Self.changedID && shownSections?.contains($0.id) ?? true }
    }

    /// The Components page is on for this build and these settings (the `components` feature flag): a developer page in the nav.
    public var showsComponents: Bool { shownSections?.contains(Self.componentsID) ?? false }

    public var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    /// The results list is the page: a search runs and no section was picked under it.
    public var showsResults: Bool { isSearching && browsing != query }

    public var hits: [SearchHit] { isSearching ? searcher.search(query, values: values) : [] }

    /// What the settings index finds for `text` without touching the window's own search (the command palette's).
    public func find(_ text: String) -> [SearchHit] { searcher.search(text, values: values) }

    /// How many results each section holds, for the nav's counts while a search runs.
    public var hitCounts: [String: Int] { Dictionary(hits.map { ($0.section, 1) }, uniquingKeysWith: +) }

    // MARK: Moving

    /// Opens a page. Under a running search the page opens with the matches marked, until the search changes.
    public func show(_ section: String) {
        selection = section
        revealed = nil
        browsing = isSearching ? query : nil
    }

    /// Opens the page of a search result and marks the row, as choosing it in the results list does.
    public func jump(to hit: SearchHit) {
        query = ""
        browsing = nil
        selection = hit.section
        revealed = hit.entry.id
    }

    /// Opens the page of the row `id` and marks it (the command palette's setting result, which names no search).
    public func reveal(_ id: String) {
        guard let found = schema.entry(id) else { return }
        query = ""
        browsing = nil
        selection = found.section.id
        revealed = id
    }

    public func clearReveal() { revealed = nil }
}

/// One key's value, observed apart from the others.
@MainActor @Observable
private final class SettingCell {
    var value: JSONValue?
    var revision = 0

    init(_ value: JSONValue?) { self.value = value }
}
