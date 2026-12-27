// The theme under edit, as one observable: what it is made of (`Recipe`), the file that comes to and the file as last saved,
// the appearance of a pair that is shown, what the draft resolves to (Rust's answer, not ours), and the undo history. Edits
// go through `StudioDocument+Edit`; every one is resolved first, and one Rust refuses is not taken, so the
// preview never shows a broken theme. Every window previews the resolved draft through `ThemeStore.preview`.

import DesignSystem
import Foundation
import Observation

@MainActor @Observable
public final class StudioDocument {
    var recipe: Recipe
    public internal(set) var file: ThemeFile
    public internal(set) var saved: ThemeFile
    public internal(set) var subject: ThemeSubject
    /// The person gave it its name: a new theme that has one counts as unsaved work, and Save does not ask for it.
    public internal(set) var isNamed: Bool
    /// Made here from two colours, with no theme under it to go back to.
    public internal(set) var isFromScratch = false
    /// The version of a pair being edited ("light", "dark"); `nil` for one theme.
    public internal(set) var shown: String?
    public internal(set) var tokens: ThemeTokens
    /// Why the last value was not taken.
    public internal(set) var problem: String?
    public internal(set) var notice: StudioNotice?
    /// What reading the file had to do (made with a newer Wormhole, entries skipped), when the core is there to say.
    public internal(set) var report: StudioFileRead?
    /// Whether the theme it was copied from has changed since (Update from), kept while the base stays the same.
    public internal(set) var update = UpdateCheck()
    /// Core's contrast for the draft as the window shows it, asked once per change.
    public internal(set) var contrast = ContrastReport()
    @ObservationIgnored var updateKey: String?
    /// Whether the app shows this theme now (see `refreshInUse`), and the pick that was asked of.
    public internal(set) var inUse = true
    @ObservationIgnored var shownPick = ""
    /// What the file looked like on disk when it was read or last written: a write over another is asked about.
    @ObservationIgnored var disk: String?
    /// How often the core was asked since the draft was opened (`studio-perf`).
    @ObservationIgnored public internal(set) var coreCalls = StudioCoreCalls()
    /// Observed: the toolbar's Undo and Redo read their step's name and whether there is one from it.
    var history: UndoStack<Recipe>
    @ObservationIgnored var theme: Theme
    /// What the start of the recipe resolves to, by version: what the settings are worked out on.
    @ObservationIgnored private var startTokens: (file: ThemeFile, tokens: [String: ThemeTokens])
    @ObservationIgnored let workspace: DraftWorkspace
    @ObservationIgnored let environment: StudioEnvironment
    @ObservationIgnored let store: ThemeStore
    /// Every token in the catalogue's order, by group (`TokenGroup.all`).
    @ObservationIgnored public let groups: [TokenGroup]

    /// `named`: the person chose the name.
    public init(
        file: ThemeFile, subject: ThemeSubject, named: Bool = false, disk: String? = nil, shown: String? = nil, environment: StudioEnvironment,
        store: ThemeStore, report: StudioFileRead? = nil
    ) throws {
        let version = shown ?? file.versions.first
        let contrast = store.increaseContrast
        let workspace = try DraftWorkspace(
            resolver: environment.resolver, folder: environment.folder, editing: subject.url,
            look: environment.library.defaultLook)
        let first = try workspace.resolve(file, version: version, increaseContrast: contrast)
        coreCalls.resolves = 1
        let tokens = first.tokens(increaseContrast: contrast), recipe = Recipe(start: file)
        (self.recipe, self.file, saved, self.subject, self.disk, self.shown) = (recipe, file, file, subject, disk, version)
        (self.environment, self.store, self.workspace, isNamed) = (environment, store, workspace, named || subject.url != nil)
        (history, theme, self.tokens, self.report, startTokens) = (UndoStack(start: recipe), first, tokens, report, (file, [:]))
        groups = TokenGroup.all(library: environment.library, syntaxKeys: tokens.syntaxKeys)
        store.preview = first
        refreshUpdate()
        refreshContrast()
        refreshInUse()
    }

    public var name: String { file.name ?? "" }
    /// The theme it was copied from, or that it extends; nil for one that stands on nothing.
    public var origin: String? {
        [update.from, file.baseSource(in: shown)?.from, file.extends].compactMap { $0 }.first { !$0.isEmpty }
    }
    public var isDirty: Bool { file != saved || (isNamed && subject.url == nil) }
    public var appearance: ThemeAppearance { theme.appearance }
    public var increaseContrast: Bool { store.increaseContrast }
    /// The resolved draft, to show in every window (after another theme was opened).
    public var themePreview: Theme { theme }

    /// Puts the person's own pick back in every window: the Studio is closing.
    public func close() { store.preview = nil }

    /// Resolves again, because something outside the file changed (Increase Contrast, a version shown).
    public func refresh() {
        if let resolved = try? resolve(file) { apply(resolved) }
    }

    /// What `file` works out to as the window shows it (the version shown, the contrast in force); throws core's reason.
    func resolve(_ file: ThemeFile) throws -> Theme {
        coreCalls.resolves += 1
        return try workspace.resolve(file, version: shown, increaseContrast: store.increaseContrast)
    }

    /// The file `recipe` makes. The settings are worked out on the colours of the plain contrast, whatever is in force.
    func file(of recipe: Recipe) throws -> ThemeFile {
        if startTokens.file != recipe.start { startTokens = (recipe.start, [:]) }
        return try recipe.file { version in
            if let known = startTokens.tokens[version ?? ""] { return known }
            coreCalls.resolves += 1
            let tokens = try workspace.resolve(recipe.start, version: version, increaseContrast: false).tokens()
            startTokens.tokens[version ?? ""] = tokens
            return tokens
        }
    }

    func apply(_ resolved: Theme) {
        theme = resolved
        tokens = resolved.tokens(increaseContrast: store.increaseContrast)
        store.preview = resolved
        refreshUpdate()
        refreshContrast()
    }

    /// Asks core for every pair of the draft and the ones that fall short; none without the core (a test).
    func refreshContrast() {
        coreCalls.contrasts += 1
        contrast = (try? environment.files?.contrast(file.json(), shown: shown, increaseContrast: store.increaseContrast)) ?? ContrastReport()
    }

    /// Made with a newer Wormhole than this one: saving would lose what it does not know, so it is never written back.
    public var isNewer: Bool { report?.newer == true }

    /// Asks whether the base under the shown version still matches its source, when the base (or the version) changed.
    func refreshUpdate() {
        let key = file.baseSource(in: shown).map { "\($0.from)|\($0.copied ?? "")|\(shown ?? "")" }  // text: a key to compare, never shown
        guard key != updateKey else { return }
        updateKey = key
        coreCalls.updateChecks += 1
        update = key == nil ? UpdateCheck() : ((try? environment.files?.updateCheck(file.json(), shown: shown)) ?? UpdateCheck())
    }
}
