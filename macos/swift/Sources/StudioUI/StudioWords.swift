// What the Studio window says, one function per Fluent message of `crates/wormhole-text/locales/en/studio.ftl` and
// `swift-studio.ftl`. The English beside each key is what shows without the core's catalogue.

import DesignSystem
import Foundation
import StudioModel
import WordsModel

enum StudioWords {
    private static func text(_ key: StaticString, _ english: String.LocalizationValue) -> String {
        Words.text(key, fallback: String(localized: key, defaultValue: english))
    }
    private static func text(_ key: StaticString, _ args: [String: WordValue], _ english: String.LocalizationValue) -> String {
        Words.text(key, args, fallback: String(localized: key, defaultValue: english))
    }

    static var title: String { text("studio-title", "Theme Studio") }
    static var unsaved: String { text("studio-unsaved", "Unsaved") }
    static var save: String { text("studio-save-theme", "Save theme") }
    static var saveShort: String { text("studio-save", "Save") }
    static var exportJSON: String { text("studio-export-json", "Export JSON…") }
    static var copyJSON: String { text("studio-copy-json", "Copy JSON") }
    static var revert: String { text("studio-menu-revert", "Revert to Saved") }
    static var versions: String { text("studio-menu-versions", "Browse All Versions…") }
    static var trash: String { text("studio-menu-trash", "Move to Trash…") }
    static func undo(_ step: String?) -> String { step.map { text("studio-undo-button", ["step": .text($0)], "Undo \($0)") } ?? text("studio-undo-nothing", "Undo") }
    static func redo(_ step: String?) -> String { step.map { text("studio-redo-button", ["step": .text($0)], "Redo \($0)") } ?? text("studio-redo-nothing", "Redo") }
    static var light: String { text("studio-appearance-light", "Light") }
    static var dark: String { text("studio-appearance-dark", "Dark") }
    static var appearance: String { text("studio-appearance-label", "Appearance") }
    static var reveal: String { text("studio-reveal", "Reveal in Finder") }
    static var reset: String { text("studio-reset", "Reset") }
    static func versionsTitle(_ name: String) -> String { text("studio-versions-title", ["name": .text(name)], "Versions of “\(name)”") }
    static func original(_ when: String) -> String { text("studio-versions-original", ["when": .text(when)], "\(when) · original file") }
    static var restore: String { text("studio-versions-restore", "Restore") }
    static var done: String { text("studio-versions-done", "Done") }
    static var versionsNote: String { text("studio-versions-note", "Older saves thin out to one an hour, then one a day. The original file is always kept.") }
    static var versionsEmpty: String { text("studio-versions-empty", "No earlier saves yet. Every save keeps the file it replaces.") }
    static var unreadable: String { text("studio-versions-unreadable", "Can’t be read") }
    static var versionsCurrent: String { text("studio-versions-current", "current") }
    static var namePrompt: String { text("studio-name-prompt", "Name your theme, then press Return.") }
    static func closeMessage(_ name: String) -> String { text("studio-close-message", ["name": .text(name)], "Do you want to save the changes to “\(name)”?") }
    static var dontSave: String { text("studio-dont-save", "Don’t Save") }
    static var cancel: String { text("studio-cancel", "Cancel") }
    static func changedMessage(_ name: String) -> String { text("studio-changed-message", ["name": .text(name)], "“\(name)” was changed by another application.") }
    static var changedDetail: String { text("studio-changed-detail", "Saving replaces those changes. The file as it is now is kept in the theme’s saved versions.") }
    static var overwrite: String { text("studio-overwrite", "Overwrite") }
    static func trashMessage(_ name: String) -> String { text("settings-appearance-trash-message", ["name": .text(name)], "Move “\(name)” to the Trash?") }
    static var trashDetail: String { text("studio-trash-detail", "A theme in use falls back to the default theme, and unsaved edits are dropped.") }
    static var yourThemes: String { text("studio-menu-your-themes", "Your Themes") }
    static var nameField: String { text("studio-name-field", "Theme name") }
    static func updateFrom(_ from: String) -> String { text("studio-update-from", ["from": .text(from)], "Update from \(from)…") }
    static var useWithMatchSystem: String { text("studio-use-with-match-system", "Use with Match system") }
    static var newerDuplicate: String { text("studio-newer-duplicate", "Duplicate") }
    static func newerExplain(_ count: Int) -> String {
        text("studio-newer-explain", ["count": .whole(count)], count == 1 ? "1 value this version doesn’t know was skipped. It shows what it can; the rest is worked out. Saving would drop them, so Theme Studio won’t save over it." : "\(count) values this version doesn’t know were skipped. It shows what it can; the rest is worked out. Saving would drop them, so Theme Studio won’t save over it.")
    }
    static func updateTitle(_ from: String) -> String { text("studio-update-title", ["from": .text(from)], "Update from \(from)?") }
    static func updateCount(_ count: Int, _ date: String) -> String {
        text("studio-update-count", ["count": .whole(count), "date": .text(date)], count == 1 ? "1 value changed since you copied it on \(date). Your own changes stay." : "\(count) values changed since you copied it on \(date). Your own changes stay.")
    }
    static var updateKept: String { text("studio-update-kept", "yours · kept") }
    static var updateApply: String { text("studio-update-apply", "Update") }
    static func existsMessage(_ name: String) -> String { text("studio-exists-message", ["name": .text(name)], "“\(name)” already exists. Do you want to replace it?") }
    static var existsDetail: String { text("studio-exists-detail", "A theme with the same name is in your themes folder. Replacing it overwrites that theme with this draft.") }
    static var replace: String { text("studio-replace", "Replace") }
    static func switchMessage(_ current: String, _ next: String) -> String {
        text("studio-switch-message", ["current": .text(current), "next": .text(next)], "Do you want to save the changes to “\(current)” before opening “\(next)”?")
    }
    static func copyFailed(_ reason: String) -> String { text("studio-copy-failed", ["error": .text(reason)], "Could not save a copy: \(reason)") }
    static var openFailed: String { text("studio-open-failed", "That theme could not be opened.") }


