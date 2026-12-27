// text-file: a test driver's replies on the control folder, not interface text
// `lag start` and `lag stop [name]`: how long the main thread kept the app from answering in between. Every turn of the main
// run loop is timed from its waking to its going back to wait, after Core Animation's commit, so a turn holds everything the
// app did for one event: the change, SwiftUI's update, layout, the draw and what it waited for (a file, a lock). A turn over
// 16 ms misses a frame at 60 Hz. Not in it: the window server's and the GPU's work.
//
// `lag-move <window title> [steps]` moves a window as a drag does (its frame's origin, 6 points a step, a step a frame) and
// back, for the turns a drag costs the app; "main" is the front workspace window. `lag-slide <row> [steps]` drags the slider of a
// Settings row across, a step every 8 ms as a 120 Hz pointer does, and reports as `lag stop`.

import AppKit
import SettingsUI

@MainActor
enum LagMeter {
    private static var observer: CFRunLoopObserver?
    private static var woke: Double?
    private static var turns: [Double] = []

    static func start() {
        stop()
        turns = []
        woke = nil
        let activities: CFRunLoopActivity = [.afterWaiting, .beforeWaiting]
        // Last in its turn: Core Animation commits in an observer of order 2000000.
        observer = CFRunLoopObserverCreateWithHandler(nil, activities.rawValue, true, CFIndex.max) { _, activity in
            let now = CACurrentMediaTime() * 1000
            MainActor.assumeIsolated {
                if activity == .afterWaiting {
                    woke = now
                } else if let start = woke {
                    turns.append(now - start)
                    woke = nil
                }
            }
        }
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    }

    static func stop() {
        if let observer { CFRunLoopRemoveObserver(CFRunLoopGetMain(), observer, .commonModes) }
        observer = nil
    }

    static func report(_ name: String) -> String {
        stop()
        let sorted = turns.sorted()
        let over = { (limit: Double) in sorted.count { $0 > limit } }
        return String(
            format: "lag %@ turns=%d busy=%.0fms max=%.1fms over16=%d over33=%d over100=%d", name, sorted.count, sorted.reduce(0, +),
            sorted.last ?? 0, over(16.7), over(33.4), over(100))
    }
}

extension AppController {
    /// False when `command` is not one of these.
    func runLag(command: String, argument: String) async -> Bool {
        switch command {
        case "lag":
            let words = argument.split(separator: " ", maxSplits: 1).map(String.init)
            if words.first == "start" { LagMeter.start() } else { reply(LagMeter.report(words.count > 1 ? words[1] : "-")) }
        case "lag-move":
            var words = argument.split(separator: " ").map(String.init)
            let steps = words.last.flatMap { Int($0) } ?? 60
            if words.count > 1 { words.removeLast() }
            let title = words.joined(separator: " ")
            guard let moved = title == "main" ? window : NSApp.windows.first(where: { $0.title == title && $0.isVisible }) else {
                reply("error: lag-move <window title> [steps]")
                return true
            }
            for step in 0..<steps {
                let origin = moved.frame.origin, by: CGFloat = step < steps / 2 ? 6 : -6
                moved.setFrameOrigin(NSPoint(x: origin.x + by, y: origin.y - by / 2))
                await pause(16)
            }
            reply("lag-move \(title)")
        case "lag-slide":
            let words = argument.split(separator: " ").map(String.init)
            await slide(words.first ?? "opacity", steps: words.last.flatMap { Int($0) } ?? 60)
        default: return false
        }
        return true
    }

    /// Mouse events made up for the window alone: the person's pointer is not moved.
    private func slide(_ row: String, steps: Int) async {
        settingsModel.reveal(row)
        await pause(800)
        guard let window = settingsController?.window, let content = window.contentView,
            let frame = RowFrames.all.first(where: { $0.id == row })?.frame
        else { return reply("error: lag-slide \(row): not on show") }
        // The row's control is the slider with its value beside it, the track in the upper half.
        let y = content.bounds.height - frame.minY - min(frame.height / 2, 10)
        func send(_ type: NSEvent.EventType, _ x: CGFloat) {
            if let event = NSEvent.mouseEvent(
                with: type, location: NSPoint(x: x, y: y), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
            {
                window.sendEvent(event)
            }
        }
        LagMeter.start()
        let start = CACurrentMediaTime()
        send(.leftMouseDown, frame.minX + 10)
        for step in 1...steps {
            send(.leftMouseDragged, frame.minX + 10 + 150 * CGFloat(step) / CGFloat(steps))
            await pause(8)
        }
        send(.leftMouseUp, frame.minX + 160)
        await pause(250)
        reply(LagMeter.report("slide-\(row)") + String(format: " took=%.0fms", (CACurrentMediaTime() - start) * 1000) + " at=\(settingsModel.value(row))")
    }
}
