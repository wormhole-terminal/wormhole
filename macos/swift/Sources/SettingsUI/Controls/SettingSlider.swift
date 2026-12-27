// A slider with its value and tick labels (`style::slider_control`): the system slider with the schema's marks under the
// track and the value as quiet tabular text beside it. The owner writes what it reports, at the pace of `Paced`.

import DesignSystem
import SettingsModel
import SwiftUI

struct SettingSlider: View {
    let spec: ControlSpec.Slider
    let value: Double
    let label: String
    /// The opacity slider: off, with its value quiet, while Reduce Transparency or Increase Contrast makes every window opaque.
    var offWhenOpaque = false
    let onChange: @MainActor (Double) -> Void
    @Environment(\.tokens) private var tokens
    @Environment(\.reduceTransparency) private var reduceTransparency
    @Environment(\.increaseContrast) private var increaseContrast

    @State private var paced = Paced<Double>()

    private var shown: Double { paced.held ?? value }
    private var off: Bool { offWhenOpaque && (reduceTransparency || increaseContrast) }

    var body: some View {
        HStack(spacing: Space._3) {
            // The ticks form of the system slider has no step: the value is snapped to the schema's step here.
            Slider(value: Binding(get: { shown }, set: { raw in
                let snapped = spec.min + ((raw - spec.min) / spec.step).rounded() * spec.step
                if abs(snapped - shown) > spec.step / 2 { paced.offer(snapped, send: onChange) }
            }), in: spec.min...spec.max) {
                Text(label)
            } ticks: {
                SliderTickContentForEach(spec.ticks, id: \.self) { tick in
                    SliderTick(tick) { Text(spec.format(tick).replacingOccurrences(of: " %", with: "")) }
                }
            }
            .labelsHidden()
            .accessibilityValue(spec.format(shown))
            .frame(width: SettingsMetric.controlWidth)
            .disabled(off)
            Text(spec.format(shown)).monospacedDigit().foregroundStyle(off ? tokens.textFaint : tokens.textMuted)
                .frame(width: SettingsMetric.stepperValueWidth, alignment: .trailing)
        }
    }
}
