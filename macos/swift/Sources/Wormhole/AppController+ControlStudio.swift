// The control folder's `studio-do`: what the Studio's New Theme and More menus and its sheets give a person, on the window's
// session as a click would, and a look at where it all stands. A question the session asks (the system's sheet) is answered
// through `question` like any other.

import DesignSystem
import Foundation
import StudioModel
import StudioUI

extension AppController {
    /// `studio-do state|menu|open <theme>|new|new-from <theme>|duplicate|use|update-apply|follow-system|close`.
    func runStudio(_ argument: String) {
        guard let session = studio.session else { return reply("error: the Studio is not open (`studio`)") }
        let words = argument.split(separator: " ").map(String.init)
        let rest = words.dropFirst().joined(separator: " ")
        switch words.first {
        case "menu": reply(studioMenu(session))
        case "open", "new", "new-from", "duplicate", "use", "update-apply", "follow-system", "close":
            Task { @MainActor in
                switch words.first {
                case "open": await session.open(rest)
                case "new": await session.openNew(background: Self.newBackground, accent: Self.newAccent)
                case "new-from": await session.newFrom(ThemeChoice(name: rest, value: rest))
                case "duplicate": session.duplicate()
                case "use": await session.use()
                case "update-apply": session.askUpdate(); session.applyUpdate()
                case "follow-system": session.document.followSystem()
                default: session.window?.performClose(nil)
                }
                reply(studioLine(session))
            }
        default: reply(studioLine(session))
        }
    }

    /// The two colours a new theme is made of here, where no sheet asks for them.
    static let newBackground = RGB(hex: 0x141a26), newAccent = RGB(hex: 0x4c9dff)

    /// What the New Theme and More menus offer.
    func studioMenu(_ session: StudioSession) -> String {
        let document = session.document
        return "studio menu: yours=\(session.ownThemes.map(\.name)) addable=\(document.missingAppearance?.rawValue ?? "-") update=\(document.update.state) "
            + "from=\(document.update.from) date=\(document.update.date) inuse=\(document.inUse) newer=\(document.isNewer) follow=\(document.canFollowSystem) "
            + "subject=\(document.subject) notice=\(document.notice.map { $0.text } ?? "-")"
    }

    private func studioLine(_ session: StudioSession) -> String {
        let document = session.document
        return "studio-do: name=\(document.name) subject=\(document.subject) v1=\(document.file.isV1) pair=\(document.file.versions) shown=\(document.shown ?? "-") dirty=\(document.isDirty) "
            + "inuse=\(document.inUse) issues=\(document.contrast.issues.count) notice=\(document.notice.map { $0.text } ?? "-") theme=\(themes.theme.name) pick=\(themes.shownPick)"
    }
}
