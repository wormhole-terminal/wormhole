// The terminals as the ambient surfaces list them (`notify::listing`): sections by status in the order that
// matters, the row's second line, and where ⌥⌘J goes next. A stand-in for the FFI's
// `notify` calls, which return the same values.

import Foundation
import WordsModel

public struct AmbientSections: Sendable, Equatable {
    /// Indices into the terminals: needing you the longest waiting first, working the longest running first,
    /// finished (and failed) the newest first, and the rest as given.
    public var needsYou: [Int] = [], working: [Int] = [], finished: [Int] = [], other: [Int] = []

    public init(_ terminals: [AmbientTerminal]) {
        for (index, terminal) in terminals.enumerated() {
            switch terminal.state {
            case .needsYou: needsYou.append(index)
            case .working: working.append(index)
            case .done, .failed: finished.append(index)
            case .idle, .exited: other.append(index)
            }
        }
        // Stable: terminals that started at the same moment keep their sidebar order.
        needsYou = stable(needsYou, terminals) { $0 < $1 }
        working = stable(working, terminals) { $0 < $1 }
        finished = stable(finished, terminals) { $0 > $1 }
    }

    private func stable(_ ids: [Int], _ terminals: [AmbientTerminal], by order: (Date, Date) -> Bool) -> [Int] {
        ids.enumerated().sorted { a, b in
            let (x, y) = (terminals[a.element].since, terminals[b.element].since)
            return x == y ? a.offset < b.offset : order(x, y)
        }.map(\.element)
    }
}

extension AmbientTerminal {
    /// A terminal that nothing tells the state of and that needs input rang its bell.
    public var isBell: Bool { state == .needsYou && !source.told }

    /// The row's second line, led by the agent ("Claude Code · Approve cargo test?").
    public var detail: String? {
        let changedText = changed.flatMap { $0 > 0 ? Words.text("palette-detail-files-changed", ["count": .whole($0)], fallback: AmbientWording.count($0, "file changed", "files changed")) : nil }
        let tookText = took.map {
            Words.text("platform-detail-after", ["duration": .text(AmbientWording.duration($0))], fallback: "after \(AmbientWording.duration($0))")
        }
        let finishedText = Words.text("palette-state-finished", fallback: "Finished")
        let failedText = Words.text("palette-state-failed", fallback: "Failed")
        let parts: [String?]
        switch (state, source.told) {
        case (.needsYou, true), (.working, true): parts = [who, message]
        case (.needsYou, false): parts = [Words.text("platform-detail-bell", fallback: "Bell"), command]
        case (.working, false): parts = [command]
        case (.done, true): parts = [who, message, changedText]
        case (.done, false): parts = command == nil ? [finishedText] : [command, tookText]
        case (.failed, true): parts = [who, failedText, message]
        case (.failed, false): parts = [command ?? failedText, exit.map { Words.text("palette-terminal-exit", ["code": .whole($0)], fallback: "exit \($0)") }, tookText]
        case (.idle, _): parts = [who ?? folder]
        case (.exited, _): parts = [Words.text("platform-detail-exited", fallback: "Exited")]
        }
        let words = parts.compactMap { $0?.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        return words.isEmpty ? nil : words.joined(separator: " · ")
    }

}

extension AmbientSections {
    /// Where ⌥⌘J goes: the terminal that has waited longest; pressed again, the next one, wrapping around.
    public static func nextWaiting(_ waiting: [Int64], after last: Int64?) -> Int64? {
        guard !waiting.isEmpty else { return nil }
        let next = last.flatMap { waiting.firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        return waiting[next % waiting.count]
    }
}
