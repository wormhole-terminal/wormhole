import AppKit
import Testing
import TerminalCore
import TerminalMetal

@MainActor
@Suite struct TranslucentPaneTests {
    @Test func firstLayoutPresentsTheBackgroundBeforeTheDisplayLinkTicks() throws {
        let config = RendererConfiguration(font: .system(family: "Menlo"), pointSize: 14, scale: 2)
        let frame = NSRect(x: 0, y: 0, width: 600, height: 300)
        let source = MockFrameSource(.init(scenario: .text, hertz: 0, manual: true), size: GridSize(cols: 60, rows: 12))
        let view = try MetalTerminalView(source: source, configuration: config, frame: frame)
        defer { view.shutdown() }
        view.backgroundOpacity = 0.5
        let window = NSWindow(contentRect: frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = view
        view.layoutSubtreeIfNeeded()
        #expect(view.statistics.ticks == 0)
        #expect(view.statistics.framesDrawn > 0)
        #expect(view.renderer.backgroundAlpha == 0.5)
        #expect(!view.isOpaque)
    }
}
