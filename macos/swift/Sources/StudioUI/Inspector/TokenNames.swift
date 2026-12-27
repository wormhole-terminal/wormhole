// What a token is called in Fine-Tune: its own name as words, the terminal's sixteen by their colours, and the catalogue's line on it.

import DesignSystem

enum TokenNames {
    static func title(_ token: String) -> String {
        if token.hasPrefix("terminal.ansi."), let slot = Int(token.dropFirst("terminal.ansi.".count)) { return StudioWords.ansi(slot) }
        var name = Substring(token)
        for prefix in ["terminal.", "syntax.", "metrics."] where name.hasPrefix(prefix) { name = name.dropFirst(prefix.count) }
        let words = name.replacing(".", with: " ").replacing("_", with: " ")
        return words.prefix(1).uppercased() + words.dropFirst()
    }

    static func about(_ token: String) -> String { descriptions[token] ?? "" }

    private static let descriptions = Dictionary(ThemeLibrary.bundled.catalog.map { ($0.name, $0.description) }, uniquingKeysWith: { first, _ in first })
}
