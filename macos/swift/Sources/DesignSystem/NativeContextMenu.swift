// A native context menu on a SwiftUI view, built as it is asked for: for a menu SwiftUI's `.contextMenu` cannot hold
// (a row of colour dots, app icons) or one the app builds from the core's facts. The catcher lies over the view and
// takes only the secondary click (right, or ⌃-click); every other event passes through to the view under it. A view that
// answers the secondary click with something of its own (a group's popover) gives the catcher an action in place of a menu.

import AppKit
import SwiftUI

extension View {
    /// Right-click and ⌃-click open the menu `make` returns (nil: none).
    public func nativeContextMenu(_ make: @escaping @MainActor () -> NSMenu?) -> some View {
        overlay { NativeMenuCatcher(make: make, run: nil) }
    }

    /// Right-click and ⌃-click run `action` in place of a menu; nil leaves them to the view.
    @ViewBuilder public func onSecondaryClick(_ action: (@MainActor () -> Void)?) -> some View {
        if let action { overlay { NativeMenuCatcher(make: { nil }, run: action) } } else { self }
    }
}

/// What a check that asks a view for its menu sets while it looks for the view (it has no event to show).
@MainActor
public enum NativeContextMenu {
    public static var probing = false
}

private struct NativeMenuCatcher: NSViewRepresentable {
    let make: @MainActor () -> NSMenu?
    let run: (@MainActor () -> Void)?

    func makeNSView(context: Context) -> SecondaryClickCatcher { SecondaryClickCatcher() }
    func updateNSView(_ view: SecondaryClickCatcher, context: Context) { (view.make, view.run) = (make, run) }
}

public final class SecondaryClickCatcher: NSView {
    var make: @MainActor () -> NSMenu? = { nil }
    var run: (@MainActor () -> Void)?

    /// The secondary click's own action, run as the click would; false where the catcher holds a menu. For a check that
    /// right-clicks with no event to route.
    public func click() -> Bool {
        run?()
        return run != nil
    }

    public override func hitTest(_ point: NSPoint) -> NSView? {
        guard !NativeContextMenu.probing else { return super.hitTest(point) }
        guard let event = NSApp.currentEvent else { return nil }
        let secondary = event.type == .rightMouseDown || event.type == .rightMouseUp
            || (event.type == .leftMouseDown && event.modifierFlags.contains(.control))
        return secondary ? super.hitTest(point) : nil
    }

    public override func menu(for event: NSEvent) -> NSMenu? { make() }

    public override func rightMouseDown(with event: NSEvent) {
        if let run { run() } else { super.rightMouseDown(with: event) }
    }

    /// Only a ⌃-click gets here (`hitTest`).
    public override func mouseDown(with event: NSEvent) {
        if let run { run() } else { super.mouseDown(with: event) }
    }
}

/// A native menu item that runs a closure: for a menu built where its actions are (a view's own verbs).
@MainActor
public final class ActionMenuItem: NSMenuItem {
    private let run: () -> Void

    public init(_ title: String, enabled: Bool = true, checked: Bool = false, run: @escaping () -> Void) {
        self.run = run
        super.init(title: title, action: #selector(pick), keyEquivalent: "")
        target = self
        isEnabled = enabled
        state = checked ? .on : .off
    }

    @available(*, unavailable)
    public required init(coder: NSCoder) { fatalError("not decoded") }

    @objc private func pick() { run() }
}

extension EnvironmentValues {
    /// Shows a menu the keys opened under a frame (in the window, from its top left); a test instance keeps it unshown.
    @Entry public var showKeyMenu: @MainActor (NSMenu, CGRect) -> Void = { _, _ in }
}
