// The small buttons of a notice in the panel (`Button::small`): primary or secondary, caption text.

import DesignSystem
import SwiftUI

struct NoticeButton: View {
    let title: String
    var primary = false
    var busy = false
    let action: () -> Void
    @Environment(\.tokens) private var tokens

    var body: some View {
        Button(action: action) {
            Text(title).font(tokens.font(.caption).weight(.medium))
                .foregroundStyle(primary ? tokens.textOnPrimary : tokens.buttonText)
                .padding(.horizontal, Space._3).frame(height: Metric.controlSmall + 2)
                .background(primary ? tokens.primary : tokens.buttonBackground, in: RoundedRectangle(cornerRadius: tokens.metrics.radius))
                .opacity(busy ? 0.6 : 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain).disabled(busy)
    }
}
