// How the theme file comes about: the file it starts from, the few settings and the values set by hand, for each appearance.
// The file is always made anew from these, so a setting put back leaves the file as it was. The start is the theme as it was
// opened, and what is saved is the file alone: a theme opened again has its settings at rest.

import DesignSystem

struct Recipe: Equatable, Sendable {
    /// One appearance's: what is set, and the values set by hand by token (empty: the start's own value is taken out).
    struct Part: Equatable, Sendable {
        var settings = RecipeSettings()
        var byHand: [String: String] = [:]
    }

    var start: ThemeFile
    private var parts: [String: Part] = [:]
    /// The appearance that takes the other one's settings until it is changed itself.
    private(set) var follower: String?

    init(start: ThemeFile) { self.start = start }

    /// `version` is nil for a theme of one appearance.
    func part(of version: String?) -> Part {
        if let version, version == follower, let lead = start.versions.first(where: { $0 != version }) {
            return Part(settings: part(of: lead).settings.turned(light: version == "light"))
        }
        return parts[version ?? ""] ?? Part()
    }

    mutating func change(_ version: String?, _ change: (inout Part) -> Void) {
        var part = part(of: version)
        change(&part)
        if version == follower { follower = nil }
        parts[version ?? ""] = part
    }

    /// The theme of one appearance as a pair, `start` its file with both: `lead` keeps what was set, `added` follows it.
    func paired(start: ThemeFile, lead: String, added: String) -> Recipe {
        var pair = Recipe(start: start)
        pair.parts[lead] = part(of: nil)
        pair.follower = added
        return pair
    }

    /// The file: the start, with what the settings give for its resolved `tokens`, and over that what was set by hand.
    func file(tokens: (String?) throws -> ThemeTokens) rethrows -> ThemeFile {
        var file = start
        for version in start.versions.isEmpty ? [nil] : start.versions.map(Optional.some) {
            let part = part(of: version)
            guard part != Part() else { continue }
            var values = part.settings == RecipeSettings() ? [:] : part.settings.values(on: try tokens(version))
            values.merge(part.byHand) { _, byHand in byHand }
            // A theme of one version is what its background makes it: the interface is worked out for that appearance. The
            // two versions of a pair keep theirs, whatever their background.
            if version == nil, let background = part.settings.background, background.isLight != RGB(try tokens(nil).terminal.background).isLight {
                file.state(background.isLight ? .light : .dark)
            }
            for (token, value) in values { file.set(token, value.isEmpty ? nil : value, version: version) }
        }
        return file
    }
}
