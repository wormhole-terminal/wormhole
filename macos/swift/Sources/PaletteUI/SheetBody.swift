import DesignSystem
import PaletteModel
import SwiftUI
import WordsModel

struct ShortcutCategories: View {
    let all: FilteredShortcuts
    @Binding var category: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 2) {
                item(nil, count: all.total)
                Divider().padding(.horizontal, Space._2).padding(.vertical, Space._1)
                ForEach(all.sections) { section in item(section.title, count: section.rows.count) }
            }
            .padding(.horizontal, Space._3)
            .padding(.vertical, Space._4)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: 236)
        .background(Color.primary.opacity(0.035))
    }

    private func item(_ title: String?, count: Int) -> some View {
        let selected = title == category
        return Button { category = title } label: {
            HStack(spacing: Space._3) {
                Image(systemName: symbol(for: title))
                    .font(.system(size: Metric.glyph))
                    .frame(width: Metric.lead)
                    .foregroundStyle(selected ? .white : Color.secondary)
                    .accessibilityHidden(true)
                Text(title ?? Words.text("palette-sheet-all", fallback: "All Shortcuts"))
                    .font(.system(size: 13, weight: .medium))
                    .minimumScaleFactor(0.9)
                    .foregroundStyle(selected ? .white : Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(String(count))
                    .font(.system(size: 12))
                    .monospacedDigit()
                    .foregroundStyle(selected ? .white : Color.secondary)
            }
            .lineLimit(1)
            .padding(.leading, Space._2)
            .padding(.trailing, Space._3)
            .frame(height: 32)
            .background(selected ? Color(nsColor: .selectedContentBackgroundColor) : .clear, in: RoundedRectangle(cornerRadius: 8))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    // Section names are the core keymap's identifiers. Optional sections can disappear.
    private func symbol(for title: String?) -> String {
        switch title {
        case nil: "square.grid.2x2"
        case "Windows & terminals": "macwindow"
        case "View & panels": "sidebar.left"
        case "Terminal": "terminal"
        case "Find anything": "magnifyingglass"
        case "Notes": "note.text"
        case "App": "app"
        default: "keyboard"
        }
    }
}

struct SheetBody: View {
    let sections: [ShortcutSection]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                if sections.isEmpty {
                    Text(Words.text("palette-sheet-none", fallback: "No shortcut matches"))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, Space._6)
                }
                ForEach(sections) { section in
                    Text(section.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.top, Space._4)
                        .padding(.bottom, Space._2)
                    ForEach(section.rows) { ShortcutLine(row: $0) }
                }
            }
            .padding(.top, Space._1)
            .padding(.horizontal, Space._6)
            .padding(.bottom, Space._4)
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
