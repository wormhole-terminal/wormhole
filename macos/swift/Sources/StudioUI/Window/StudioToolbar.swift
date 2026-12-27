// The window's toolbar: the person's themes and the ways to a new one, dark or light, undo, what the preview shows, everything
// else there is to do with a theme, and Save.

import DesignSystem
import StudioModel
import SwiftUI
import WorkspaceModel

struct StudioToolbar: ToolbarContent {
    @Bindable var session: StudioSession
    @Bindable var stage: Stage
    private var document: StudioDocument { session.document }

    var body: some ToolbarContent {
        ToolbarItem(placement: .navigation) {
            Menu(StudioWords.newTheme, systemImage: "plus") { themesMenu }.labelStyle(.titleAndIcon)
        }
        ToolbarItem(placement: .principal) {
            Picker(StudioWords.appearance, selection: Binding { document.appearance } set: { document.show($0) }) {
                Label(StudioWords.dark, systemImage: "moon").tag(ThemeAppearance.dark)
                Label(StudioWords.light, systemImage: "sun.max").tag(ThemeAppearance.light)
            }
            .pickerStyle(.segmented).labelStyle(.titleAndIcon)
            .disabled(!document.offers(document.appearance == .dark ? .light : .dark))
        }
        ToolbarItemGroup(placement: .primaryAction) {
            Button(StudioWords.undo(document.undoLabel), systemImage: "arrow.uturn.backward") { document.undo() }
                .disabled(document.undoLabel == nil).help(StudioWords.undo(document.undoLabel))
            Menu(StudioWords.preview, systemImage: "eye") { previewMenu }.help(StudioWords.preview)
            Menu(StudioWords.more, systemImage: "ellipsis") { moreMenu }.help(StudioWords.more)
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(StudioWords.save) { Task { await session.save() } }
                .keyboardShortcut("s").disabled(!session.hasEdits && document.subject.url != nil)
        }
    }

    @ViewBuilder private var themesMenu: some View {
        Button(StudioWords.fromScratch) { session.making = .scratch }
        Button(StudioWords.fromTheme) { session.making = .theme }
        Button(StudioWords.duplicate(document.name)) { session.duplicate() }.keyboardShortcut("s", modifiers: [.command, .shift])
        let own = session.ownThemes
        if !own.isEmpty {
            Section(StudioWords.yourThemes) {
                ForEach(own) { theme in
                    Toggle(theme.name, isOn: Binding { document.subject.url?.path == theme.value } set: { _ in Task { await session.open(theme) } })
                }
            }
        }
    }

    /// What the preview shows; nothing here is part of the theme.
    @ViewBuilder private var previewMenu: some View {
        let state = stage.hub.state
        Toggle(StudioWords.sidebar, isOn: Binding { state.sidebarVisible } set: { _ in stage.hub.send(.toggleSidebar) })
        Toggle(StudioWords.rightPanel, isOn: Binding { state.panelVisible } set: { _ in stage.hub.send(.togglePanel) })
        Picker(StudioWords.panelShows, selection: Binding { state.panelTab } set: { stage.hub.send(.showPanelTab($0)) }) {
            ForEach(PanelTab.barOrder, id: \.self) { Text($0.title).tag($0) }
        }
    }

    @ViewBuilder private var moreMenu: some View {
        Button(StudioWords.use) { Task { await session.use() } }.disabled(document.inUse)
        if document.canFollowSystem { Button(StudioWords.useWithMatchSystem) { document.followSystem() } }
        // Dark and light are in the toolbar; a theme with more versions than two has them all here.
        if document.file.versions.count > 2 {
            Section(StudioWords.appearance) {
                ForEach(document.file.versions, id: \.self) { version in
                    Toggle(version.replacingOccurrences(of: "_", with: " ").capitalized, isOn: Binding { document.shown == version } set: { _ in document.switchVersion(to: version) })
                }
            }
        }
        Divider()
        Button(StudioWords.revert) { document.revertToSaved() }.disabled(!document.isDirty)
        Button(StudioWords.versions) { session.showsVersions = true }.disabled(document.subject.url == nil)
        if document.update.state == .changed { Button(StudioWords.updateFrom(document.update.from)) { session.askUpdate() } }
        Divider()
        Button(StudioWords.exportJSON) { Task { await session.exportJSON() } }
        Button(StudioWords.copyJSON) { session.copyJSON() }
        Divider()
        Button(StudioWords.trash, role: .destructive) { Task { await session.trash() } }.disabled(document.subject.url == nil)
    }
}
