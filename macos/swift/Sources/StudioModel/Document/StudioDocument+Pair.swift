// The theme's two appearances: showing the other one, which makes a single theme a pair (Add Appearance,
// `studio/commit.rs`), and a copy brought up to date with the theme it was copied from (Update from,
// `studio/update_from.rs`). The rules are core's (`StudioFiles`); the draft takes the answer as one undoable step.

import DesignSystem
import Foundation

extension StudioDocument {
    /// The appearance a theme of one appearance lacks; `nil` for a pair, a newer file, or when there are no core rules to make one.
    public var missingAppearance: ThemeAppearance? {
        guard environment.files != nil, file.versions.isEmpty, !isNewer else { return nil }
        return theme.appearance == .light ? .dark : .light
    }

    /// Whether `show` can show it.
    public func offers(_ appearance: ThemeAppearance) -> Bool {
        appearance == self.appearance || version(for: appearance) != nil || missingAppearance == appearance
    }

    /// The version named for the appearance, else the first that states it.
    private func version(for appearance: ThemeAppearance) -> String? {
        file.versions.first { $0 == appearance.rawValue } ?? file.versions.first { file.appearance(in: $0) == appearance }
    }

    /// Shows the theme's dark or light version, made on the spot when it has none: it then follows the other one.
    public func show(_ appearance: ThemeAppearance) {
        guard appearance != self.appearance else { return }
        if missingAppearance == appearance { addAppearance(appearance) } else if let version = version(for: appearance) { switchVersion(to: version) }
    }

    public func switchVersion(to version: String) {
        guard file.versions.contains(version) else { return }
        shown = version
        refresh()
    }

    /// Makes the single theme a pair: what it is becomes one appearance, and `to` is added and follows it.
    public func addAppearance(_ to: ThemeAppearance) {
        guard let files = environment.files, missingAppearance != nil else { return }
        let id = file.id ?? files.newID(name: name, itself: subject.url)
        do {
            // The start as the theme is now: its background may have made it light or dark since.
            var single = recipe.start
            single.state(appearance)
            let start = try ThemeFile(parsing: files.addAppearance(single.json(), dark: to == .dark, id: id))
            try take(StudioText.undoAddAppearance, recipe.paired(start: start, lead: appearance.rawValue, added: to.rawValue))
            switchVersion(to: to.rawValue)
        } catch {
            notice = .failed(StudioText.addFailed)
        }
    }

    /// The sheet's rows: what changed in the source since the base was copied.
    public func updateRows() -> UpdateCheck? {
        coreCalls.updateChecks += 1
        guard let files = environment.files, let check = try? files.updateCheck(file.json(), shown: shown), check.state == .changed else { return nil }
        update = check
        return check
    }

    /// Replace the base under the shown version by a fresh copy of its source, as one step. Your own values stay.
    public func applyUpdate() {
        guard let files = environment.files, let text = try? files.updateApply(file.json(), shown: shown), let made = try? ThemeFile(parsing: text) else { return }
        do {
            try replace(StudioText.undoUpdateFrom, with: made)
            updateKey = nil
            refreshUpdate()
        } catch {
            problem = Self.reason(error)
        }
    }
}
