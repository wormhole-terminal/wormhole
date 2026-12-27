// The backdrops to choose from, as small pictures under the preview's window.

import SwiftUI

struct BackdropPicker: View {
    @Binding var picked: Backdrop

    var body: some View {
        HStack(spacing: 8) {
            ForEach(Backdrop.allCases) { backdrop in
                Button { picked = backdrop } label: {
                    BackdropView(backdrop: backdrop).frame(width: 44, height: 28).clipShape(.rect(cornerRadius: 6))
                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(.separator) }
                        .padding(3)
                        .overlay { if backdrop == picked { RoundedRectangle(cornerRadius: 9).strokeBorder(.primary, lineWidth: 2) } }
                }
                .buttonStyle(.plain).help(StudioWords.backdrop(backdrop)).accessibilityLabel(StudioWords.backdrop(backdrop))
                .accessibilityAddTraits(backdrop == picked ? .isSelected : [])
            }
        }
        .padding(.horizontal, 8).padding(.vertical, 5)
        .glassEffect(.regular, in: .capsule)
        .accessibilityElement(children: .contain).accessibilityLabel(StudioWords.backdrops)
    }
}
