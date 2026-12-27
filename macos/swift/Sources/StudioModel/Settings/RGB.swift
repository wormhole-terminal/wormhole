// Colour maths in OKLCH, where one step of lightness looks the same in every hue: a colour can be asked for by the contrast
// it reaches on a background.
import DesignSystem
import Foundation

public struct RGB: Equatable, Hashable, Sendable {
    public var r, g, b: Double
    public init(_ r: Double, _ g: Double, _ b: Double) { (self.r, self.g, self.b) = (r, g, b) }
    public init(hex: UInt32) { self.init(Double(hex >> 16 & 255) / 255, Double(hex >> 8 & 255) / 255, Double(hex & 255) / 255) }
    /// Nil for text that is no `#rrggbb`.
    public init?(_ text: String) {
        guard text.count == 7, text.first == "#", let hex = UInt32(text.dropFirst(), radix: 16) else { return nil }
        self.init(hex: hex)
    }
    public init(_ c: RGBA) { self.init(c.red, c.green, c.blue) }
    public static let black = RGB(0, 0, 0), white = RGB(1, 1, 1)
    public var hex: String { String(format: "#%02x%02x%02x", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded())) }

    public func mix(_ o: RGB, _ t: Double) -> RGB { RGB(r + (o.r - r) * t, g + (o.g - g) * t, b + (o.b - b) * t) }
    var luminance: Double {
        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
    }
    public func contrast(_ o: RGB) -> Double {
        let (a, b) = (luminance, o.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }
    public var textOn: RGB { contrast(.white) >= contrast(.black) ? .white : .black }
    public var isLight: Bool { luminance > 0.18 }

    /// The colour itself where it stands out on `bg` as an accent has to (on the cards of that background too), else its hue
    /// at the lightness that does.
    public func accent(on bg: RGB) -> RGB { contrast(bg) >= 3.7 ? self : .reaching(3.7, on: bg, chroma: lch.c, hue: lch.h) }

    // OKLab / OKLCH
    var lch: (l: Double, c: Double, h: Double) {
        func lin(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        let (R, G, B) = (lin(r), lin(g), lin(b))
        let l = cbrt(0.4122214708 * R + 0.5363325363 * G + 0.0514459929 * B)
        let m = cbrt(0.2119034982 * R + 0.6806995451 * G + 0.1073969566 * B)
        let s = cbrt(0.0883024619 * R + 0.2817188376 * G + 0.6299787005 * B)
        let a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
        let bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
        return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, hypot(a, bb), atan2(bb, a) * 180 / .pi)
    }
    /// The colour at this lightness and hue with at most this chroma: less where sRGB has less.
    static func lch(_ L: Double, _ C: Double, _ h: Double) -> RGB {
        func at(_ c: Double) -> (RGB, Bool) {
            let (a, b) = (c * cos(h * .pi / 180), c * sin(h * .pi / 180))
            let l = pow(L + 0.3963377774 * a + 0.2158037573 * b, 3)
            let m = pow(L - 0.1055613458 * a - 0.0638541728 * b, 3)
            let s = pow(L - 0.0894841775 * a - 1.2914855480 * b, 3)
            let v = [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
                     -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
                     -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s]
            let ok = v.allSatisfy { $0 > -0.0005 && $0 < 1.0005 }
            let e = v.map { x -> Double in let x = min(max(x, 0), 1); return x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055 }
            return (RGB(e[0], e[1], e[2]), ok)
        }
        let full = at(C)
        if full.1 { return full.0 }
        var (lo, hi) = (0.0, C)
        for _ in 0..<14 { let mid = (lo + hi) / 2; if at(mid).1 { lo = mid } else { hi = mid } }
        return at(lo).0
    }
    /// A hue at the lightness that just reaches `ratio` on `bg` (or as near as white or black gets).
    static func reaching(_ ratio: Double, on bg: RGB, chroma: Double, hue: Double) -> RGB {
        let up = bg.textOn == .white
        var (lo, hi) = up ? (bg.lch.l, 1.0) : (0.0, bg.lch.l)
        for _ in 0..<18 {
            let mid = (lo + hi) / 2, enough = lch(mid, chroma, hue).contrast(bg) >= ratio
            if up { if enough { hi = mid } else { lo = mid } } else { if enough { lo = mid } else { hi = mid } }
        }
        return lch(up ? hi : lo, chroma, hue)
    }
}
