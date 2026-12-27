// The sidebar (`render_nav`) as the system draws one: a `List` in the sidebar style, so the material, the selection,
// the focus ring, arrow keys and type-select are the system's. The page of what terminals start
// with is its first row, Changed comes next, then the pages in their groups, set apart by space as in System Settings.
// While a search runs each page shows how many results it holds and dims when it holds none; nothing is selected.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct SettingsNav: View {
    @Environment(\.tokens) private var tokens
    let model: SettingsModel
    var focus: FocusState<SettingsFocus?>.Binding

    var body: some View {
        List(selection: Binding(get: { model.showsResults ? nil : model.selection }, set: { open($0) })) {
            if let start = model.schema.sections.first(where: { $0.id == SettingsModel.startID }) {
                row(id: start.id, title: start.title, badge: nil)
            }
            row(id: SettingsModel.changedID, title: SettingsText.changedTitle, badge: changedBadge)
            groupRows
            // The developer page of every control, behind the `components` flag.
            if model.showsComponents {
                Section { row(id: SettingsModel.componentsID, title: Words.text("settings-section-components", fallback: "Components"), badge: nil) }
            }
        }
        .listStyle(.sidebar)
        // The system's large sidebar, whatever size System Settings has for the others: its rows and words.
        .environment(\.sidebarRowSize, .large)
        .marked("settings.nav")
        .focused(focus, equals: .nav)
        // A page that comes or goes (the feature flags, unlocked with ⌃⌥⌘F) slides in or out; Reduce Motion cuts.
        .motion(Motion.layout, value: model.navSections.map(\.id))
        .accessibilityLabel(SettingsText.settings)
    }

    // The list's parts as properties of their own: as one expression the body is more than the type checker gets through.
    private var changedBadge: String? { model.isSearching || model.changedCount == 0 ? nil : "\(model.changedCount)" }

    private var groupRows: some View {
        // One search for the whole list: `hitCounts` searches the index each time it is read, and read for every page's
        // badge and again for its dimming it searched twice per page whenever the list was drawn.
        let counts = model.isSearching ? model.hitCounts : [:]
        return ForEach(groups, id: \.title) { group in
            Section {
                ForEach(group.sections) { section in
                    row(
                        id: section.id, title: section.title, badge: Self.badge(section, searching: model.isSearching, counts: counts),
                        dim: model.isSearching && counts[section.id] == nil, attention: attention(section))
                }
            }
        }
    }

    private func open(_ id: String?) {
        guard let id else { return }
        model.show(id)
    }

    private func row(id: String, title: String, badge: String?, dim: Bool = false, attention: Bool = false) -> some View {
        Label {
            HStack(spacing: Space._2) {
                Text(title)
                if attention { Circle().fill(tokens.statusWarning).frame(width: SettingsMetric.markDot, height: SettingsMetric.markDot).accessibilityHidden(true) }
            }
        } icon: {
            SectionTile(section: id)
        }
            .badge(badge.map { Text($0) })
            .opacity(dim ? 0.5 : 1)
            .tag(id)
    }

    /// The Preview tag, or while a search runs the page's result count (`counts`: the search's results per page).
    static func badge(_ section: SettingsSchema.Section, searching: Bool, counts: [String: Int]) -> String? {
        if searching { return counts[section.id].map(String.init) }
        return section.preview ? SettingsText.previewTag : nil
    }

    /// The same for one page alone, for the control folder's `settings-page`.
    static func badge(_ section: SettingsSchema.Section, _ model: SettingsModel) -> String? {
        badge(section, searching: model.isSearching, counts: model.isSearching ? model.hitCounts : [:])
    }

    /// Coding agents wears a mark while an installed agent's hooks (or a second login's) are only partly there.
    private func attention(_ section: SettingsSchema.Section) -> Bool { Self.attention(section, model) }

    /// The same, for the control folder's `settings-page`.
    static func attention(_ section: SettingsSchema.Section, _ model: SettingsModel) -> Bool {
        guard !model.showsResults, section.id == "agents" else { return false }
        let records = model.host.panelRecords()
        return records.agents.contains { $0.state == .needsRepair } || records.logins.contains { $0.state == .needsRepair }
    }

    /// The sections in nav order under their heading; the first page and Changed have a place of their own.
    private var groups: [(title: String, sections: [SettingsSchema.Section])] {
        var out: [(title: String, sections: [SettingsSchema.Section])] = []
        for section in model.navSections {
            if let last = out.last, last.title == section.navTitle {
                out[out.count - 1].sections.append(section)
            } else {
                out.append((section.navTitle, [section]))
            }
        }
        return out
    }
}
