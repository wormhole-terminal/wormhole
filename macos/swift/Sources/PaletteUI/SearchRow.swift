import DesignSystem
import PaletteModel
import SwiftUI

struct SearchRow: View {
    let scope: PaletteScope
    @Binding var text: String
    let onKey: (FieldKey) -> Bool

    var body: some View {
        HStack(spacing: Space._2) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 22))
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            PaletteField(text: $text, placeholder: scope.placeholder, style: .spotlight, onKey: onKey)
                .accessibilityLabel(Text(scope.placeholder))
            Text("esc").font(.caption).foregroundStyle(.tertiary)
        }
        .padding(.horizontal, Space._6)
        .frame(height: 60)
    }
}
