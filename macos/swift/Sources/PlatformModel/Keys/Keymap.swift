// The app's actions and their keys: one table, read by the menu bar, the shortcut recorder and the context
// menus. It is core's (`keys/keymap/table.rs`). Linked to the Rust core, `PlatformBridge.installKeymap()` reads it
// live (`keymapEntries()`); a build without the FFI reads `keymap.json`, which `macos/scripts/dump-keymap.py` writes
// from the same source, and a test in `PlatformBridgeTests` keeps the two equal.

import Foundation
import Synchronization

public struct Keymap: Sendable {
    public let entries: [KeymapEntry]
    /// The keys macOS keeps for itself, and what for.
    public let systemKeys: [(spec: KeySpec, what: String)]
    /// The menu bar's layout: which actions each menu holds.
    public let layout: [MenuLayout]
    /// AppKit handles the first key of each action in the menu bar, including its submenus.
    public let menuActions: Set<ActionID>
    private let byID: [ActionID: Int]
    private let byKey: [KeySpec: [Int]]

    private struct File: Decodable {
        struct SystemKey: Decodable { var glyphs: String; var what: String }
        var entries: [KeymapEntry]
        var layout: [MenuLayout]
        var systemKeys: [SystemKey]
    }

    public init(entries: [KeymapEntry], systemKeys: [(spec: KeySpec, what: String)], layout: [MenuLayout] = []) {
        self.entries = entries
        self.systemKeys = systemKeys
        self.layout = layout
        byID = Dictionary(entries.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        var index: [KeySpec: [Int]] = [:]
        for (row, entry) in entries.enumerated() {
            for key in entry.keys { index[key.canonical, default: []].append(row) }
        }
        byKey = index
        menuActions = Self.actions(in: layout)
    }

    public init(json: Data) throws {
        let file = try JSONDecoder().decode(File.self, from: json)
        let systemKeys = file.systemKeys.compactMap { key in KeySpec(glyphs: key.glyphs).map { ($0, key.what) } }
        self.init(entries: file.entries, systemKeys: systemKeys, layout: file.layout)
    }

    private static func actions(in layout: [MenuLayout]) -> Set<ActionID> {
        var result: Set<ActionID> = []
        func collect(_ slots: [MenuLayout.Slot]) {
            for slot in slots {
                switch slot {
                case .action(let id): result.insert(id)
                case .submenu(_, let children): collect(children)
                default: break
                }
            }
        }
        for menu in layout { collect(menu.slots) }
        return result
    }

    private static let installed = Mutex<Keymap?>(nil)

    /// The table the app reads: core's own once `install` ran (the Rust core linked), else `bundled`.
    public static var shared: Keymap { installed.withLock { $0 } ?? bundled }

    /// Makes `keymap` the one everything reads. Call once, at launch, before a window asks.
    public static func install(_ keymap: Keymap) { installed.withLock { $0 = keymap } }

    /// The dumped table that ships with the app: what a build without the Rust core reads.
    public static let bundled: Keymap = {
        guard let url = Bundle.module.url(forResource: "keymap", withExtension: "json"),
            let data = try? Data(contentsOf: url), let keymap = try? Keymap(json: data)
        else { preconditionFailure("keymap.json is missing or unreadable: run macos/scripts/dump-keymap.py") }
        return keymap
    }()

    public func entry(_ id: ActionID) -> KeymapEntry? { byID[id].map { entries[$0] } }

    /// The key menus and the sheet show for `id`.
    public func key(_ id: ActionID) -> KeySpec? { entry(id)?.key }

    /// A tooltip that names its key: "Hide sidebar (⌃⌘S)".
    public func withKey(_ text: String, _ id: ActionID) -> String {
        key(id).map { "\(text) (\($0.glyphText))" } ?? text
    }

    /// The action `spec` runs where `scope` applies, live or not.
    public func action(for spec: KeySpec, scope: KeyScope) -> KeymapEntry? {
        firstEntry(for: spec) { $0.scope.overlaps(scope) }
    }

    /// The same key can belong to a list and a terminal. Preserve table order among those rows.
    public func firstEntry(for spec: KeySpec, where accepts: (KeymapEntry) -> Bool) -> KeymapEntry? {
        guard let rows = byKey[spec.canonical] else { return nil }
        for row in rows where accepts(entries[row]) { return entries[row] }
        return nil
    }
}
