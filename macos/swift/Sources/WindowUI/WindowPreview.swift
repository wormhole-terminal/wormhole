// The window inside another one: the same columns, title rows and terminal the app draws, over a picture of a desktop in place
// of the real one, with drawn traffic lights. It leaves the window it stands in alone (no lights moved, no keyboard taken) and
// answers no click. The Theme Studio shows a theme on it.

import DesignSystem
import SwiftUI
import WorkspaceModel

public struct WindowPreview<Desktop: View>: View {
    let hub: WindowHub
    let look: WindowLook
    @ViewBuilder let desktop: Desktop
    @State private var widths = PaneLayout(sidebarWidth: 270, panelWidth: 280)
    @State private var sidebarSlide = ColumnSlide(open: true)
    @State private var panelSlide = ColumnSlide(open: true)
    @State private var drag: WorkspaceRootView.DragState?

    public init(hub: WindowHub, look: WindowLook, @ViewBuilder desktop: () -> Desktop) {
        (self.hub, self.look, self.desktop) = (hub, look, desktop())
    }

    public var body: some View {
        let shape = RoundedRectangle(cornerRadius: 16)
        WindowBody(
            hub: hub, widths: $widths, facts: WindowFacts(edge: look.margins.edge),
            sidebarSlide: sidebarSlide, panelSlide: panelSlide, drag: $drag, animates: false
        )
        .background { PreviewBackdrop(desktop: desktop) }
        .overlay(alignment: .topLeading) { lights }
        .environment(look)
        .environment(\.codeFont, look.codeFont)
        .environment(hub.focus)
        .environment(\.windowFront, false)
        .environment(\.cardGlass, look.glassOn)
        .themed(look.themes)
        .clipShape(shape)
        .overlay { shape.strokeBorder(.white.opacity(look.themes.appearance == .dark ? 0.18 : 0.5), lineWidth: 0.5) }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .task { hub.panel.follow(folder: hub.state.selectedPath, terminal: hub.state.selected) }
    }

    private var lights: some View {
        HStack(spacing: 9) {
            ForEach([Color(red: 1, green: 0.37, blue: 0.34), Color(red: 1, green: 0.74, blue: 0.18), Color(red: 0.16, green: 0.79, blue: 0.25)], id: \.self) {
                Circle().fill($0).frame(width: 14, height: 14)
            }
        }
        .frame(height: Chrome.titleHeight)
        .padding(.leading, look.margins.edge ?? Chrome.lightsX)
    }
}

/// The desktop as the window's opacity and blur let it through.
private struct PreviewBackdrop<Desktop: View>: View {
    let desktop: Desktop
    @Environment(WindowLook.self) private var look
    @Environment(\.chrome) private var colours

    var body: some View {
        if look.isTranslucent {
            // The blur material as `translucent.rs` estimates it: the desktop blurred under a veil of 45 %.
            let veil = look.themes.appearance == .dark ? Color(red: 0.11, green: 0.11, blue: 0.12) : Color(red: 0.96, green: 0.96, blue: 0.965)
            desktop.blur(radius: look.blurShown ? 40 : 0, opaque: true).overlay(look.blurShown ? veil.opacity(0.45) : .clear)
        } else {
            colours.terminal
        }
    }
}
