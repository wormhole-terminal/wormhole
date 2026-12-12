import Foundation
import Testing

/// The Usage tab read with `usage` (`Readout`'s shape) after reports made through `usage-status` (Claude Code's status line JSON,
/// as its command hands it over), and the folder picker's recent folders with `recents folders`. TO-VERIFY.md lines 61, 73,
/// 252, 732, 791, 962.
extension EndToEnd {
    /// Claude Code's status line input with a five-hour limit `used` % that resets `seconds` from now.
    static func statusLine(used: Int, resetsIn seconds: Int) -> String {
        let at = Int(Date().timeIntervalSince1970) + seconds
        return #"{"rate_limits": {"five_hour": {"used_percentage": \#(used), "resets_at": \#(at)}}}"#
    }

    @Test("a limit that resets in under a minute counts down by the second while the tab is up; Updated says just now (791, 962)")
    @MainActor func usageCountsDown() async throws {
        try await Instance.with(shell: .agent("claude")) { app in
            await app.send(["tab usage"])
            app.expect(await app.reply("usage-status \(Self.statusLine(used: 42, resetsIn: 45))"), contains: "recorded=true")
            let first = Readout(await app.until("usage") { Readout($0).first("report") != nil })
            app.expect(first.first("report")?["updated"] == "Updated just now", "the report's age:\n\(first.text)")
            let words = first.first("limit")?["words"] ?? ""
            app.expect(words.hasPrefix("42%") && words.contains("s"), "seconds left: \(words)")
            await app.send(["delay 1500"])
            let later = Readout(await app.reply("usage")).first("limit")?["words"] ?? ""
            app.expect(later != words, "the words moved by themselves: \(words) then \(later)")
        }
    }

    @Test("two windows show the same report (252)")
    @MainActor func usageInTwoWindows() async throws {
        try await Instance.with(shell: .agent("claude")) { app in
            await app.send(["new-window"])
            await app.until("sessions") { $0.split(separator: "\n").count == 2 }
            await app.send(["usage-status \(Self.statusLine(used: 10, resetsIn: 3600))"])
            for window in [1, 2] {
                await app.until("usage", window: window) { Readout($0).first("report")?.words.first == "claude" }
            }
        }
    }

    // The core never records a folder under /tmp, /private/tmp or the temporary folders (`folder_picker::recent` `keep_out`),
    // and an instance's every folder is under /tmp/wh-e2e-<id>: a scratch home has no place a visit would be kept for. The
    // rule and the list are the core's own tests' (`folder_picker/recent.rs`).
    @Test(
        "recent folders: kept in the database across a restart, emptied once the flag is off, a second window's visits counted (61, 73, 732)",
        .disabled("recent folders are never kept for a folder under /tmp, where every scratch instance lives"))
    @MainActor func recentFolders() async throws {
        try await Instance.with(shell: .zsh) { app in
            await app.flags(["folder_picker": true])
            let first = app.scratch.home.appendingPathComponent("recent-one")
            let second = app.scratch.home.appendingPathComponent("recent-two")
            for folder in [first, second] { try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true) }
            await app.terminal(in: first)
            await app.until("recents folders") { $0.contains("recent-one") }
            try await app.restart()
            app.expect(await app.reply("recents folders"), contains: "recent-one")

            // A second window's terminal changes folder: a visit.
            await app.send(["new-window"])
            await app.until("sessions") { $0.split(separator: "\n").count == 2 }
            await app.send(["type cd \(second.path)\\n"], window: 2)
            await app.until("recents folders", window: 1) { $0.contains("recent-two") }

            // The flag off and a folder change: the list is emptied once.
            await app.flags(["folder_picker": false])
            await app.send(["type cd \(first.path)\\n"], window: 2)
            await app.flags(["folder_picker": true])
            await app.until("recents folders") { !$0.contains("recent-two") }
        }
    }
}
