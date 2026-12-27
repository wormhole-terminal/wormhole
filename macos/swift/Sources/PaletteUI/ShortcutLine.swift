// One shortcut of the sheet: its label (what the filter found marked) and its keys at the right, each as a key cap,
// or for a run the first and the last with "…" between.

import DesignSystem
import PaletteModel
import SwiftUI
import WordsModel

struct ShortcutLine: View {
    let row: ShortcutRow

    var body: some View {
        HStack(spacing: Space._2) {
            Text(MarkedText.title(row.label, ranges: row.hit.map { [$0] } ?? [], mark: .accentColor, size: 13))
                .font(.system(size: 13))
                .lineLimit(1)
            Spacer(minLength: 0)
            HStack(spacing: Space._1) { caps }
        }
        .frame(height: 31)
        .overlay(alignment: .bottom) { Divider() }
        .help(row.label)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text(spoken))
    }

    private var spoken: String {
        let keys = row.keys.map { KeyCapSpeech.words($0.glyphs) }.joined(separator: ", ")
        return Words.text("palette-sheet-spoken", ["label": .text(row.label), "keys": .text(keys)], fallback: "\(row.label), \(keys)")
    }

    @ViewBuilder private var caps: some View {
        if row.isRun {
            if let first = row.keys.first { keyCap(first.glyphs) }
            if row.keys.count > 1, let last = row.keys.last {
                Text("…").font(.system(size: 12)).foregroundStyle(.secondary)
                keyCap(last.glyphs)
            }
        } else {
            ForEach(Array(row.keys.enumerated()), id: \.offset) { keyCap($1.glyphs) }
        }
    }

    private func keyCap(_ keys: String) -> some View {
        Text(keys)
            .font(.system(size: 12, weight: .medium))
            .padding(.horizontal, Space._1 + 1)
            .frame(minWidth: 31, minHeight: 21)
            .background(Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
            .fixedSize()
    }
}
