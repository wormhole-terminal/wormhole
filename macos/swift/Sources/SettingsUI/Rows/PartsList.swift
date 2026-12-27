// Appearance → Title row: the row as it will look, then its parts in the order they stand. The parts before the
// flexible space are the left side and the ones after it the right side, so the space is drawn as the right side's
// heading; the parts the row does not show are under both. A part is dragged by its grip to its place and the others make room
// for it, in the list and in the preview (VoiceOver moves it by its actions); the list is stored when it is let go.
// A hidden part, switched on, comes back at its default place.

import DesignSystem
import SettingsModel
import SwiftUI
import WordsModel

struct PartsList: View {
    let model: SettingsModel
    let key: String
    let parts: [ControlSpec.TitlePart]
    /// The part being dragged: where it started, the order as it would be let go now, and how far the pointer went. The
    /// gesture's own state, so a drag that is cancelled leaves nothing behind.
    @GestureState private var drag: Drag?
    @Environment(\.tokens) private var tokens
    @Environment(\.reduceMotion) private var reduceMotion

    private struct Drag {
        let part: String
        let start: Int
        let order: [String]
        let travel: CGFloat
    }

    private static let space = "space"

    var body: some View {
        let order = drag?.order ?? stored
        let hidden = parts.filter { !order.contains($0.value) }
        VStack(alignment: .leading, spacing: 0) {
            TitleRowPreview(order: order, statusInBar: model.value("status_bar").bool ?? false)
                .padding(.bottom, Space._2)
            heading(Words.text("title-row-left-side", fallback: "Left side"))
            ForEach(order, id: \.self) { value in
                if let part = parts.first(where: { $0.value == value }) { shownRow(part, order: order) }
            }
            if !hidden.isEmpty {
                heading(Words.text("title-row-hidden", fallback: "Hidden"))
                ForEach(hidden, id: \.value) { part in
                    PartRow(part: part, note: Self.note(part, model), isShown: false, grip: reorder(part)) { toggle(part, on: $0) }
                }
            }
        }
        .animation(reduceMotion ? nil : Motion.selection, value: order)
        .padding(.bottom, Space._2)
    }

    private func heading(_ words: String) -> some View {
        Text(words).textRole(.caption, weight: .semibold).foregroundStyle(tokens.textMuted)
            .frame(maxWidth: .infinity, minHeight: SettingsMetric.partRow, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func shownRow(_ part: ControlSpec.TitlePart, order: [String]) -> some View {
        let index = order.firstIndex(of: part.value) ?? 0
        if part.value == Self.space {
            heading(Words.text("title-row-right-side", fallback: "Right side"))
        } else {
            let held = drag?.part == part.value ? drag : nil
            PartRow(part: part, note: Self.note(part, model), isShown: true, isHeld: held != nil, grip: reorder(part)) { toggle(part, on: $0) }
                // The held row follows the pointer; the rows it passes have already moved it by whole rows.
                .offset(y: held.map { $0.travel - CGFloat(index - $0.start) * SettingsMetric.partRow } ?? 0)
                .animation(reduceMotion ? nil : Motion.selection, value: held == nil)
                .zIndex(held == nil ? 0 : 1)
                .accessibilityAction(named: Words.text("title-row-move-up", fallback: "Move up")) { move(part.value, by: -1) }
                .accessibilityAction(named: Words.text("title-row-move-down", fallback: "Move down")) { move(part.value, by: 1) }
        }
    }

    private func reorder(_ part: ControlSpec.TitlePart) -> some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .global)
            .updating($drag) { pointer, drag, _ in
                let start = drag?.start ?? stored.firstIndex(of: part.value) ?? 0
                let travel = pointer.translation.height
                drag = Drag(part: part.value, start: start, order: Self.dropped(stored, from: start, travel: travel), travel: travel)
            }
            .onEnded { pointer in
                guard let start = stored.firstIndex(of: part.value) else { return }
                store(Self.dropped(stored, from: start, travel: pointer.translation.height))
            }
    }

