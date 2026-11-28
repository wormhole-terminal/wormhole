// text-file: a developer tool's overlay (the rulers), numbers and marks only; never interface text
// The rulers over a window's content and the guides dragged out of them (`Rulers`). The view takes a press only on its
// two rulers and on a guide, so everything else in the window works as without it. It is flipped: a position is in
// points from the content's top left corner, as the control folder's pointer and the inspector's boxes count.

import AppKit
import DesignSystem

final class RulerOverlay: NSView {
    /// A ruler's thickness.
    private static var band: CGFloat { Space._4 }
    /// A tick every `minor` points, a longer one every `mid`, the longest with its number every `major`.
    private static let (minor, mid, major): (CGFloat, CGFloat, CGFloat) = (10, 50, 100)
    /// A tick's length as a share of the ruler's thickness: minor, mid, major.
    private static let tickShare: (CGFloat, CGFloat, CGFloat) = (0.25, 0.5, 1)
    /// How much of a ruler's ground hides what lies under it: the window's own top and left edge are measured too.
    private static let veil = 0.55
    /// Guides close together take turns over this many places, so their chips do not cover one another.
    private static let chipPlaces = 3

    private(set) var guides = Guides()
    /// The guide under the button, while it is held.
    private var dragged: Int?

    override init(frame: NSRect) {
        super.init(frame: frame)
        autoresizingMask = [.width, .height]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not from a nib") }

    override var isFlipped: Bool { true }

    /// A window that is not in front is measured too.
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    // MARK: Where a press lands

    private var topRuler: CGRect { CGRect(x: 0, y: 0, width: bounds.width, height: Self.band) }
    private var leftRuler: CGRect { CGRect(x: 0, y: 0, width: Self.band, height: bounds.height) }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview else { return nil }
        let here = convert(point, from: superview)
        guard bounds.contains(here) else { return nil }
        return topRuler.contains(here) || leftRuler.contains(here) || guides.index(at: here) != nil ? self : nil
    }

    override func resetCursorRects() {
        for guide in guides.all {
            let reach = Guides.grab
            switch guide.axis {
            case .horizontal: addCursorRect(CGRect(x: 0, y: guide.position - reach, width: bounds.width, height: 2 * reach), cursor: .resizeUpDown)
            case .vertical: addCursorRect(CGRect(x: guide.position - reach, y: 0, width: 2 * reach, height: bounds.height), cursor: .resizeLeftRight)
            }
        }
    }

    // MARK: Dragging

    override func mouseDown(with event: NSEvent) {
        let here = convert(event.locationInWindow, from: nil)
        let corner = topRuler.contains(here) && leftRuler.contains(here)
        if corner {
            if event.clickCount == 2 { guides.removeAll() }
        } else if let taken = guides.index(at: here) {
            dragged = taken
        } else if topRuler.contains(here) {
            // Out of the top ruler comes a line across the window, out of the left one a line down it, as in a drawing program.
            dragged = guides.add(.horizontal, at: here.y)
        } else if leftRuler.contains(here) {
            dragged = guides.add(.vertical, at: here.x)
        }
        changed()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragged else { return }
        let here = convert(event.locationInWindow, from: nil)
        guides.move(dragged, to: Guide.measure(here, guides.all[dragged].axis))
        changed()
    }

    override func mouseUp(with event: NSEvent) {
        guard let dragged else { return }
        self.dragged = nil
        // Let go over its own ruler, or outside the window: the guide is gone.
        let guide = guides.all[dragged]
        if !(Self.band..<extent(guide.axis)).contains(guide.position) { guides.remove(dragged) }
        changed()
    }

    /// The window's size along a guide's measure.
    private func extent(_ axis: Guide.Axis) -> CGFloat { axis == .horizontal ? bounds.height : bounds.width }

    private func changed() {
        needsDisplay = true
        window?.invalidateCursorRects(for: self)
    }

    override func viewDidChangeEffectiveAppearance() { needsDisplay = true }

    // MARK: Drawing

