// The two colours a theme from scratch is made of: a few of each to pick from, any other, and what they give.

import DesignSystem
import StudioModel
import SwiftUI

struct StarterColors: View {
    struct Pair: Equatable { var background, accent: RGB }

    @Binding var pair: Pair

    private static let dark = [0x141a26, 0x1c1c1e, 0x000000, 0x231815, 0x14201b, 0x1f1830].map { RGB(hex: $0) }
    private static let light = [0xffffff, 0xf6f7f9, 0xfaf6ee, 0xf3f7f2, 0xf2f5fb, 0xf8f3fa].map { RGB(hex: $0) }
    private static let bright = [0x4c9dff, 0x34c7b5, 0x4fd18b, 0xf2b84b, 0xff7a4d, 0xff5c8a, 0xb184ff].map { RGB(hex: $0) }
    /// The same accents, dark enough for a light background.
    private static let deep = bright.map { $0.accent(on: light[3]) }

    static func first(_ appearance: ThemeAppearance) -> Pair { Pair(background: backgrounds(appearance)[0], accent: accents(appearance)[0]) }
    private static func accents(_ appearance: ThemeAppearance) -> [RGB] { appearance == .dark ? bright : deep }
    private static func backgrounds(_ appearance: ThemeAppearance) -> [RGB] { appearance == .dark ? dark : light }

    var body: some View {
        let look = pair.background.isLight ? ThemeAppearance.light : .dark
        VStack(alignment: .leading, spacing: 18) {
            Text(StudioWords.scratchNote).foregroundStyle(.secondary)
            Picker(StudioWords.appearance, selection: Binding { look } set: { turn(to: $0, from: look) }) {
                Text(StudioWords.dark).tag(ThemeAppearance.dark)
                Text(StudioWords.light).tag(ThemeAppearance.light)
            }
            .pickerStyle(.segmented).fixedSize()
            choices(StudioNames.setting(.background), Self.backgrounds(look), $pair.background)
            choices(StudioNames.setting(.accent), Self.accents(look), $pair.accent)
            sample
        }
    }

    /// The first background of the other appearance, and the same accent for it unless it is one of the person's own.
    private func turn(to next: ThemeAppearance, from look: ThemeAppearance) {
        pair.background = Self.backgrounds(next)[0]
        if let index = Self.accents(look).firstIndex(of: pair.accent) { pair.accent = Self.accents(next)[index] }
    }

    private func choices(_ title: String, _ colors: [RGB], _ value: Binding<RGB>) -> some View {
        HStack(spacing: 10) {
            Text(title).frame(width: 84, alignment: .leading)
            ForEach(colors, id: \.self) { color in
                let isPicked = value.wrappedValue == color
                Button { value.wrappedValue = color } label: {
                    Circle().fill(color.color).frame(width: 26, height: 26)
                        .overlay { Circle().strokeBorder(.separator) }
                        .overlay { if isPicked { Circle().inset(by: -4).strokeBorder(.tint, lineWidth: 2) } }
                }
                .buttonStyle(.plain).accessibilityLabel(color.hex).accessibilityAddTraits(isPicked ? .isSelected : [])
            }
            Spacer()
            ColorPicker(
                title, selection: Binding { value.wrappedValue.color } set: { if let new = RGBA($0) { value.wrappedValue = RGB(new) } }, supportsOpacity: false
            ).labelsHidden()
        }
    }

    /// A few lines of a terminal, which are the same in every language.
    private var sample: some View {
        let palette = Palette(background: pair.background, accent: pair.accent)
        func text(_ words: String, _ color: RGB) -> Text { Text(words).foregroundStyle(color.color) }
        return VStack(alignment: .leading, spacing: 6) {
            Text("\(text("~/Projects ", palette.ansi[4]))\(text("main ", palette.ansi[5]))\(text("❯ ", palette.ansi[2]))\(text("cargo test", palette.foreground))")  // text: sample terminal output
            Text("\(text("test cards ... ", palette.foreground))\(text("ok", palette.ansi[2]))")  // text: sample terminal output
            Text("\(text("test names ... ", palette.foreground))\(text("FAILED", palette.ansi[1]))")  // text: sample terminal output
            HStack(spacing: 4) { ForEach(1..<7, id: \.self) { RoundedRectangle(cornerRadius: 3).fill(palette.ansi[$0].color).frame(width: 28, height: 12) } }
        }
        .font(.system(size: 12, design: .monospaced))
        .padding(14).frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.background.color, in: .rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(.separator) }
        .accessibilityHidden(true)
    }
}
