// A floating shortcut reference. The active category narrows the core's search without hiding
// the other categories or changing their counts.

import DesignSystem
import PaletteModel
import SwiftUI

public struct ShortcutSheetView: View {
    private let hidden: [String]
    private let hotkey: String?
    private let dismiss: @MainActor () -> Void
    @State private var filter: String
    @State private var category: String?

    public init(hidden: [String] = [], hotkey: String? = nil, dismiss: @escaping @MainActor () -> Void) {
        self.init(hidden: hidden, hotkey: hotkey, dismiss: dismiss, filter: "")
    }

    init(hidden: [String], hotkey: String?, dismiss: @escaping @MainActor () -> Void, filter: String) {
        self.hidden = hidden
        self.hotkey = hotkey
        self.dismiss = dismiss
        _filter = State(initialValue: filter)
    }

    public var body: some View {
        let all = ListedKeymap.sheet(hidden: hidden, query: "")
        let matches = filter.isEmpty ? all : ListedKeymap.sheet(hidden: hidden, query: filter)
        let active = all.sections.first { $0.id == category }?.id
        let sections = matches.sections.filter { active == nil || $0.id == active }
        VStack(spacing: 0) {
            SheetHeader(filter: $filter, onKey: handle)
            Divider()
            HStack(spacing: 0) {
                ShortcutCategories(all: all, category: Binding(get: { active }, set: { category = $0 }))
                Divider()
                SheetBody(sections: sections)
                    .id(category)
                    .id(filter)
            }
            Divider()
            SheetFooter(shown: sections.reduce(0) { $0 + $1.rows.count }, total: all.total, hotkey: hotkey, dismiss: dismiss)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func handle(_ key: FieldKey) -> Bool {
        switch key {
        case .escape where !filter.isEmpty: filter = ""
        case .escape, .enter: dismiss()
        default: return false
        }
        return true
    }
}
