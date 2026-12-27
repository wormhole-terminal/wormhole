import DesignSystem
import PaletteModel
import SwiftUI

extension PaletteResult {
    /// The agent's question shows under a terminal in the Terminals scope only (core `view.rs`).
    func hasSecondLine(in scope: PaletteScope) -> Bool { scope == .terminals && command.second != nil }
}

struct ResultList: View {
    let rows: [PaletteRow]
    let scope: PaletteScope
    let selection: String?
    @Binding var hovered: String?
    let run: (PaletteResult) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(rows) { row in
                        switch row {
                        case .label(let title, let count): GroupLabel(title: title, count: count)
                        case .result(let result): resultRow(result)
                        case .note(let text): note(text)
                        }
                    }
                }
                .padding(.horizontal, Space._2 + 2)
                .padding(.vertical, Space._1)
            }
            .scrollBounceBehavior(.basedOnSize)
            // The first result brings its label into view with it, so the list opens at its top.
            .onChange(of: selection) { _, id in
                guard let id else { return }
                let first = rows.first { $0.result != nil }?.id
                if id == first, let top = rows.first?.id { proxy.scrollTo(top, anchor: .top) } else { proxy.scrollTo(id) }
            }
        }
    }

    private func resultRow(_ result: PaletteResult) -> some View {
        ResultRow(result: result, scope: scope, isSelected: result.id == selection, isHovered: result.id == hovered)
            .id(result.id)
            .onHover { inside in
                if inside { hovered = result.id } else if hovered == result.id { hovered = nil }
            }
            .onTapGesture { run(result) }
            .accessibilityAction { run(result) }
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(.secondary)
            .padding(.horizontal, Space._4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: Metric.paletteRowHeight)
    }
}
