// What the last save, export or copy did, what a theme waiting for its name asks for, and why a value was not taken.

import AppKit
import StudioModel
import SwiftUI

struct NoticeBar: View {
    @Bindable var session: StudioSession

    var body: some View {
        let document = session.document
        if session.renaming {
            bar(StudioWords.namePrompt, "character.cursor.ibeam") {}
        } else if let problem = document.problem {
            bar(problem, "exclamationmark.triangle", failed: true) {}
        } else if let notice = document.notice {
            bar(notice.text, notice.isFailure ? "exclamationmark.triangle" : "checkmark.circle", failed: notice.isFailure) {
                if let file = notice.file { Button(StudioWords.reveal) { NSWorkspace.shared.activateFileViewerSelecting([file]) } }
                // A saved pair that does not yet follow the system's light and dark offers to.
                if notice.file != nil, document.canFollowSystem { Button(StudioWords.useWithMatchSystem) { document.followSystem() } }
            }
        } else if document.isNewer {
            // A file from a newer Wormhole is never written back; a copy of it is.
            bar(StudioWords.newerExplain(document.report?.skipped ?? 0), "exclamationmark.triangle", failed: true) {
                Button(StudioWords.newerDuplicate) { session.duplicate() }
            }
        }
    }

    private func bar(_ text: String, _ symbol: String, failed: Bool = false, @ViewBuilder actions: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(text, systemImage: symbol).font(.callout).foregroundStyle(failed ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary)).textSelection(.enabled)
            HStack { actions() }.buttonStyle(.link)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20).padding(.vertical, 10)
        .accessibilityElement(children: .contain)
    }
}
