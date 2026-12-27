// The Studio window's state above one document: which theme is open, what saving, opening another and closing
// do when there are edits, and the name being typed for a copy that has no file yet. Questions are the system's
// sheets (`StudioQuestions`); everything about the theme itself is the document's.

import AppKit
import DesignSystem
import Observation
import StudioModel

public enum StudioTab: String, CaseIterable, Identifiable, Sendable {
    case theme, window, fine
    public var id: Self { self }
}

@MainActor @Observable
public final class StudioSession {
    public private(set) var document: StudioDocument
    /// The inspector's tab.
    public var tab = StudioTab.theme
    /// The New Theme sheet, open on one of its two ways.
    public var making: NewThemeStart?
    /// The name field has the keyboard and waits for a name.
    public var renaming = false
    /// What the name field holds while it is typed in: Save takes it without a Return.
    var typedName: String?
    /// The theme has edits, or its name field has: Save has something to do.
    var hasEdits: Bool { document.isDirty || typedName.map { !$0.trimmingCharacters(in: .whitespaces).isEmpty && $0 != document.name } == true }
    /// The Update from… sheet is up.
    public var showsUpdate = false
    /// The Versions sheet (Browse All Versions…) is up.
    public var showsVersions = false
    /// Save was asked of a copy with no name of its own yet: the name is being asked for first.
    private var savingAfterRename = false
    @ObservationIgnored public weak var window: NSWindow?
    /// The panel and pasteboard Export JSON and Copy JSON use.
    @ObservationIgnored public var outputs = StudioOutputs.system
    @ObservationIgnored let environment: StudioEnvironment
    @ObservationIgnored let store: ThemeStore

    /// Opens on `theme`, the one in use: its own file is edited in place, anything else as a copy.
    public init(theme: String, environment: StudioEnvironment, store: ThemeStore = .shared) throws {
        (self.environment, self.store) = (environment, store)
        document = try StudioDocument.open(theme: theme, environment: environment, store: store)
    }

    // MARK: Opening

    /// The person's own themes, by name and file: a theme of two appearances once.
    public var ownThemes: [ThemeChoice] {
        store.userThemes.reduce(into: []) { list, theme in
            guard let path = theme.path, theme.error == nil, !list.contains(where: { $0.value == path }) else { return }
            list.append(ThemeChoice(name: store.userThemes.count { $0.path == path } > 1 ? family(at: path) ?? theme.name : theme.name, value: path))
        }
    }

    private func family(at path: String) -> String? {
        (try? environment.folder.read(URL(fileURLWithPath: path))).flatMap { try? ThemeFile(parsing: $0) }?.name
    }

    /// What a new theme can start from: the person's own, then the app's with the ones most people know first.
    var startingThemes: [StartingTheme] {
        let own = store.userThemes.compactMap { summary in
            store.userTheme(summary).map { StartingTheme(choice: ThemeChoice(name: summary.name, value: summary.id), theme: $0, isOwn: true) }
        }
        let rank = { StartingTheme.known.firstIndex(of: $0) ?? StartingTheme.known.count }
        let builtins = environment.library.themes.map { StartingTheme(choice: ThemeChoice(name: $0.name, value: $0.name), theme: $0, isOwn: false) }
        return own + builtins.sorted { rank($0.choice.name) < rank($1.choice.name) }
    }

    /// `name`, or with a number when a theme has it already.
    func freeName(_ name: String) -> String {
        let taken = Set((store.userThemes.map(\.name) + ownThemes.map(\.name) + environment.library.themes.flatMap { [$0.name, $0.family?.name ?? $0.name] }).map { $0.lowercased() })
        return ([name] + (2...99).map { "\(name) \($0)" }).first { !taken.contains($0.lowercased()) } ?? name
    }

    /// Opens another theme by its name, asking about unsaved edits first.
    public func open(_ name: String) async {
        await switchTo(name) { try StudioDocument.open(theme: name, environment: self.environment, store: self.store) }
    }

    /// One of the person's themes, by its file.
    public func open(_ own: ThemeChoice) async {
        await switchTo(own.name) { try StudioDocument.open(file: URL(fileURLWithPath: own.value), environment: self.environment, store: self.store) }
    }

