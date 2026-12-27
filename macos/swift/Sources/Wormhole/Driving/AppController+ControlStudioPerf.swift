// text-file: a test driver's replies on the control folder, not interface text
// `studio-perf <interaction> [n]`: what one step of a person's work in the Theme Studio costs the main thread. The
// interactions: `open` (the window made and drawn; the Studio must be closed), `set` (the background changed as a drag in the
// colour picker changes it), `undo` (undo, then redo), `appearance` (the theme's other appearance), `tab` (the inspector's next
// tab), `resize` (the window 120 points wider, then back) and `idle [seconds]` (nothing: what the open window costs by itself).
//
// A sample is the step itself (`model`: the document, with the core's answers), then the window laid out (`update`:
// SwiftUI evaluates again what the step invalidated), then drawn and committed (`draw`), each wall time on the main thread;
// `total` is their sum, the time the window cannot answer. `cpu` is the main thread's CPU time over the sample and the
// 50 ms after it, so what a step leaves for later turns of the run loop is counted too. One line of medians and maxima
// (after the first sample, which warms caches) goes to `studio-perf.txt`, with the core calls the step made.
//
// `idle` has no step. Its line is the main thread's and the whole process's CPU time for each second the window stood
// there, and how late the main thread came back from a 5 ms wait (`late`): what a click or a key would have waited.
//
// Not in any of it: the render server's and the GPU's work, and the frames of an animation while the window is not seen
// (`occluded`): a background instance's window is behind the others.

import AppKit
import DesignSystem
import StudioModel
import StudioUI

extension AppController {
    func runStudioPerf(_ argument: String) async {
        let words = argument.split(separator: " ").map(String.init)
        let count = max(2, words.dropFirst().first.flatMap { Int($0) } ?? 20)
        guard let interaction = words.first else { return reply("error: studio-perf open|set|undo|appearance|tab|resize|idle [n]") }
        if interaction == "open" { return await studioPerfOpen() }
        if interaction == "idle" { return await studioPerfIdle(seconds: Double(words.dropFirst().first ?? "") ?? 3) }
        guard let session = studio.session, let window = session.window, let content = window.contentView else {
            return reply("error: the Studio is not open (`studio`)")
        }
        guard let step = studioPerfStep(interaction, session: session, window: window, content: content) else {
            return reply("error: studio-perf cannot \(interaction) here")
        }
        var samples: [StudioPerfSample] = []
        let callsAtStart = session.document.coreCalls
        for index in 0..<count {
            samples.append(await studioPerfSample(content) { step(index) })
        }
        studioPerfReport(interaction, samples, calls: session.document.coreCalls - callsAtStart, window: window)
    }

    /// The window left alone: what its own animations cost, and how long the main thread keeps a caller waiting meanwhile.
    private func studioPerfIdle(seconds: Double) async {
        guard let window = studio.session?.window else { return reply("error: the Studio is not open (`studio`)") }
        let wait = 5.0
        let main = Self.mainThreadCPU(), process = Self.processCPU(), start = CFAbsoluteTimeGetCurrent()
        var late: [Double] = []
        while CFAbsoluteTimeGetCurrent() - start < seconds {
            let asked = CFAbsoluteTimeGetCurrent()
            await pause(Int(wait))
            late.append(max(0, (CFAbsoluteTimeGetCurrent() - asked) * 1000 - wait))
        }
        let elapsed = CFAbsoluteTimeGetCurrent() - start
        late.sort()
        let line = String(
            format: "studio-perf idle seconds=%.1f main_cpu=%.0fms/s process_cpu=%.0fms/s late=%.1f/%.1f (ms, median/max) occluded=%@",
            elapsed, (Self.mainThreadCPU() - main) / elapsed, (Self.processCPU() - process) / elapsed, late[late.count / 2], late[late.count - 1],
            "\(!window.occlusionState.contains(.visible))")
        devctl?.append(line, to: "studio-perf.txt")
        reply(line)
    }

