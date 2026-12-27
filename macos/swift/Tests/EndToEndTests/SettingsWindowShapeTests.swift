import Foundation
import Testing

extension EndToEnd {
    @Test("the settings sidebar can't be pulled shut, also after the window was closed, and the window stops at its widest")
    @MainActor func settingsWindowKeepsItsShape() async throws {
        try await Instance.with { app in
            for section in ["terminal", "git"] {
                await app.send(["settings-section \(section)", "settings-size 960x760", "wait-idle 5000"])
                let before = await app.settingsRowEdge(\.min)
                app.expect((before ?? 0) > 248, "the rows start beside the sidebar: \(String(describing: before))")
                // The edge pulled most of the way in, and then past the window's own.
                for end in [60, 2] {
                    await app.send(["pointer-window Settings", "drag 248 400 \(end) 400 12", "pointer-window", "wait-idle 5000"])
                    let after = await app.settingsRowEdge(\.min)
                    app.expect(after == before, "the sidebar stayed on \(section): \(String(describing: before)) -> \(String(describing: after))")
                }
                await app.send(["pointer-window Settings", "drag 957 400 1500 400 12", "pointer-window", "wait-idle 5000"])
                let edge = await app.settingsRowEdge(\.max)
                app.expect((edge ?? .infinity) < 1032, "the window stops at its widest: rows end at \(String(describing: edge))")
                await app.send(["pointer-window Settings", "click 17 16", "pointer-window"])
                await app.until("windows") { $0.contains("Settings visible=false") }
            }
        }
    }
}

extension Instance {
    /// Where the page's rows start or end, in the window: the first row on show.
    fileprivate func settingsRowEdge(_ edge: KeyPath<(min: Double, max: Double), Double>) async -> Double? {
        let rows = await until("settings-rows") { $0.contains(" | ") }
        let frame = rows.split(separator: "\n").first { $0.contains(" | ") }?.components(separatedBy: " | ").last?
            .split(separator: " ").compactMap { Double($0) } ?? []
        guard frame.count == 4 else { return nil }
        return (min: frame[0], max: frame[0] + frame[2])[keyPath: edge]
    }
}
