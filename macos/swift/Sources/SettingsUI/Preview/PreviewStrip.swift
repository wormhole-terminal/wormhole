// The strip at the top of a page that has a scene (`render_preview_strip`): a quiet head (the label and the
// scene's name), then one flat rounded stage with the scene centred on it, and under it a caption where the
// picture needs one. Appearance uses the width for the window itself so its picker stays in reach.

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
        VStack(alignment: .leading, spacing: Space._2) {
            HStack(spacing: Space._2) {
                Text(SettingsText.preview).textRole(.label).foregroundStyle(tokens.textMuted)
                Text(scene.title).textRole(.label).foregroundStyle(tokens.textFaint)
            }
            .frame(height: Metric.control)
            .padding(.horizontal, Space._4)
            ZStack {
                RoundedRectangle(cornerRadius: tokens.metrics.radiusLg).fill(tokens.settingsGroup)
                sceneView.padding(SettingsMetric.stageInset)
            }
            .frame(height: SettingsMetric.previewHeight - Metric.control - Space._2)
            .clipShape(RoundedRectangle(cornerRadius: tokens.metrics.radiusLg))
            // Under Increase Contrast, where a faint fill is no edge, the stage gets `card.edge` (`preview_frame`).
            .contrastOutline(RoundedRectangle(cornerRadius: tokens.metrics.radiusLg), \.cardEdge)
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