    /// The window opened as the menu opens it, laid out and drawn once.
    private func studioPerfOpen() async {
        guard !studio.isOpen else { return reply("error: the Studio is open; close it first (`studio-do close`)") }
        var opened: NSView?
        let sample = await studioPerfSample({ opened }) {
            self.studio.show(app: self)
            opened = self.studio.session?.window?.contentView
        }
        guard let window = studio.session?.window else { return reply("error: the Studio did not open") }
        studioPerfReport("open", [sample, sample], calls: studio.session?.document.coreCalls ?? StudioCoreCalls(), window: window)
    }

    private func studioPerfSample(_ content: NSView, _ step: () -> Void) async -> StudioPerfSample {
        await studioPerfSample({ content }, step)
    }

    private func studioPerfSample(_ content: () -> NSView?, _ step: () -> Void) async -> StudioPerfSample {
        let cpu = Self.mainThreadCPU(), start = CFAbsoluteTimeGetCurrent()
        step()
        let stepped = CFAbsoluteTimeGetCurrent()
        content()?.layoutSubtreeIfNeeded()
        let updated = CFAbsoluteTimeGetCurrent()
        content()?.displayIfNeeded()
        CATransaction.flush()
        let drawn = CFAbsoluteTimeGetCurrent()
        await pause(50)
        return StudioPerfSample(
            model: (stepped - start) * 1000, update: (updated - stepped) * 1000, draw: (drawn - updated) * 1000,
            cpu: Self.mainThreadCPU() - cpu)
    }

    /// What sample `index` of an interaction does; nil when the Studio cannot do it as it stands.
    private func studioPerfStep(_ interaction: String, session: StudioSession, window: NSWindow, content: NSView) -> ((Int) -> Void)? {
        let document = session.document
        switch interaction {
        case "set":
            // A hue further each time, so every sample is a value the draft has not got.
            return { index in document.change(.background) { $0.background = RGB(0.1, 0.1, Double(index * 53 % 64) / 256) } }
        case "undo":
            guard document.undoDepth > 0 else { return nil }
            return { index in if index.isMultiple(of: 2) { document.undo() } else { document.redo() } }
        case "appearance": return { _ in document.show(document.appearance == .dark ? .light : .dark) }
        case "tab":
            let tabs = StudioTab.allCases
            return { index in session.tab = tabs[(index + 1) % tabs.count] }
        case "resize":
            let size = content.bounds.size
            return { index in window.setContentSize(NSSize(width: size.width + (index.isMultiple(of: 2) ? 120 : 0), height: size.height)) }
        default:
            return nil
        }
    }

    private func studioPerfReport(_ interaction: String, _ samples: [StudioPerfSample], calls: StudioCoreCalls, window: NSWindow) {
        let steady = Array(samples.dropFirst())
        func part(_ name: String, _ value: (StudioPerfSample) -> Double) -> String {
            let sorted = steady.map(value).sorted()
            return String(format: "%@=%.1f/%.1f", name, sorted[sorted.count / 2], sorted[sorted.count - 1])
        }
        let line = "studio-perf \(interaction) n=\(steady.count) "
            + [part("model", \.model), part("update", \.update), part("draw", \.draw), part("total", \.total), part("cpu", \.cpu)].joined(separator: " ")
            + " (ms, median/max) first_total=\(String(format: "%.1f", samples[0].total)) core=\(calls.words)"
            + " occluded=\(!window.occlusionState.contains(.visible))"
        devctl?.append(line, to: "studio-perf.txt")
        reply(line)
    }

    /// The calling thread's CPU time, and every thread's of the process, in milliseconds.
    private static func mainThreadCPU() -> Double { Double(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)) / 1e6 }
    private static func processCPU() -> Double { Double(clock_gettime_nsec_np(CLOCK_PROCESS_CPUTIME_ID)) / 1e6 }
}

private struct StudioPerfSample {
    let model: Double
    let update: Double
    let draw: Double
    let cpu: Double
    var total: Double { model + update + draw }
}

extension StudioCoreCalls {
    fileprivate var words: String { "resolve:\(resolves),contrast:\(contrasts),update:\(updateChecks)" }
}
