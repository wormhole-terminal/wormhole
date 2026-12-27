import DesignSystem
import PaletteModel
import SwiftUI
import WordsModel

struct ScopeRow: View {
    let scope: PaletteScope
    let choose: @MainActor (PaletteScope) -> Void

    var body: some View {
        Picker(Words.text("palette-scope-label", fallback: "Scope"), selection: Binding(get: { scope }, set: choose)) {
            ForEach(PaletteScope.row, id: \.self) { item in
                Text(item.prefix.map { "\($0)  \(item.title)" } ?? item.title).tag(item)
            }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .padding(.horizontal, Space._1)
        .padding(.bottom, Space._3)
    }
}
