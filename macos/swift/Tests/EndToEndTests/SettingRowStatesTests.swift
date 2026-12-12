import Foundation
import Testing

/// What a setting row says about its value (`style::setting`'s states) and what VoiceOver hears of the theme cards, read
/// through `settings-page`, `settings-rows` and `a11y`. TO-VERIFY.md, lane parts, wave 11.
extension EndToEnd {
    @Test("the theme cards of a shelf are radio buttons in a group named by the shelf, the pick chosen (choice_card)")
    @MainActor func themeCardsAreRadioButtons() async throws {
        try await Instance.with { app in
            await app.send(["set theme_mode=\"dark\"", "settings-section appearance"])
            let cards = Readout(await app.until("theme-cards") { Readout($0).all("card").contains { $0.has("picked") } })
            guard let picked = cards.all("card").first(where: { $0.has("picked") })?.label else { return app.fail("a picked card:\n\(cards.text)") }
            let tree = await app.reply("a11y Settings")
            let lines = tree.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
            // SwiftUI's nodes are read by `a11y` (by their accessibility methods): the picked card is in the tree, or the tree is wrong.
            guard lines.contains(where: { $0.contains("\"\(picked)\"") }) else { return app.fail("the picked card \"\(picked)\" is in the tree:\n\(tree)") }
            app.expect(lines.contains { $0.hasPrefix("RadioGroup") && $0.contains("\"In Dark Mode\"") }, "the shelf is a radio group named by its heading:\n\(tree)")
            let radio = lines.first { $0.hasPrefix("RadioButton") && $0.contains("\"\(picked)\"") }
            app.expect(radio?.contains(" = 1") == true, "the pick is a chosen radio button:\n\(tree)")
            app.expect(!lines.contains { $0.hasPrefix("Button \"\(picked)\"") }, "no card is a plain button:\n\(tree)")
        }
    }
}
