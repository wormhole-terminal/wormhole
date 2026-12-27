// The Theme Studio window (View ▸ Theme Studio, `themeStudio`): over the core's theme loader and the data folder's
// `themes` folder, the one the live theme reads its user themes from. Without the core there is no loader, and it says so.

import AppKit
import DesignSystem
import Foundation
import SettingsModel
import StudioModel
import StudioUI
import TerminalCore
import TerminalMetal
import WindowUI

#if WITH_UNIFFI
    import AuxBridge
    import AuxModel
    import StudioBridge
    import UniFFISource
    import WormholeBindings
#endif

@MainActor
final class StudioLauncher {
    private let controller = StudioWindowController()
    /// The themes folder, asked when the Studio opens: what the live theme reads its user themes from
    /// (`ThemeStore.themesDirectory`), else the data folder's own.
    private let themesFolder: @MainActor () -> URL
    /// The token the control folder's `studio-select` chose, which `studio-set` sets.
    var drivenToken: String?

    init(dataDirectory: URL, themesFolder: (@MainActor () -> URL)? = nil, keyChanged: @escaping @MainActor () -> Void = {}) {
        controller.onKeyChange = keyChanged
        self.themesFolder = themesFolder ?? { dataDirectory.appendingPathComponent("themes") }
    }

    var document: StudioDocument? { controller.document }
    var session: StudioSession? { controller.activeSession }
    var stage: Stage? { controller.stage }
    var isOpen: Bool { controller.isOpen }

    /// What the Edit menu's Undo and Redo name while the Studio is the key window: its draft's own steps (`publish_edit_titles`);
    /// nil in any other window.
    var editTitles: (undo: String?, redo: String?)? {
        guard controller.isKey, let document = controller.document else { return nil }
        return (document.undoLabel, document.redoLabel)
    }

    /// The menu's Save theme and Duplicate, Export JSON and Copy JSON.
    func saveTheme() async { await controller.saveTheme() }
    func duplicateTheme() { controller.duplicateTheme() }
    func setOutputs(_ outputs: StudioOutputs) { controller.outputs = outputs }
    func exportJSON() async { await controller.exportJSON() }
    func copyJSON() { controller.copyJSON() }

    /// ⌥⌘, opens the Studio, and closes an open one (asking about unsaved edits as the red light does).
    func toggle(app: AppController) {
        if isOpen { controller.close() } else { show(app: app) }
    }

    /// On the theme in use, its preview drawn with the app's own look and terminal fonts.
    func show(app: AppController) {
        #if WITH_UNIFFI
            let themes = themesFolder()
            try? FileManager.default.createDirectory(at: themes, withIntermediateDirectories: true)
            let environment = StudioEnvironment(
                resolver: FfiThemeResolver(), folder: FfiThemeFolder(directory: themes), files: FfiStudioFiles(directory: themes),
                exportFolder: ExportFolder(
                    recall: { studioExportDir().map { URL(fileURLWithPath: $0) } },
                    remember: { studioRememberExportDir(dir: $0.path) }))
            do {
                try controller.show(
                    theme: app.themes.theme.name, environment: environment, store: app.themes, look: app.look,
                    terminals: Self.sampleTerminals(app), settings: app.settingsModel)
            } catch {
                FileHandle.standardError.write(Data("theme studio: \(error)\n".utf8))  // text: a log line
            }
        #else
            FileHandle.standardError.write(Data("theme studio: needs the Rust library (macos/scripts/build-ffi.sh)\n".utf8))  // text: a log line
        #endif
    }

    /// The preview's terminals: a written session, drawn as the person's own terminals are. They run nothing.
    private static func sampleTerminals(_ app: AppController) -> TerminalViews {
        let configuration = app.options.rendererConfiguration().0
        return TerminalViews { [weak app] _ in
            guard let view = try? MetalTerminalView(source: MockFrameSource(.init(scenario: .session, hertz: 1)), configuration: configuration) else { return nil }
            app?.terminalLook.dress(view)
            return view
        }
    }
}
