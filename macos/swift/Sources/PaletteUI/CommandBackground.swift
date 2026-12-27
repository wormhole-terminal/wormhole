import AppKit
import DesignSystem
import SwiftUI

/// Tint the translucent command palette so terminal text underneath never competes with the results.
struct CommandBackground: View {
    @Environment(\.tokens) private var tokens
    @Environment(\.reduceTransparency) private var reduceTransparency
    @Environment(\.increaseContrast) private var increaseContrast

    var body: some View {
        if reduceTransparency || increaseContrast {
            Color(nsColor: .windowBackgroundColor)
        } else {
            BackgroundEffect()
                .overlay { tokens.surfaceWindow.opacity(0.72) }
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
    }
}

private struct BackgroundEffect: NSViewRepresentable {
    @Environment(\.colorScheme) private var scheme

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
    }
}
