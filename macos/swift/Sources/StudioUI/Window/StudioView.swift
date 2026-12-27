// The Theme Studio window's content: the app's window in the theme being made, and beside it the few settings, the window's
// options and Fine-Tune.

import DesignSystem
import SettingsModel
import StudioModel
import SwiftUI
import WindowUI

public struct StudioView: View {
    @Bindable var session: StudioSession
    @Bindable var stage: Stage
    let settings: SettingsModel
    let store: ThemeStore

    public var body: some View {
        let document = session.document
        // The window shows the part of the backdrop it stands on: its own picture reaches as far past it as the stage does.
        WindowPreview(hub: stage.hub, look: stage.look) { BackdropView(backdrop: stage.backdrop).padding(Self.margins.negated) }
            .shadow(color: .black.opacity(0.35), radius: 24, y: 10)
            .padding(Self.margins)
            .background { BackdropView(backdrop: stage.backdrop) }
            .overlay(alignment: .bottom) { BackdropPicker(picked: $stage.backdrop).padding(.bottom, 12) }
            .frame(minWidth: 860, maxWidth: .infinity, minHeight: 560, maxHeight: .infinity)
            .inspector(isPresented: .constant(true)) { inspector.inspectorColumnWidth(330) }
            .toolbar { StudioToolbar(session: session, stage: stage) }
            .sheet(item: $session.making) { NewThemeSheet(session: session, start: $0) }
            .sheet(isPresented: $session.showsVersions) { VersionsSheet(document: document) { session.showsVersions = false }.themed(store) }
            .sheet(isPresented: $session.showsUpdate) {
                UpdateSheet(check: document.update, apply: { session.applyUpdate() }, cancel: { session.showsUpdate = false }).themed(store)
            }
            .navigationTitle(document.name)
            .navigationSubtitle(document.follows ? StudioWords.follows(document.appearance) : document.isDirty ? StudioWords.unsaved : "")
            .preferredColorScheme(document.appearance.colorScheme)
            .tint(document.tokens.primary)
            // Esc closes the window (asking about unsaved edits as the red light does).
            .onExitCommand { session.window?.performClose(nil) }
            .onChange(of: store.shownPick) { document.refreshInUse() }
            // Increase Contrast turned on or off in System Settings: the draft is resolved again for it.
            .onChange(of: document.increaseContrast) { document.refresh() }
    }

    /// Round the window, with room for the backdrops under it.
    private static let margins = EdgeInsets(top: 28, leading: 28, bottom: 68, trailing: 28)

    private var inspector: some View {
        VStack(spacing: 0) {
            Picker(StudioWords.title, selection: $session.tab) { ForEach(StudioTab.allCases) { Text(StudioWords.tab($0)).tag($0) } }
                .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 20).padding(.vertical, 10)
            NoticeBar(session: session)
            switch session.tab {
            case .theme: ThemeForm(session: session)
            case .window: WindowForm(settings: settings)
            case .fine: FineTune(document: session.document)
            }
        }
    }
}

extension EdgeInsets {
    fileprivate var negated: EdgeInsets { EdgeInsets(top: -top, leading: -leading, bottom: -bottom, trailing: -trailing) }
}
