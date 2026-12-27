// The model's colours as SwiftUI's, and back from what the system's colour panel picked.

import AppKit
import DesignSystem
import StudioModel
import SwiftUI

extension RGB {
    var color: Color { Color(.sRGB, red: r, green: g, blue: b) }
}

extension RGBA {
    /// Nil for a colour sRGB has no numbers for (a pattern).
    init?(_ color: Color) {
        guard let c = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        self.init(c.redComponent, c.greenComponent, c.blueComponent, c.alphaComponent)
    }
}
