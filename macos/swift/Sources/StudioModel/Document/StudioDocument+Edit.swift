// Changing the draft: one of the few settings, a single value set by hand or put back, a rename, undo and redo, revert to
// saved. A change is resolved before it is taken; one Rust refuses (an unknown name, a loop) leaves the draft as it was and
// says why (`problem`).

import DesignSystem
import Foundation

extension StudioDocument {
    /// The version the recipe knows the shown appearance by.
    private var version: String? { shown.flatMap { file.versions.contains($0) ? $0 : nil } }

    // MARK: The few settings

    /// The shown appearance's settings.
    public var settings: RecipeSettings { recipe.part(of: version).settings }
    /// The shown appearance takes its settings from the other one until it is changed itself.
    public var follows: Bool { version != nil && recipe.follower == version }

    public func change(_ setting: ThemeSetting, _ change: (inout RecipeSettings) -> Void) {
        attempt(StudioText.undoChange(StudioText.setting(setting)), merging: true) {
            $0.change(version) { part in
                change(&part.settings)
                if let token = setting.token { part.byHand[token] = nil }
            }
        }
    }

    // MARK: Single values

    /// Sets `token` to a colour or an expression. Empty puts it back to what the settings and the core's rules give.
    /// Returns whether the draft took it.
    @discardableResult
    public func set(_ token: String, to text: String) -> Bool {
        let value = text.trimmingCharacters(in: .whitespaces)
        if value.isEmpty { return reset([token]) }
        if token.hasPrefix("metrics."), Double(value.replacingOccurrences(of: "px", with: "")) == nil {
            problem = StudioText.notPixels(token, value)
            return false
        }
        return attempt(StudioText.undoChange(token), merging: true) { $0.change(version) { $0.byHand[token] = value } }
    }

    @discardableResult
    public func reset(_ tokens: [String]) -> Bool {
        let label = tokens.count == 1 ? StudioText.undoReset(tokens[0]) : StudioText.undoResetAll
        return attempt(label) { recipe in
            let start = recipe.start
            recipe.change(version) { part in
                for token in tokens {
                    // A value the file was opened with is taken out; one set since, or a setting's, is let go.
                    let own = start.own(token, in: version) != nil && (part.byHand[token] ?? "").isEmpty
                    part.byHand[token] = own ? "" : nil
                }
            }
        }
    }

    /// The shown appearance's values set one by one: not the ones the few settings decide.
    public var byHand: [String] {
        let part = recipe.part(of: version)
        return groups.flatMap(\.tokens).filter { token in
            if let value = part.byHand[token] { return !value.isEmpty }
            return !RecipeSettings.tokens.contains(token) && file.own(token, in: version) != nil
        }
    }

    /// Core's way out for a token that is hard to read on its background.
    public func contrastFix(for token: String) -> ContrastFix? {
        contrast.issues.first { $0.check.fg == token && $0.fix?.token == token }?.fix
    }

    // MARK: The whole theme

    public func rename(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isNamed = true
        attempt(StudioText.undoRename, merging: true) { $0.start.name = trimmed }
    }

    public var undoLabel: String? { history.undoLabel }
    public var redoLabel: String? { history.redoLabel }
    public var undoDepth: Int { history.undoDepth }
    public var redoDepth: Int { history.redoDepth }

    public func undo() { history.undo().map(load) }
    public func redo() { history.redo().map(load) }

    public func revertToSaved() { _ = try? replace(StudioText.undoRevert, with: saved) }

    /// Takes another file as one step, with the settings at rest on it.
    func replace(_ label: String, with file: ThemeFile) throws { try take(label, Recipe(start: file)) }

    /// Takes `next` when Rust resolves the file it makes; throws Rust's reason otherwise.
    func take(_ label: String, merging: Bool = false, _ next: Recipe) throws {
        guard next != recipe else { return }
        let made = try file(of: next)
        let resolved = try resolve(made)
        (recipe, file, notice, problem) = (next, made, nil, nil)
        history.record(label, next, merging: merging)
        apply(resolved)
    }

    @discardableResult
    private func attempt(_ label: String, merging: Bool = false, _ change: (inout Recipe) -> Void) -> Bool {
        var next = recipe
        change(&next)
        do {
            try take(label, merging: merging, next)
            return true
        } catch {
            problem = Self.reason(error)
            return false
        }
    }

    static func reason(_ error: Error) -> String { (error as? LocalizedError)?.errorDescription ?? "\(error)" }

    private func load(_ recipe: Recipe) {
        guard let made = try? file(of: recipe) else { return }
        (self.recipe, file, problem) = (recipe, made, nil)
        refresh()
    }
}