    /// A new theme from two colours, with the name the person gave it.
    public func openNew(background: RGB, accent: RGB, name: String? = nil) async {
        await switchTo(name ?? StudioNames.untitled) {
            try StudioDocument.new(background: background, accent: accent, name: name, environment: self.environment, store: self.store)
        }
    }

    /// A copy of a theme to start from: a built-in by its name, one of the person's by its id or file.
    public func newFrom(_ choice: ThemeChoice, name: String? = nil) async {
        await switchTo(name ?? StudioNames.untitled(from: choice.name)) {
            try StudioDocument.copy(of: choice.value, display: choice.name, name: name, environment: self.environment, store: self.store)
        }
    }

    private func switchTo(_ next: String, _ make: () throws -> StudioDocument) async {
        guard await settleEdits(opening: next) else { return }
        do { replace(with: try make()) } catch { document.fail(StudioWords.openFailed) }
    }

    private func replace(with next: StudioDocument) {
        document.close()
        document = next
        store.preview = next.themePreview
        (renaming, savingAfterRename) = (false, false)
    }

    // MARK: Saving

    public func save() async {
        takeTypedName()
        if !document.isNamed {
            // The name is asked for where it is kept: in the Theme tab.
            (tab, savingAfterRename, renaming) = (.theme, true, true)
            return
        }
        await write()
    }

    /// The name field was left: what was typed is kept, and a save that waited for the name is let go.
    func leaveName() {
        (renaming, savingAfterRename) = (false, false)
        takeTypedName()
    }

    private func takeTypedName() {
        if let typedName, typedName != document.name { document.rename(typedName) }
        typedName = nil
    }

    /// The name was typed. A copy waiting to be saved is saved now.
    public func finishRenaming(_ name: String) async {
        renaming = false
        document.rename(name)
        let saves = savingAfterRename
        savingAfterRename = false
        if saves { await write() }
    }

    private func write(overwriting: Bool = false, replacing: Bool = false) async {
        do {
            try document.save(overwriting: overwriting, replacing: replacing)
        } catch SaveError.changedOnDisk {
            if await StudioQuestions.changedOnDisk(name: document.name, on: window) { await write(overwriting: true) }
        } catch SaveError.exists(let name) {
            if await StudioQuestions.exists(name: name, on: window) { await write(replacing: true) }
        } catch {
            document.report(error)
        }
    }

    /// Duplicate (⇧⌘S): a copy under a free name, in a file of its own, which the window goes on editing.
    public func duplicate() {
        do { replace(with: try document.duplicate()) } catch {
            document.fail(StudioWords.copyFailed((error as? LocalizedError)?.errorDescription ?? "\(error)"))
        }
    }

    /// The Preview chip's Use: the theme is made the pick of its appearance, saving first when there is something to save.
    public func use() async {
        if hasEdits || document.subject.url == nil {
            await save()
            guard !document.isDirty, !renaming, document.subject.url != nil else { return }
        }
        document.use()
    }

    /// Update from…: the sheet lists what changed in the source since the base was copied.
    public func askUpdate() { showsUpdate = document.updateRows() != nil }

    public func applyUpdate() {
        document.applyUpdate()
        showsUpdate = false
    }

    public func trash() async {
        guard document.subject.url != nil, await StudioQuestions.trash(name: document.name, on: window) else { return }
        if (try? document.trash()) != nil, let next = try? StudioDocument.open(theme: store.shownPick, environment: environment, store: store) {
            replace(with: next)
        }
    }

    // MARK: Closing

    /// Whether the window may close: asks about unsaved edits and puts the person's own pick back in every window.
    public func requestClose() async -> Bool {
        guard await settleEdits() else { return false }
        document.close()
        return true
    }

    /// Asks what to do with unsaved edits; `true` when the caller may go on (saved, or dropped).
    private func settleEdits(opening: String? = nil) async -> Bool {
        takeTypedName()
        guard document.isDirty else { return true }
        switch await StudioQuestions.unsaved(name: document.name, opening: opening, on: window) {
        case .cancel: return false
        case .discard: return true
        case .save:
            await save()
            return !document.isDirty
        }
    }
}
