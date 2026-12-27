// The short and long hex spellings accepted by core's colour reader. The wells write opaque sRGB.

import AppKit
import SwiftUI

extension Color {
    /// Settings treat both accents as opaque, even when a file supplies an alpha byte.
    static func accentHex(_ hex: String) -> String? {
        let text = hex.trimmingCharacters(in: .whitespaces)
        var digits = text.hasPrefix("#") ? String(text.dropFirst()) : text
        guard digits.allSatisfy(\.isHexDigit) else { return nil }
        if digits.count == 3 || digits.count == 4 { digits = digits.map { "\($0)\($0)" }.joined() }
        guard digits.count == 6 || digits.count == 8 else { return nil }
        return "#" + digits.prefix(6).lowercased()
    }

    init?(hex: String) {
        guard let digits = Self.accentHex(hex), let value = UInt32(digits.dropFirst(), radix: 16) else { return nil }
        self.init(
            .sRGB, red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255)
    }

    var hexString: String {
        let color = NSColor(self).usingColorSpace(.sRGB) ?? .black
        let channel = { (value: CGFloat) in Int((value * 255).rounded()) }
        return String(format: "#%02x%02x%02x", channel(color.redComponent), channel(color.greenComponent), channel(color.blueComponent))
    }
}
