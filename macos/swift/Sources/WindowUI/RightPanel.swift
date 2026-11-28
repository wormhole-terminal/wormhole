// The right panel: its tab bar in the title row's height and the chosen tab's body below it. The body slides
// 10 pt in from the side of the tab it came from, fading in over 140 ms easing out, and the old one is gone
// at once (`view::motion::tabs::content`). Reduce Motion keeps only the fade.

import DesignSystem
import PanelUI
import SwiftUI
import WorkspaceModel

struct RightPanel: View {
    let hub: WindowHub
    /// The tab before this one, for which side the new body comes from. It is set after the body that needs it
    /// was built, so while that body is built it still holds the tab that was left.
    @State private var before: PanelTab?
    @Environment(\.reduceMotion) private var reduceMotion
    @Environment(\.columnMargins) private var margins

    static let contentIn = Animation.timingCurve(0.2, 0, 0, 1, duration: 0.14)
    static let contentSlide: CGFloat = 10

    private var tab: PanelTab { hub.state.panelTab }
    private var controller: PanelController { hub.panel }

    var body: some View {
        VStack(spacing: 0) {
            PanelTabBar(tab: tab, tabs: hub.panelTabs, select: { hub.send(.showPanelTab($0)) }, badges: badges,
                        spoken: { hub.spokenTab(named: $0.rawValue) }, tip: { controller.host.keyed($0.title, action: MenuStateMaker.tabAction($0).rawValue) })
                // The Notes tab's one action sits in the strip beside the panel toggle (`stash_button`).
                .overlay(alignment: .trailing) {
                    if tab == .notes { StashPromptButton(controller: controller).padding(.trailing, margins.panelToggleSlot) }
                }
            PanelBody(tabName: tab.rawValue, controller: controller)
                .id(tab)
                .environment(\.showKeyMenu, hub.actions.showKeyMenu)
                .transition(.asymmetric(insertion: arrival, removal: .identity))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
        }
        .animation(Self.contentIn, value: tab)
        .onChange(of: tab) { before = tab }
        .onAppear { before = tab }
    }

    /// The counts the strip shows, read from the stores so a change redraws the strip.
    private var badges: [PanelTab: Int] {
        var out: [PanelTab: Int] = [:]
        if let count = controller.badge(for: .changes) { out[.changes] = count }
        return out
    }

    private var arrival: AnyTransition {
        guard !reduceMotion else { return .opacity }
        // By the strip's order, not the enum's.
        let order = PanelTab.barOrder
        let from = before.flatMap(order.firstIndex(of:)) ?? 0
        let to = order.firstIndex(of: tab) ?? 0
        let start = to < from ? -Self.contentSlide : Self.contentSlide
        return .offset(x: start).combined(with: .opacity)
    }
}
