import DesignSystem
import SwiftUI
import WordsModel

struct SheetHeader: View {
    @Binding var filter: String
    let onKey: (FieldKey) -> Bool

    var body: some View {
        HStack(spacing: Space._3) {
            HStack(spacing: Space._3) {
                Image(systemName: "keyboard")
                    .font(.system(size: 19))
                    .frame(width: Metric.titleControl)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text(Words.text("palette-sheet-title", fallback: "Keyboard Shortcuts"))
                    .font(.system(size: 18, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
            }
            .frame(maxHeight: .infinity)
            // Let the panel's native background drag handle the title. The search field remains interactive.
            .allowsHitTesting(false)
            PaletteField(
                text: $filter, placeholder: Words.text("palette-sheet-filter", fallback: "Filter shortcuts"),
                style: .filter, onKey: onKey)
                .controlSize(.large)
                .frame(width: 260)
                .accessibilityLabel(Text(Words.text("palette-sheet-filter", fallback: "Filter shortcuts")))
        }
        .padding(.horizontal, Space._6)
        .frame(height: 68)
    }
}
