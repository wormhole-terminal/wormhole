// The guides of one window's rulers, as values: lines across the window at whole points from its top or left edge, the
// one a press would take, and how far a guide is from its neighbours. No views; `RulerOverlay` draws and drags them.

import Foundation

/// A line across the window: `position` points from the content's top edge (horizontal) or its left edge (vertical).
struct Guide: Equatable {
    enum Axis: Equatable { case horizontal, vertical }

    var axis: Axis
    var position: CGFloat

    /// Where a point is along this guide's own measure: its y for a horizontal guide, its x for a vertical one.
    static func measure(_ point: CGPoint, _ axis: Axis) -> CGFloat { axis == .horizontal ? point.y : point.x }
}

struct Guides: Equatable {
    /// How far from a guide a press still takes it.
    static let grab: CGFloat = 3

    private(set) var all: [Guide] = []

    /// A new guide at `position` (a whole point); its index.
    @discardableResult
    mutating func add(_ axis: Guide.Axis, at position: CGFloat) -> Int {
        all.append(Guide(axis: axis, position: position.rounded()))
        return all.count - 1
    }

    mutating func move(_ index: Int, to position: CGFloat) {
        guard all.indices.contains(index) else { return }
        all[index].position = position.rounded()
    }

    mutating func remove(_ index: Int) {
        guard all.indices.contains(index) else { return }
        all.remove(at: index)
    }

    mutating func removeAll() { all.removeAll() }

    /// The guide a press at `point` takes: the nearest within `grab`, the later made of two at one place.
    func index(at point: CGPoint) -> Int? {
        all.indices
            .map { (index: $0, distance: abs(Guide.measure(point, all[$0].axis) - all[$0].position)) }
            .filter { $0.distance <= Self.grab }
            .min { ($0.distance, -$0.index) < ($1.distance, -$1.index) }?.index
    }

    /// How far guide `index` is from the nearest guide of its axis on each side, or from the window's edge where there is
    /// none (`extent` is the window's size along the guide's measure).
    func gaps(of index: Int, extent: CGFloat) -> (before: CGFloat, after: CGFloat)? {
        guard all.indices.contains(index) else { return nil }
        let guide = all[index]
        let others = all.indices.filter { $0 != index && all[$0].axis == guide.axis }.map { all[$0].position }
        let before = others.filter { $0 <= guide.position }.max() ?? 0
        let after = others.filter { $0 > guide.position }.min() ?? extent
        return (guide.position - before, after - guide.position)
    }
}