    // The toolbar
    static var newTheme: String { text("studio-new-theme", "New Theme") }
    static var fromScratch: String { text("studio-new-from-scratch", "From Scratch…") }
    static var fromTheme: String { text("studio-new-from-theme", "From a Theme…") }
    static var preview: String { text("studio-preview-menu", "Preview") }
    static var sidebar: String { text("studio-preview-sidebar", "Sidebar") }
    static var rightPanel: String { text("studio-preview-panel", "Right Panel") }
    static var panelShows: String { text("studio-preview-panel-shows", "Right Panel Shows") }
    static var more: String { text("studio-more", "More") }
    static var use: String { text("studio-use-theme", "Use This Theme") }

    // The Theme tab
    static var basedOn: String { text("studio-based-on", "Based on") }
    static var fromNothing: String { text("studio-based-on-nothing", "Nothing, made from scratch") }
    static var colors: String { text("studio-section-colors", "Colours") }
    static var terminalColors: String { text("studio-section-terminal", "Terminal colours") }
    static var soft: String { text("studio-contrast-soft", "Soft") }
    static var strong: String { text("studio-contrast-strong", "Strong") }
    static var muted: String { text("studio-strength-muted", "Muted") }
    static var vivid: String { text("studio-strength-vivid", "Vivid") }
    static var shape: String { text("studio-section-shape", "Shape") }
    static var square: String { text("studio-corners-square", "Square") }
    static var round: String { text("studio-corners-round", "Round") }
    static var sixteen: String { text("studio-sixteen-colors", "The terminal’s 16 colours") }
    static var everyColor: String { text("studio-every-color", "Every single colour") }
    static var openFineTune: String { text("studio-open-fine-tune", "Open Fine-Tune") }
    static var followsNote: String { text("studio-follows-note", "A theme that follows another version sets only what you change here.") }
    static var workedOutNote: String { text("studio-worked-out-note", "Everything else in the app follows these settings.") }
    static var resetHint: String { text("studio-reset-hint", "Back to the worked-out value") }

    // The Window tab
    static var windowBackground: String { text("studio-window-background", "Background") }
    static var windowSidebar: String { text("studio-window-sidebar", "Sidebar") }
    static var windowTerminal: String { text("studio-window-terminal", "Terminal") }
    static var windowMore: String { text("studio-window-more", "More") }
    static var textSize: String { text("studio-window-text-size", "Text size") }
    static var windowNote: String { text("studio-window-note", "These are your own settings. They change your windows right away and stay the same with every theme.") }

