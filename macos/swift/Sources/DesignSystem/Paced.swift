// A value a slider or the colour panel is dragging: the control shows every step at once, its owner hears of it a few times a second. One
// step may colour every window again, which takes longer than the pointer takes to the next one: told of each, the
// app falls behind and the slider sticks.

import Observation
import SwiftUI

@MainActor @Observable
public final class Paced<Value: Equatable & Sendable> {
    /// What the control shows while it is ahead of its owner; nil: the owner's value.
    public private(set) var held: Value?
    @ObservationIgnored private var last: Value?
    /// The latest offer's: it knows the owner's value as it is now.
    @ObservationIgnored private var send: (@MainActor (Value) -> Void)?
    @ObservationIgnored private var pacing: Task<Void, Never>?
    private var pause: Duration { .milliseconds(100) }

    public init() {}

    /// Shows `value` and passes it to `send`: now after a rest, else when the pause is over. The last one always arrives.
    public func offer(_ value: Value, send: @escaping @MainActor (Value) -> Void) {
        (held, self.send) = (value, send)
        guard pacing == nil else { return }
        pacing = Task {
            while let value = held, value != last {
                last = value
                self.send?(value)
                // one-shot: the pause between two steps told, while a drag goes on
                try? await Task.sleep(for: pause)
            }
            (held, last, self.send, pacing) = (nil, nil, nil, nil)
        }
    }
}

/// The system's colour well without its label, its panel's drag passed on at that pace.
public struct PacedColorPicker: View {
    let title: String
    let color: Color
    let supportsOpacity: Bool
    let onPick: @MainActor (Color) -> Void
    @State private var paced = Paced<Color>()

    public init(_ title: String, color: Color, supportsOpacity: Bool = false, onPick: @escaping @MainActor (Color) -> Void) {
        (self.title, self.color, self.supportsOpacity, self.onPick) = (title, color, supportsOpacity, onPick)
    }

    public var body: some View {
        ColorPicker(
            title, selection: Binding { paced.held ?? color } set: { paced.offer($0, send: onPick) }, supportsOpacity: supportsOpacity
        )
        .labelsHidden()
    }
}
