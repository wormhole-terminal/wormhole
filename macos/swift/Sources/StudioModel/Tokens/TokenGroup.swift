// Every value a theme has, in the groups Fine-Tune lists: the terminal's own colours first, then the catalogue's groups in its
// order (the metrics as "Shape"), then code. The catalogue comes from core through the bundled dump.

import DesignSystem

public struct TokenGroup: Sendable, Equatable, Identifiable {
    public let name: String
    public let tokens: [String]
    public var id: String { name }

    static let terminalColors = ["terminal.background", "terminal.foreground", "terminal.cursor", "terminal.cursor_text", "terminal.selection_background", "terminal.selection_foreground"]
    static let ansi = (0..<16).map { "terminal.ansi.\($0)" }

    /// Every group. `syntaxKeys` are the keys a theme styles.
    static func all(library: ThemeLibrary = .bundled, syntaxKeys: [String]) -> [TokenGroup] {
        var groups = [TokenGroup(name: "Terminal", tokens: terminalColors + ansi)]  // text: a group's name, in English as the catalogue's are
        for info in library.catalog {
            if let last = groups.last, last.name == info.group {
                groups[groups.count - 1] = TokenGroup(name: last.name, tokens: last.tokens + [info.name])
            } else {
                groups.append(TokenGroup(name: info.group, tokens: [info.name]))
            }
        }
        groups.append(TokenGroup(name: "Syntax", tokens: syntaxKeys.sorted().map { "syntax.\($0)" }))  // text: a group's name, in English as the catalogue's are
        return groups
    }
}
