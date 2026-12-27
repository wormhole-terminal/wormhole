import DesignSystem
import SwiftUI
import WordsModel

struct SheetFooter: View {
    let shown: Int
    let total: Int
    let hotkey: String?
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: Space._2) {
            Group {
                Text(Words.text(
                    "palette-sheet-count", ["shown": .whole(shown), "total": .whole(total)],
                    fallback: "\(shown) of \(total) shortcuts"))
                    .monospacedDigit()
                Text("·").accessibilityHidden(true)
                Text(Words.text("palette-sheet-hint", fallback: "Search by name or key combination"))
                if let hotkey {
                    Label(hotkey, systemImage: "globe")
                        .help(Words.text("palette-sheet-hotkey", fallback: "Show or hide Wormhole from any app"))
                }
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            .lineLimit(1)
            Spacer(minLength: 0)
            Button(action: dismiss) {
                Text(Words.text("palette-sheet-done", fallback: "Done")).frame(minWidth: 64)
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .controlSize(.large)
        }
        .padding(.leading, Space._4 + Space._1)
        .padding(.trailing, Space._4)
        .frame(height: 56)
    }
}
