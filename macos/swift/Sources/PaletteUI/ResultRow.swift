import DesignSystem
import PaletteModel
import SwiftUI
import WorkspaceModel

struct ResultRow: View {
    let result: PaletteResult
    let scope: PaletteScope
    let isSelected: Bool
    let isHovered: Bool
    @Environment(\.codeFont) private var codeFont

    private var command: Command { result.command }
    private var detail: String? { scope == .terminals ? command.scopedDetail ?? command.detail : command.detail }

    private var muted: Color { isSelected ? .white.opacity(0.85) : .secondary }
    /// The agent's question, under the name, in the Terminals scope.
    private var second: String? { result.hasSecondLine(in: scope) ? command.second : nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Space._2) {
                lead
                title
                if let detail {
                    Text(detail)
                        .font(command.detailIsCode ? codeFont.font(12) : .system(size: 12))
                        .foregroundStyle(muted)
                        .lineLimit(1)
                        .layoutPriority(0)
                }
                Spacer(minLength: 0)
                if let trailing = command.trailing {
                    Text(trailing)
                        .font(command.trailingIsCode ? codeFont.font(12) : .system(size: 12))
                        .foregroundStyle(muted).lineLimit(1)
                }
                // A setting says what ↩ does on the row that is chosen.
                if isSelected, case .setting? = command.target { Text("↩") }
                if let shortcut = command.shortcut { Text(shortcut.glyphs).font(.system(size: 13)).foregroundStyle(muted) }
            }
            if let second {
                Text(second).font(.system(size: 12)).foregroundStyle(muted).lineLimit(1)
                    .padding(.leading, Metric.lead + Space._2)
            }
        }
        .padding(.horizontal, Space._3)
        .frame(height: second == nil ? Metric.paletteRowHeight : Metric.paletteRowTwoLines)
        .foregroundStyle(isSelected ? .white : Color.primary)
        .background(
            isSelected ? Color(nsColor: .selectedContentBackgroundColor) : .primary.opacity(isHovered ? 0.06 : 0),
            in: RoundedRectangle(cornerRadius: 8))
        .marked("palette.row")
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text([command.title, detail, second, spokenKey].compactMap { $0 }.joined(separator: ", ")))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
    }

    private var title: some View {
        let weight: Font.Weight = isSelected ? .semibold : command.isStrong ? .medium : .regular
        let size: CGFloat = 15
        let mark: Color = isSelected ? .white : .accentColor
        return Text(MarkedText.title(command.title, ranges: result.ranges, mark: mark, size: size))
            .font(.system(size: size, weight: weight))
            .lineLimit(1)
            .layoutPriority(1)
    }

    @ViewBuilder private var lead: some View {
        Group {
            switch command.lead {
            case .symbol(let name):
                Image(systemName: name).font(.system(size: Metric.titleGlyph)).foregroundStyle(muted).accessibilityHidden(true)
            case .status(let activity, let told):
                StatusDot(StatusKind(activity, told: told))
            }
        }
        .frame(width: Metric.lead, height: Metric.lead)
    }

    private var spokenKey: String? { command.shortcut.map { KeyCapSpeech.words($0.glyphs) } }
}

extension StatusKind {
    /// What an agent or a program that reports says, else a plain terminal's bell, command or bare prompt
    /// (`StatusGlyph::of`).
    init(_ activity: Activity, told: Bool) {
        self =
            switch activity {
            case .needsInput: told ? .attention : .bell
            case .working: told ? .working : .running
            case .finished: .done
            case .failed: .failed
            case .idle: told ? .idle : .shell
            case .exited: .idle
            }
    }
}
