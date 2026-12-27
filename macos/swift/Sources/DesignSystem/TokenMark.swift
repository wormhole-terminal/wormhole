// The name of one element of the design, for inspect mode: it records where the element was built (`InspectSite`), and while
// the inspector is on the element reports its frame (`Inspect/Inspection.swift`). A component names itself with
// `.marked("sidebar.row")`, the id core's `TOKEN_USES` gives it, by which the inspector finds the tokens it draws with.

import SwiftUI

extension View {
    /// Names this view as the component `id`: built at `file`:`line` (the caller's; a shared component passes its own caller's
    /// on), with `style` saying its spacing, radius and text in the scales' names.
    public func marked(_ id: String, style: String = "", file: StaticString = #fileID, line: UInt = #line) -> some View {
        modifier(TokenMark(site: InspectSite(id: id, style: style, file: file, line: line)))
    }

    /// Names a part that is no component of the design (a row's pin, a banner's Dismiss): found by its name where it was
    /// drawn, and not in the inspector's table, which `marked` ids must be.
    public func inspectSite(_ id: String, file: StaticString = #fileID, line: UInt = #line) -> some View {
        marked(id, file: file, line: line)
    }
}

private struct TokenMark: ViewModifier {
    let site: InspectSite

    func body(content: Content) -> some View {
        // Nothing while inspect mode is off.
        content.background { if Inspection.shared.isOn { InspectProbe(site: site).accessibilityHidden(true) } }
    }
}
