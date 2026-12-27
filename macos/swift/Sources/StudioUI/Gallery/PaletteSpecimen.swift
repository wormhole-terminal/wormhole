import DesignSystem
import PaletteUI
import SwiftUI
import WorkspaceModel

struct PaletteSpecimen: View {
    enum Shown { case none, palette, sheet }
    @State var shown = Shown.none
    @Environment(\.tokens) private var tokens

    var body: some View {
        VStack(alignment: .leading, spacing: Space._2) {
            HStack(spacing: Space._2) {
                Button(StudioWords.showPalette) { shown = shown == .palette ? .none : .palette }
                Button(StudioWords.showSheet) { shown = shown == .sheet ? .none : .sheet }
                Spacer(minLength: 0)
            }
            .buttonStyle(.bordered).controlSize(.small)
            switch shown {
            case .none: EmptyView()
            case .palette: PaletteView(state: MockWorkspace.state, send: { _ in }, dismiss: { shown = .none }).stage
            case .sheet: ShortcutSheetView(dismiss: { shown = .none }).stage
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private extension View {
    /// Show the panel contents inline in the gallery.
    var stage: some View {
        frame(height: 480).clipShape(RoundedRectangle(cornerRadius: 10)).transition(.opacity)
    }
}
