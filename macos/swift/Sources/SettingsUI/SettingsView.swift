// The settings window's content: the nav at the left and the page. A search replaces the page
// with its results. Keyboard: F6 / ⇧F6 move between the areas, Esc clears the search and then closes (`onClose`),
// ⌘W closes (the window does that).

import DesignSystem
import FontPickerModel
import FontPickerUI
import SettingsModel
import AppKit
import SwiftUI

public struct SettingsView: View {
    @Bindable var model: SettingsModel
    let onClose: () -> Void
    @FocusState private var focus: SettingsFocus?
    @State private var fonts: FontLibrary
    @State private var optionHeld = false
    @Environment(\.appearsActive) private var appearsActive
    @Environment(\.tokens) private var tokens
    private static let f6 = KeyEquivalent(Character(UnicodeScalar(UInt32(NSF6FunctionKey)) ?? " "))

    public init(model: SettingsModel, onClose: @escaping () -> Void = {}) {
        (self.model, self.onClose) = (model, onClose)
        _fonts = State(initialValue: FontLibrary(rules: model.host.fontRules, system: CoreTextFonts(), recents: FileFontRecents()))
    }

    public var body: some View {
        // The sidebar is always there, as in System Settings: no button hides it, and its edge is not to be pulled.
        NavigationSplitView(columnVisibility: .constant(.all)) {
            SettingsNav(model: model, focus: $focus)
                .background(SidebarLock())
                .toolbar(removing: .sidebarToggle)
                .navigationSplitViewColumnWidth(min: SettingsMetric.navWidth, ideal: SettingsMetric.navWidth, max: SettingsMetric.navWidth)
        } detail: {
            // Each page is its own: a change of page is a cut, never one page's rows turning into the next one's, and it starts at the top.
            page.id(model.showsResults ? "" : model.selection)
                .focusable().focused($focus, equals: .content).focusEffectDisabled()
                .background(tokens.surfaceWindow)
        }
        // The system's search field, in the sidebar's header; Return opens the first result.
        .searchable(text: $model.query, placement: .sidebar, prompt: SettingsText.searchSettings)
        .searchFocused($focus, equals: .search)
        .onSubmit(of: .search) { if let first = model.hits.first { model.jump(to: first) } }
        // The theme enters the system's controls here: their tint (switch, slider, selection) and, in `themed`, light or dark.
        .tint(tokens.primary)
        .secondaryBackdrop(.settings)
        .foregroundStyle(tokens.textPrimary)
        .environment(\.fontLibrary, fonts)
        // A font installed or removed while the window is open: the lists follow by themselves.
        .onReceive(NotificationCenter.default.publisher(for: CoreTextFonts.changed).receive(on: RunLoop.main)) { _ in
            Task { await fonts.refreshInstalled() }
        }
        .environment(\.textScale, SettingsMetric.textScale(model.value("settings_text_size").string))
        // ⌥ shows every row's config key; only in the window in front, so a key let go elsewhere cannot leave them shown.
        .environment(\.optionHeld, optionHeld && appearsActive)
        .onModifierKeysChanged(mask: .option) { _, held in optionHeld = held.contains(.option) }
        .onKeyPress(.escape) { escape() }
        .onKeyPress(keys: [Self.f6], phases: .down) { cycle(backwards: $0.modifiers.contains(.shift)) }
        .onKeyPress(keys: ["f"], phases: .down) { unlockFlags($0) }
        // Locking the feature flags while their page is open takes the page away with its row.
        .onChange(of: model.navSections.map(\.id)) { _, ids in
            if !ids.contains(model.selection), model.selection != SettingsModel.startID, model.selection != SettingsModel.changedID,
                !(model.selection == SettingsModel.componentsID && model.showsComponents), let first = ids.first {
                model.show(first)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(SettingsText.settings)
    }

    @ViewBuilder private var page: some View {
        if model.showsResults {
            ResultsPage(model: model)
        } else if model.selection == SettingsModel.changedID {
            ChangedPage(model: model)
        } else if model.selection == SettingsModel.componentsID, model.showsComponents {
            ComponentsPage()
        } else if let section = model.schema.section(model.selection) {
            SettingsPage(model: model, section: section)
        }
    }

    private func escape() -> KeyPress.Result {
        if model.isSearching {
            model.query = ""
        } else {
            onClose()
        }
        return .handled
    }

    /// ⌃⌥⌘F, in no menu on purpose: unlocks the feature flags in a release (and opens their page), or locks them again.
    private func unlockFlags(_ press: KeyPress) -> KeyPress.Result {
        guard press.modifiers == [.control, .option, .command] else { return .ignored }
        if model.host.toggleFlagsUnlocked() { model.show("featureFlags") }
        return .handled
    }

    private func cycle(backwards: Bool) -> KeyPress.Result {
        focus = (focus ?? .content).next(backwards: backwards)
        return .handled
    }
}