    // Fine-Tune
    static var searchColors: String { text("studio-fine-search", "Search colours") }
    static var changed: String { text("studio-fine-changed", "Changed") }
    static var changedHint: String { text("studio-fine-changed-hint", "Show only what you set by hand") }
    static var nothingChanged: String { text("studio-fine-nothing", "Nothing changed by hand") }
    static var nothingChangedNote: String { text("studio-fine-nothing-note", "Set a colour here and it stays as it is, whatever the settings say.") }
    static var lowContrast: String { text("studio-fine-low-contrast", "Hard to read here. Click to fix it.") }

    // New Theme
    static var scratchNote: String { text("studio-new-scratch-note", "Pick two colours. The rest is worked out from them, and you can change all of it later.") }
    static var copyNote: String { text("studio-new-copy-note", "You get a copy to change. The original stays as it is.") }
    static var searchThemes: String { text("studio-new-search", "Search themes") }
    static var myTheme: String { text("studio-new-default-name", "My Theme") }
    static var create: String { text("studio-new-create", "Create") }
    static var backdrops: String { text("studio-backdrops", "Preview background") }
    static var closeDetail: String { text("studio-unsaved-lost", "Your changes are lost if you don’t save them.") }

    // The choices
    static func start(_ value: NewThemeStart) -> String {
        switch value {
        case .scratch: text("studio-start-scratch", "From Scratch")
        case .theme: text("studio-start-theme", "From a Theme")
        }
    }
    static func tab(_ value: StudioTab) -> String {
        switch value {
        case .theme: text("studio-tab-theme", "Theme")
        case .window: text("studio-tab-window", "Window")
        case .fine: text("studio-tab-fine", "Fine-Tune")
        }
    }
    static func style(_ value: PaletteStyle) -> String {
        switch value {
        case .own: text("studio-style-own", "Theme’s own")
        case .balanced: text("studio-style-balanced", "Balanced")
        case .pastel: text("studio-style-pastel", "Pastel")
        case .neon: text("studio-style-neon", "Neon")
        case .earthy: text("studio-style-earthy", "Earthy")
        case .mono: text("studio-style-mono", "One colour")
        }
    }
    static func backdrop(_ value: Backdrop) -> String {
        switch value {
        case .grey: text("studio-backdrop-grey", "Grey")
        case .black: text("studio-backdrop-black", "Black")
        case .white: text("studio-backdrop-white", "White")
        case .dunes: text("studio-backdrop-dunes", "Dunes")
        case .currents: text("studio-backdrop-currents", "Currents")
        case .shapes: text("studio-backdrop-shapes", "Shapes")
        }
    }
    /// The width of the lines round things; the usual ones by a word.
    static func lines(_ width: Double) -> String {
        switch width {
        case 0: text("studio-lines-none", "None")
        case 1: text("studio-lines-thin", "Thin")
        case 2: text("studio-lines-bold", "Bold")
        default: points(width)
        }
    }
    /// A colour of the terminal's sixteen, by the name it goes by.
    static func ansi(_ slot: Int) -> String {
        let name = switch slot % 8 {
        case 0: text("studio-ansi-black", "Black")
        case 1: text("studio-ansi-red", "Red")
        case 2: text("studio-ansi-green", "Green")
        case 3: text("studio-ansi-yellow", "Yellow")
        case 4: text("studio-ansi-blue", "Blue")
        case 5: text("studio-ansi-magenta", "Magenta")
        case 6: text("studio-ansi-cyan", "Cyan")
        default: text("studio-ansi-white", "White")
        }
        return slot < 8 ? name : text("studio-ansi-bright", ["name": .text(name)], "Bright \(name)")
    }

    // With a value in them
    static func duplicate(_ name: String) -> String { text("studio-menu-duplicate", ["name": .text(name)], "Duplicate “\(name)”") }
    static func points(_ value: Double) -> String {
        let number = value.formatted(.number.precision(.fractionLength(0...1)))
        return text("studio-points", ["value": .text(number)], "\(number) pt")
    }
    static func searchCount(_ count: Int) -> String { text("studio-fine-search-count", ["count": .whole(count)], "Search \(count) values") }
    static func resetAll(_ count: Int) -> String { text("studio-fine-reset-all", ["count": .whole(count)], "Reset All (\(count))") }
    /// The subtitle of a pair's appearance that is worked out from the other one.
    static func follows(_ shown: ThemeAppearance) -> String {
        shown == .dark ? text("studio-follows-light", "Follows Light") : text("studio-follows-dark", "Follows Dark")
    }
}
