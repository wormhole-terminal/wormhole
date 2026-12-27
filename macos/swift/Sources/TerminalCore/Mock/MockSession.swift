// A shell at work, in the sixteen colours a theme gives a terminal: the Theme Studio's preview shows a theme on it.

import Foundation

enum MockSession {
    private typealias Part = (text: String, colour: UInt32, flags: CellFlags)

    static func draw(into screen: inout MockScreen) {
        let fg = PackedColor.foreground
        func ansi(_ slot: Int, _ text: String, _ flags: CellFlags = []) -> Part { (text, PackedColor.named(slot), flags) }
        func plain(_ text: String, _ flags: CellFlags = []) -> Part { (text, fg, flags) }
        func prompt(_ command: String) -> [Part] {
            [ansi(4, "~/Projects/wormhole ", .bold), ansi(5, "sidebar-polish "), ansi(2, "❯ "), plain(command)]
        }
        let lines: [[Part]] = [
            prompt("git status --short"),
            [ansi(2, "A  "), plain("src/sidebar/cards.rs")],
            [ansi(3, " M "), plain("src/sidebar/row.rs")],
            [ansi(1, " D "), plain("src/old_panel.rs")],
            [ansi(8, "?? "), plain("notes.txt")],
            [],
            prompt("bat src/theme.rs"),
            [ansi(8, "  1  // A theme in a few choices", .italic)],
            [ansi(8, "  2  "), ansi(5, "pub fn "), ansi(4, "theme"), plain("(accent: "), ansi(3, "Color"), plain(") -> "), ansi(3, "Theme"), plain(" {")],
            [ansi(8, "  3  "), ansi(5, "    let "), plain("name = "), ansi(2, "\"Midnight\""), plain(";")],
            [ansi(8, "  4  "), ansi(3, "    Theme"), plain("::"), ansi(4, "new"), plain("(name, accent, "), ansi(11, "0.5"), plain(")")],
            [ansi(8, "  5  "), plain("}")],
            [],
            prompt("cargo test"),
            [ansi(10, "   Compiling ", .bold), plain("wormhole-core v1.7.0")],
            [plain("test cards::a_group_folds ... "), ansi(2, "ok")],
            [plain("test cards::a_row_moves ... "), ansi(2, "ok")],
            [plain("test row::a_name_fits ... "), ansi(1, "FAILED")],
            [ansi(9, "error", .bold), plain(": 1 test failed, 41 passed")],
            [ansi(11, "warning", .bold), plain(": unused import "), ansi(6, "`std::fmt`")],
            [],
            [ansi(6, "docs/  "), ansi(12, "src/  "), ansi(13, "logo.png  "), ansi(14, "theme@  "), ansi(7, "README.md")],
            [],
        ]
        for (row, line) in lines.enumerated() {
            var column = 0
            for part in line {
                for scalar in part.text.unicodeScalars {
                    screen.put(scalar.value, row: row, column: column, fg: part.colour, flags: part.flags)
                    column += CellWidth.of(scalar.value)
                }
            }
        }
        var column = 0
        for part in prompt("") {
            for scalar in part.text.unicodeScalars {
                screen.put(scalar.value, row: lines.count, column: column, fg: part.colour, flags: part.flags)
                column += CellWidth.of(scalar.value)
            }
        }
        // A grid too small for all of it keeps the cursor inside.
        (screen.cursorRow, screen.cursorColumn) = (min(lines.count, screen.rows - 1), min(column, screen.cols - 1))
        // The sixteen colours themselves, as a program that prints them would.
        for slot in 0..<16 {
            for cell in 0..<4 {
                screen.put(0x20, row: lines.count + 2 + slot / 8, column: slot % 8 * 4 + cell, bg: PackedColor.named(slot))
            }
        }
    }
}
