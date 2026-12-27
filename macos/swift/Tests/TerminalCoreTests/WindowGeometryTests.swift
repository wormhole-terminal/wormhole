import AppKit
import Testing
import TerminalCore
import TerminalMetal

@MainActor
struct WindowGeometryTests {
    @Test func onlyAttachedPanesHearMovesOfTheirOwnWindow() throws {
        let frame = NSRect(x: 0, y: 0, width: 480, height: 240)
        func makeWindow() -> NSWindow {
            NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        }
        let a = makeWindow(), b = makeWindow()
        let source = MockFrameSource(.init(scenario: .text, hertz: 0, manual: true), size: GridSize(cols: 60, rows: 12))
        let view = try MetalTerminalView(source: source, configuration: RendererConfiguration(), frame: frame)
        var reports = 0
        view.onWindowGeometryChange = { reports += 1 }
        func moved(_ window: NSWindow) {
            NotificationCenter.default.post(name: NSWindow.didMoveNotification, object: window)
        }
        for _ in 0..<5 {
            a.contentView?.addSubview(view)
            reports = 0
            moved(a)
            moved(b)
            #expect(reports == 1)
            view.removeFromSuperview()
            reports = 0
            moved(a)
            #expect(reports == 0)
        }
        b.contentView?.addSubview(view)
        #expect(reports > 0, "a returning tab reports the new window even when the grid fits as before")
        reports = 0
        moved(a)
        #expect(reports == 0)
        for _ in 0..<180 { moved(b) }
        #expect(reports == 180)
        view.shutdown()
        moved(b)
        #expect(reports == 180)
    }
}
