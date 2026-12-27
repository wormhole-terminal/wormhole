// What lies behind the preview's window: three plain colours, which leave the theme alone, and three pictures drawn here, which
// show what the window's opacity, blur and glass do. It is the preview's only: no theme and no setting holds it.

import StudioModel
import SwiftUI

public enum Backdrop: String, CaseIterable, Identifiable, Sendable {
    case grey, black, white, dunes, currents, shapes
    public var id: Self { self }
}

struct BackdropView: View {
    let backdrop: Backdrop

    var body: some View {
        switch backdrop {
        case .grey: RGB(hex: 0x77777b).color
        case .black: RGB(hex: 0x0c0c0e).color
        case .white: RGB(hex: 0xf4f4f6).color
        case .dunes: Canvas { Self.dunes($0, $1) }
        case .currents: Canvas { Self.currents($0, $1) }
        case .shapes: Canvas { Self.shapes($0, $1) }
        }
    }

    /// Ridges one behind the other under an evening sky.
    private static func dunes(_ context: GraphicsContext, _ size: CGSize) {
        let (w, h) = (size.width, size.height)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(Gradient(colors: [0x2b3a67, 0xb5698a, 0xf6b48f].map { RGB(hex: $0).color }), startPoint: .zero, endPoint: CGPoint(x: 0, y: h * 0.62)))
        let sun = h * 0.075
        context.fill(Path(ellipseIn: CGRect(x: w * 0.7 - sun, y: h * 0.3 - sun, width: sun * 2, height: sun * 2)), with: .color(RGB(hex: 0xffe3c2).color))
        let ridges: [(top: Double, light: UInt32, dark: UInt32)] = [
            (0.46, 0xd98a80, 0xa85f78), (0.56, 0xb5627a, 0x7f4468), (0.67, 0x8a4569, 0x5a2f57), (0.79, 0x5b2f56, 0x3a2145), (0.9, 0x382043, 0x20142e),
        ]
        for (index, ridge) in ridges.enumerated() {
            let shift = Double(index) * 1.9
            var path = Path()
            path.move(to: CGPoint(x: 0, y: h))
            for step in 0...120 {
                let x = Double(step) / 120
                let y = ridge.top + 0.045 * sin(x * 5.2 + shift) + 0.018 * sin(x * 11 + shift * 2.3)
                path.addLine(to: CGPoint(x: x * w, y: y * h))
            }
            path.addLine(to: CGPoint(x: w, y: h))
            path.closeSubpath()
            context.fill(
                path, with: .linearGradient(Gradient(colors: [RGB(hex: ridge.light).color, RGB(hex: ridge.dark).color]), startPoint: CGPoint(x: 0, y: (ridge.top - 0.06) * h), endPoint: CGPoint(x: 0, y: (ridge.top + 0.2) * h)))
        }
    }

    /// Fine lines drifting past each other over deep blue.
    private static func currents(_ context: GraphicsContext, _ size: CGSize) {
        let (w, h) = (size.width, size.height)
        context.fill(
            Path(CGRect(origin: .zero, size: size)),
            with: .linearGradient(Gradient(colors: [RGB(hex: 0x06182c).color, RGB(hex: 0x0b3a4f).color]), startPoint: .zero, endPoint: CGPoint(x: w, y: h)))
        let (from, to) = (RGB(hex: 0x2f7dff), RGB(hex: 0x5ef0c0))
        for line in 0..<64 {
            let t = Double(line) / 63
            var path = Path()
            for step in 0...100 {
                let x = Double(step) / 100
                let y = -0.1 + 1.2 * t + 0.13 * sin(x * 4 + t * 5) + 0.05 * sin(x * 9 - t * 8)
                let point = CGPoint(x: x * w, y: y * h)
                if step == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            context.stroke(path, with: .color(from.mix(to, t).color.opacity(0.35 + 0.5 * abs(sin(t * 9)))), lineWidth: (1 + 3.5 * abs(sin(t * 7))) * h / 860)
        }
    }

    /// Flat paper shapes on a grid, light, with hard edges.
    private static func shapes(_ context: GraphicsContext, _ size: CGSize) {
        context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(RGB(hex: 0xf1e7d6).color))
        let colours: [UInt32] = [0xe4572e, 0x17627c, 0xf3a712, 0x2e4057, 0x76b39d, 0xf1c6b1]
        let side = max(size.height / 5, 1)
        for row in 0..<5 {
            for column in 0..<Int((size.width / side).rounded(.up)) {
                let seed = row * 7 + column * 11 + row * column * 3
                let cell = CGRect(x: Double(column) * side, y: Double(row) * side, width: side, height: side)
                let colour = GraphicsContext.Shading.color(RGB(hex: colours[seed % colours.count]).color)
                switch seed % 5 {
                case 0: context.fill(Path(ellipseIn: cell), with: colour)
                case 1, 2:
                    // A quarter circle around one of the cell's corners.
                    let turn = seed / 5 % 4
                    let corner = CGPoint(x: turn == 0 || turn == 3 ? cell.minX : cell.maxX, y: turn < 2 ? cell.minY : cell.maxY)
                    var path = Path()
                    path.move(to: corner)
                    path.addArc(center: corner, radius: side, startAngle: .degrees(Double(turn) * 90), endAngle: .degrees(Double(turn + 1) * 90), clockwise: false)
                    path.closeSubpath()
                    context.fill(path, with: colour)
                case 3: context.fill(Path(cell), with: colour)
                default: break
                }
            }
        }
    }
}
