// The inspector's shared parts: a slider between two words, and the button that puts a value back.

import DesignSystem
import SwiftUI

struct WordSlider: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let low: String, high: String
    /// The value that changes nothing.
    let rest: Double
    @State private var paced = Paced<Double>()

    init(_ title: String, _ value: Binding<Double>, in range: ClosedRange<Double> = -1...1, _ low: String, _ high: String, rest: Double = 0) {
        (self.title, _value, self.range, self.low, self.high, self.rest) = (title, value, range, low, high, rest)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                if value != rest { ResetButton { value = rest } }
            }
            Slider(value: Binding { paced.held ?? value } set: { paced.offer($0) { value = $0 } }, in: range) { Text(title) } minimumValueLabel: { word(low) } maximumValueLabel: { word(high) }.labelsHidden()
        }
    }

    private func word(_ text: String) -> some View { Text(text).font(.caption).foregroundStyle(Color.secondary).frame(minWidth: 38) }
}

struct ResetButton: View {
    let action: () -> Void

    var body: some View {
        Button(StudioWords.reset, systemImage: "arrow.uturn.backward.circle", action: action)
            .labelStyle(.iconOnly).buttonStyle(.plain).foregroundStyle(.secondary).help(StudioWords.resetHint)
    }
}
