import AppKit
import DesignSystem
import PlatformModel
import SwiftUI
import Testing

@testable import PlatformUI

/// Renders the folder picker, the shortcut recorder and the status icon over a stand-in window, per
/// theme and contrast, so a person can look at them beside the GPUI app's screenshots. A PNG cannot show motion.
@MainActor @Suite(.serialized) struct PlatformSnapshotTests {
    private static let folder = URL(
        fileURLWithPath: NSTemporaryDirectory() + "wormhole-swift-shots/g-platform")
    private static let themes = ["wormhole.dark", "wormhole.light", "nord", "github_light", "dracula"]

    private func tokens(_ id: String, contrast: Bool) throws -> (ThemeTokens, ThemeAppearance) {
        let theme = try #require(ThemeLibrary.bundled.theme(id: id))
        return (theme.tokens(increaseContrast: contrast), theme.appearance)
    }

    private func write<V: View>(
        _ view: V, named name: String, theme: String, contrast: Bool = false, size: CGSize, reduceTransparency: Bool = false
    ) throws {
        let (tokens, appearance) = try tokens(theme, contrast: contrast)
        ThemeStore.shared.increaseContrast = contrast
        ThemeStore.shared.reduceTransparency = reduceTransparency
        defer { ThemeStore.shared.increaseContrast = false; ThemeStore.shared.reduceTransparency = false }
        let scene = ZStack(alignment: .top) {
            HStack(spacing: 0) {
                tokens.sidebarBackground.frame(width: 160)
                tokens.surfaceWindow
            }
            view.padding(.top, 40).shadow(color: tokens.shadow, radius: 24, y: 12)
        }
        .frame(width: size.width, height: size.height)
        .environment(\.tokens, tokens)
        .environment(\.colorScheme, appearance.colorScheme)
        try render(scene, appearance: appearance, size: size, to: "\(theme)\(contrast ? "-contrast" : "")-\(name)")
    }

    private func render<V: View>(_ scene: V, appearance: ThemeAppearance, size: CGSize, to name: String) throws {
        let host = NSHostingView(rootView: scene)
        let frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: appearance == .dark ? .darkAqua : .aqua)
        window.contentView = host
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.3))
        let rep = try #require(host.bitmapImageRepForCachingDisplay(in: frame))
        host.cacheDisplay(in: frame, to: rep)
        let png = try #require(rep.representation(using: .png, properties: [:]))
        try FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)
        try png.write(to: Self.folder.appendingPathComponent("\(name).png"))
    }

    // MARK: folder picker

    private func pickerDriver(_ text: String) async throws -> FolderPickerDriver {
        let driver = FolderPickerDriver(
            context: PickerContext(cwd: "/Users/wanderer/Projects/terminal", home: "/Users/wanderer"),
            providers: [MockFolders.sample], decorators: [MockFolders.sample])
        driver.open()
        try await Task.sleep(for: .milliseconds(100))
        if !text.isEmpty {
            driver.typed(text)
            try await Task.sleep(for: .milliseconds(100))
        }
        return driver
    }

    @Test func folderPickerImages() async throws {
        let idle = try await pickerDriver(""), typed = try await pickerDriver("pro"), none = try await pickerDriver("zzq")
        for theme in Self.themes {
            try write(FolderPickerView(driver: idle), named: "folder-picker", theme: theme, size: CGSize(width: 640, height: 480))
        }
        for theme in ["wormhole.dark", "wormhole.light"] {
            try write(FolderPickerView(driver: typed), named: "folder-picker-typed", theme: theme, size: CGSize(width: 640, height: 300))
            try write(FolderPickerView(driver: none), named: "folder-picker-none", theme: theme, size: CGSize(width: 640, height: 220))
            try write(FolderPickerView(driver: idle), named: "folder-picker-opaque", theme: theme, size: CGSize(width: 640, height: 480), reduceTransparency: true)
            try write(FolderPickerView(driver: typed), named: "folder-picker-typed", theme: theme, contrast: true, size: CGSize(width: 640, height: 300))
        }
    }

    // MARK: recorder and icon

    private struct RecorderSheet: View {
        @State var none: KeySpec?
        @State var set: KeySpec? = KeySpec([.shift, .command], "space")
        @Environment(\.tokens) private var tokens

        var body: some View {
            VStack(alignment: .leading, spacing: Space._3) {
                Text("Global hotkey").font(.system(size: TextRole.label.size, weight: .semibold)).foregroundStyle(tokens.textPrimary)
                ShortcutRecorder($set, own: nil)
                ShortcutRecorder($none)
                Text("⌘T is New Terminal").font(.system(size: TextRole.caption.size)).foregroundStyle(tokens.statusDanger)
            }
            .padding(Space._4)
            .frame(width: 320, alignment: .leading)
            .background(tokens.surfacePanel)
        }
    }

    @Test func recorderImages() throws {
        for theme in ["wormhole.dark", "wormhole.light", "nord"] {
            try write(RecorderSheet(), named: "recorder", theme: theme, size: CGSize(width: 360, height: 180))
        }
    }

    @Test func statusIconSheet() throws {
        let colors = StatusIconImage.Colors(attention: .systemOrange, done: .systemGreen, danger: .systemRed)
        let states: [(String, Bool, Int?, StatusMark)] = [
            ("idle", false, nil, .none), ("working", true, nil, .none), ("w0", true, 0, .none), ("w1", true, 1, .none), ("w2", true, 2, .none),
            ("w3", true, 3, .none), ("needs-you", false, nil, .needsYou), ("failed", false, nil, .failed), ("finished", false, nil, .finished),
        ]
        for dark in [true, false] {
            let row = HStack(spacing: 18) {
                ForEach(states, id: \.0) { _, filled, frame, mark in
                    Image(nsImage: StatusIconImage.image(filled: filled, frame: frame, mark: mark, colors: colors, description: ""))
                        .renderingMode(mark == .none ? .template : .original)
                        .resizable().frame(width: 84, height: 64)
                        .foregroundStyle(dark ? Color.white : Color.black)
                }
            }
            .padding(20)
            .background(dark ? Color(white: 0.16) : Color(white: 0.92))
            try render(row, appearance: dark ? .dark : .light, size: CGSize(width: 20 + 9 * 102, height: 104), to: "status-icon-\(dark ? "dark" : "light")")
        }
    }
}
