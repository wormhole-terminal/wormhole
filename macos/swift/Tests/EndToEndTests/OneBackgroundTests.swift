import Foundation
import Testing

/// The one fill (`one_background`), read from what the app says it paints (`backdrop`), not from the switch the command sets: on by
/// default, a row in this app's Settings (the GPUI app's has none: core hides it there, `platform::front_end`), listed on the Changed
/// page while it is off, and written to `config.json`.
extension EndToEnd {
    @Test("One background: on by default; the row is in Settings; off and on again, the window's backdrop and the file follow")
    @MainActor func oneBackground() async throws {
        try await Instance.with { app in
            app.expect(await app.reply("backdrop"), contains: "one_fill=true")
            let appearance = await Self.page(app, "appearance") { $0.line("row", "one-background") != nil }
            app.expect(appearance.line("row", "one-background") != nil, "the row is on Appearance in this app:\n\(appearance.text)")

            app.expect(appearance.line("row", "column-dividers")?.has("off") == true, appearance.text)
            app.expect(appearance.under("row", "column-dividers").contains { $0.label.contains("One background") }, appearance.text)
            await app.send(["set one_background=false"])
            await app.until("backdrop") { $0.contains("one_fill=false") }
            await app.until("settings-page") { Readout($0).line("row", "column-dividers")?.has("off") == false }
            _ = await app.waitForConfig { $0.range(of: #""one_background"\s*:\s*false"#, options: .regularExpression) != nil }
            let changed = await Self.page(app, "changed") { $0.line("row", "one-background") != nil }
            app.expect(changed.line("row", "one-background") != nil, "off, it is a changed row:\n\(changed.text)")

            await app.send(["set one_background=true"])
            await app.until("backdrop") { $0.contains("one_fill=true") }
            _ = await app.waitForConfig { $0.range(of: #""one_background"\s*:\s*true"#, options: .regularExpression) != nil }
            await app.until("settings-page") { Readout($0).line("row", "one-background") == nil }
        }
    }

    @Test("Window controls apply to the live backdrop and recover after an accessibility override")
    @MainActor func settingsWindowEffects() async throws {
        try await Instance.with { app in
            await app.send([
                "reduce-transparency off", "increase-contrast off", "set theme_mode=\"dark\"",
                "set opacity=0.5", "set blur=false", "set one_background=false", "set liquid_glass=false",
                "settings-section appearance", "settings-size 1000x1150"
            ])
            let initial = await app.until("backdrop") { $0.contains("opacity=0.5 blur_behind=false") }
            app.expect(!initial.contains("effect material=13"), initial)
            _ = await Self.press(app, "blur")
            await app.until("backdrop") { $0.contains("blur_behind=true") && $0.contains("effect material=13") }
            await app.until("backdrop Settings") { $0.contains("material=13") && $0.contains("appearance=NSAppearanceNameDarkAqua") }
            _ = await Self.press(app, "liquid-glass")
            await app.until("backdrop") { $0.contains("cards_glass=true") }
            await app.until("settings-page") { Readout($0).line("row", "column-dividers")?.has("off") == true }
            await app.send(["reduce-transparency on"])
            await app.until("backdrop") { $0.contains("opacity=1.0 blur_behind=false cards_glass=false") }
            await app.until("backdrop Settings") { $0.contains("opaque=true") }
            await app.send(["reduce-transparency off"])
            await app.until("backdrop") { $0.contains("opacity=0.5 blur_behind=true cards_glass=true") }
            await app.send(["set settings_translucent=false"])
            await app.until("backdrop Settings") { $0.contains("opaque=true") && !$0.contains("material=13") }
            app.expect(await app.reply("backdrop"), contains: "blur_behind=true")
            await app.send(["set opacity=1"])
            let full = Readout(await app.until("settings-page") { Readout($0).line("row", "blur")?.has("off") == true })
            app.expect(full.under("row", "blur").contains { $0.label.contains("100%") }, full.text)
            await app.until("backdrop") { $0.contains("opacity=1.0 blur_behind=false") }
        }
    }
}
