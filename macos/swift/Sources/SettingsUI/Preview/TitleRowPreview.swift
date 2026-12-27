// The title row over its list of parts: the window's own view (`TitleRowView`) with a sample terminal that has something
// to say for every part, so what it shows is what the window will draw.

import DesignSystem
import PanesModel
import PanesUI
import SwiftUI

struct TitleRowPreview: View {
    let order: [String]
    /// The status bar says how the terminal is doing, so the title row does not.
    let statusInBar: Bool
    @Environment(\.tokens) private var tokens

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: tokens.metrics.radius)
        GeometryReader { card in
            let scale = min(1, card.size.width / SettingsMetric.titlePreviewWidth)
            row.frame(width: card.size.width / scale, height: Metric.titleRow)
                .scaleEffect(scale, anchor: .topLeading)
                .offset(y: Metric.titleRow * (1 - scale) / 2)
        }
        .frame(height: Metric.titleRow)
        .background(tokens.surfaceWindow, in: shape)
        .overlay { shape.strokeBorder(tokens.border, lineWidth: tokens.metrics.borderWidth) }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var row: some View {
        TitleRowView(facts: TitleSamples.settings(TitleRow(order.compactMap(TitlePart.init(rawValue:))), status: !statusInBar), backend: SampleOpenIn())
            .padding(.horizontal, Space._2)
    }
}