    override func draw(_ dirtyRect: NSRect) {
        let tokens = ThemeStore.shared.tokens
        // One device pixel: a guide at 240 is the pixel column that starts there, where a view placed at 240 starts too.
        let hair = 1 / (window?.backingScaleFactor ?? 2)
        let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.labelFontSize - 1, weight: .regular)
        let words: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: NSColor(tokens.textMuted)]

        NSColor(tokens.surfacePanel).withAlphaComponent(Self.veil).setFill()
        topRuler.fill(using: .sourceOver)
        leftRuler.subtracting(topRuler).fill(using: .sourceOver)
        NSColor(tokens.border).setFill()
        CGRect(x: 0, y: Self.band - hair, width: bounds.width, height: hair).fill()
        CGRect(x: Self.band - hair, y: 0, width: hair, height: bounds.height).fill()

        NSColor(tokens.textMuted).setFill()
        for axis in [Guide.Axis.vertical, .horizontal] {
            // A vertical guide's measure runs along the top ruler, a horizontal one's down the left.
            for at in stride(from: Self.band.rounded(.up, toMultipleOf: Self.minor), to: extent(axis), by: Self.minor) {
                let isMajor = at.truncatingRemainder(dividingBy: Self.major) == 0
                let share = isMajor ? Self.tickShare.2 : at.truncatingRemainder(dividingBy: Self.mid) == 0 ? Self.tickShare.1 : Self.tickShare.0
                let length = Self.band * share
                tick(axis, at: at, length: length, width: hair).fill()
                if isMajor { number(at, beside: axis, words) }
            }
        }

        NSColor(tokens.primary).setFill()
        for guide in guides.all {
            switch guide.axis {
            case .horizontal: CGRect(x: 0, y: guide.position, width: bounds.width, height: hair).fill()
            case .vertical: CGRect(x: guide.position, y: 0, width: hair, height: bounds.height).fill()
            }
        }
        for axis in [Guide.Axis.vertical, .horizontal] {
            let inOrder = guides.all.indices.filter { guides.all[$0].axis == axis }.sorted { guides.all[$0].position < guides.all[$1].position }
            for (rank, index) in inOrder.enumerated() { label(index, place: rank % Self.chipPlaces, font: font, tokens: tokens) }
        }
    }

    /// A tick of the ruler that measures `axis`' guides, from the ruler's inner edge outwards.
    private func tick(_ axis: Guide.Axis, at: CGFloat, length: CGFloat, width: CGFloat) -> CGRect {
        switch axis {
        case .vertical: CGRect(x: at, y: Self.band - length, width: width, height: length)
        case .horizontal: CGRect(x: Self.band - length, y: at, width: length, height: width)
        }
    }

    /// A hundred's number beside its tick; down the left ruler it reads upwards, as on a drawing program's.
    private func number(_ at: CGFloat, beside axis: Guide.Axis, _ words: [NSAttributedString.Key: Any]) {
        let text = NSAttributedString(string: String(Int(at)), attributes: words)
        let gap = Space._1 / 2
        switch axis {
        case .vertical:
            text.draw(at: CGPoint(x: at + gap, y: 0))
        case .horizontal:
            guard let context = NSGraphicsContext.current?.cgContext else { return }
            context.saveGState()
            context.translateBy(x: 0, y: at - gap)
            context.rotate(by: -.pi / 2)
            text.draw(at: .zero)
            context.restoreGState()
        }
    }

    /// A guide's chip at its line, clear of the rulers: its position, and while it is dragged how far it is from the
    /// nearest guide (or the window's edge) on each side. `place` moves it along its line, out of its neighbours' way.
    private func label(_ index: Int, place: Int, font: NSFont, tokens: ThemeTokens) {
        let guide = guides.all[index]
        var text = String(Int(guide.position))
        if index == dragged, let gaps = guides.gaps(of: index, extent: extent(guide.axis)) {
            text = "\(Int(gaps.before)) ‹ \(text) › \(Int(gaps.after))"
        }
        let words = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: NSColor(tokens.surfaceWindow)])
        let size = words.size()
        let pad = Space._1
        let inset = Self.band + pad
        var chip = CGRect(x: inset, y: inset, width: size.width + 2 * pad, height: size.height)
        switch guide.axis {
        case .horizontal:
            // Beside one another: a place is as wide as a four-digit chip.
            let widest = NSAttributedString(string: "0000", attributes: [.font: font]).size().width + 3 * pad
            chip.origin = CGPoint(x: inset + CGFloat(place) * widest, y: min(guide.position + pad, bounds.height - chip.height))
        case .vertical:
            chip.origin = CGPoint(x: min(guide.position + pad, bounds.width - chip.width), y: inset + CGFloat(place) * (chip.height + pad))
        }
        NSColor(tokens.primary).setFill()
        NSBezierPath(roundedRect: chip, xRadius: tokens.metrics.radiusSm, yRadius: tokens.metrics.radiusSm).fill()
        words.draw(at: CGPoint(x: chip.minX + pad, y: chip.minY))
    }
}

private extension CGRect {
    /// This strip without the part of it that `other`, a strip across its start, covers.
    func subtracting(_ other: CGRect) -> CGRect { CGRect(x: minX, y: other.maxY, width: width, height: max(0, maxY - other.maxY)) }
}

private extension CGFloat {
    /// The next multiple of `step` at or above this.
    func rounded(_ rule: FloatingPointRoundingRule, toMultipleOf step: CGFloat) -> CGFloat { (self / step).rounded(rule) * step }
}
