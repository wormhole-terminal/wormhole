// The styles a palette is made in, and what each asks for: its six hues, how strong they are and how far they stand out.

import Foundation

public enum PaletteStyle: String, CaseIterable, Identifiable, Sendable {
    case own, balanced, pastel, neon, earthy, mono
    public var id: Self { self }

    /// red, green, yellow, blue, magenta, cyan
    var hues: [Double] { self == .earthy ? [35, 125, 78, 240, 350, 185] : [22, 150, 85, 255, 312, 205] }
    var chroma: Double {
        switch self {
        case .own, .balanced: 0.14
        case .pastel: 0.075
        case .neon: 0.28
        case .earthy: 0.095
        case .mono: 0.09
        }
    }
    var lift: Double { self == .pastel ? 1.35 : 1 }
}