    /// `order` with the part at `from` let go `travel` below where it stood.
    private static func dropped(_ order: [String], from: Int, travel: CGFloat) -> [String] {
        moved(order, from: from, to: from + Int((travel / SettingsMetric.partRow).rounded()))
    }

    /// `order` with the part at `from` at `to`, kept inside the list.
    static func moved(_ order: [String], from: Int, to: Int) -> [String] {
        guard order.indices.contains(from) else { return order }
        var next = order
        let part = next.remove(at: from)
        next.insert(part, at: min(max(to, 0), next.count))
        return next
    }

    /// What a part says about itself: what the flexible space does, and that the status bar shows the terminal's status while on.
    /// The control folder's `settings-page` reads the same.
    static func note(_ part: ControlSpec.TitlePart, _ model: SettingsModel) -> String? {
        switch part.value {
        case space: Words.text("title-row-part-space.description", fallback: "Parts above it sit at the left, parts below it at the right")
        case "terminal_status" where model.value("status_bar").bool ?? false:
            Words.text("title-row-status-in-bar", fallback: "The status bar shows it while it's on")
        default: nil
        }
    }

    /// The stored parts, in order.
    private var stored: [String] { (model.value(key).array ?? []).compactMap(\.string) }

    private func store(_ order: [String]) {
        if order != stored { model.set(key, .array(order.map(JSONValue.string))) }
    }

    private func move(_ part: String, by step: Int) {
        guard let from = stored.firstIndex(of: part) else { return }
        store(Self.moved(stored, from: from, to: from + step))
    }

    /// A part switched off leaves the list; one switched on takes its default place among the shown ones.
    private func toggle(_ part: ControlSpec.TitlePart, on: Bool) {
        // Core's rule (`Settings::show_title_part`) where there is a core; the same place worked out here where there is none.
        if model.host.showTitlePart(part.value, shown: on) { return }
        var shown = stored
        if on {
            // After the nearest shown part that comes before it by default, else first (`TitleRow::show`).
            let place = parts.firstIndex { $0.value == part.value } ?? 0
            let at = parts[..<place].reversed().lazy.compactMap { before in shown.firstIndex(of: before.value) }.first.map { $0 + 1 } ?? 0
            shown.insert(part.value, at: at)
        } else {
            shown.removeAll { $0 == part.value }
        }
        store(shown)
    }
}

/// One part: its grip while it can be moved, its name with what there is to say about it, and its switch.
private struct PartRow<Grip: Gesture>: View {
    let part: ControlSpec.TitlePart
    let note: String?
    let isShown: Bool
    var isHeld = false
    /// What moves the row, on its grip alone: the rest of the row is no handle.
    let grip: Grip
    let toggle: (Bool) -> Void
    @State private var hovering = false
    @Environment(\.tokens) private var tokens

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: tokens.metrics.radius)
        HStack(spacing: Space._2) {
            Image(Icon.grip).foregroundStyle(hovering || isHeld ? tokens.textMuted : tokens.textFaint)
                .frame(maxHeight: .infinity).contentShape(Rectangle())
                .pointerStyle(isHeld ? .grabActive : .grabIdle)
                .gesture(grip)
                .opacity(isShown ? 1 : 0).allowsHitTesting(isShown).accessibilityHidden(true)
            Text(part.label).textRole(.body).foregroundStyle(isShown ? tokens.textPrimary : tokens.textMuted)
            if let note { Text(note).textRole(.caption).foregroundStyle(tokens.textFaint).lineLimit(1) }
            Spacer(minLength: Space._2)
            if part.hideable { SettingToggle(label: part.label, isOn: isShown, onChange: toggle) }
        }
        .frame(height: SettingsMetric.partRow)
        // Grip and switch stand on the card's own edges; only the hover's fill reaches past them.
        .background {
            if isHeld {
                shape.fill(.regularMaterial).shadow(color: tokens.shadow, radius: Space._2, y: 2).padding(.horizontal, -Space._2)
            } else if hovering {
                shape.fill(tokens.stateHover).padding(.horizontal, -Space._2)
            }
        }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .accessibilityElement(children: .combine)
    }
}
