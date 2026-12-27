// The strip at the top of a page that has a scene: one flat rounded stage, as tall as its scene, and under it a
// caption where the picture needs one. Appearance uses the width for the window itself so its picker stays in reach.

import DesignSystem
import SettingsModel
import SwiftUI

struct PreviewStrip: View {
    let model: SettingsModel
    let scene: PreviewScene
    @Environment(\.tokens) private var tokens

    var body: some View {
        Group {
            if scene == .window {
                sceneView.help(scene.caption ?? scene.spoken)
            } else {
                stage
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(scene.spoken)
    }

    private var stage: some View {
        let shape = RoundedRectangle(cornerRadius: tokens.metrics.radiusLg)
        return VStack(alignment: .leading, spacing: Space._2) {
            sceneView.padding(Space._4)
                .frame(maxWidth: .infinity)
                .frame(height: scene.stageHeight)
                .background(tokens.settingsGroup, in: shape)
                .clipShape(shape)
                // Under Increase Contrast, where a faint fill is no edge, the stage gets `card.edge` (`preview_frame`).
                .contrastOutline(shape, \.cardEdge)
            if let caption = scene.caption {
                Text(caption).textRole(.caption).foregroundStyle(tokens.textMuted)
                    .lineLimit(1).padding(.horizontal, Space._4)
            }
        }
    }

    @ViewBuilder private var sceneView: some View {
        switch scene {
        case .window: WindowScene(model: model)
        case .fonts: FontsScene(model: model)
        case .motion: MotionScene(model: model)
        case .sidebar: SidebarScene(model: model, withAgents: false)
        case .agents: SidebarScene(model: model, withAgents: true)
        case .notifications: NotificationsScene(model: model)
        case .menuBar: MenuBarScene(model: model)
        case .hotkey: HotkeyScene(model: model)
        case .git: GitScene(model: model)
        }
    }
}
