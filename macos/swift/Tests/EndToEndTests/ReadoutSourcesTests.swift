import Foundation
import Testing

/// Read-outs that answered for their argument or for a copy of a rule now read the view's own state (X12): `studio-complete`
/// types into the value field and reads the list the field says it shows. (`theme-cards` and its box: `ThemeCardsTests`;
/// `cursor`: `CursorDrawTests` and `CursorTests`.)
extension EndToEnd {
    @Test("studio-complete reads the value field: what was typed stays in it and is read again; a metric has no field to read")
    @MainActor func studioCompleteReadsTheField() async throws {
        try await Instance.with { app in
            await app.send(["studio"])
            await app.until("studio-select primary") { !$0.hasPrefix("error") }
            let typed = Readout(await app.reply("studio-complete mix(pri"))
            app.expect(typed.all("item").contains { $0.label.hasPrefix("primary") }, "primary names:\n\(typed.text)")
            // Nothing typed: the field still holds `mix(pri` and shows the same list (a read-out of its own argument would
            // list nothing for an empty text).
            let again = await app.reply("studio-complete")
            app.expect(again == typed.text, "the field is read as it stands:\n\(again)\nwas:\n\(typed.text)")
            // A metric is edited with a stepper, not a value field: there is no list to read, and none is made up.
            await app.until("studio-select metrics.radius") { !$0.hasPrefix("error") }
            app.expect(await app.reply("studio-complete mi"), contains: "error: no value field")
        }
    }
}
