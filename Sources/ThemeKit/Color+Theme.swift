import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

extension Color {
    /// The colour `pick` takes from the current theme for the appearance the view is drawn in.
    public static func themed(_ pick: @escaping @Sendable (ThemePalette) -> ThemeColor) -> Color {
        #if canImport(AppKit)
        Color(nsColor: .themed(nil, theme: nil, pick))
        #else
        Color(uiColor: .themed(nil, pick))
        #endif
    }
}

/// The theme's colours most views reach for, by name, wherever SwiftUI takes a colour.
extension ShapeStyle where Self == Color {
    public static var textPrimary: Color { .themed { $0.label.primary } }
    public static var textSecondary: Color { .themed { $0.label.secondary } }
    public static var textTertiary: Color { .themed { $0.label.tertiary } }
    public static var textQuaternary: Color { .themed { $0.label.quaternary } }
    public static var textPlaceholder: Color { .themed { $0.label.placeholder } }
    public static var separatorLine: Color { .themed { $0.label.separator } }

    public static var themeAccent: Color { .themed { $0.accent.accent } }
    public static var onAccent: Color { .themed { $0.accent.onAccent } }
    public static var ink: Color { .themed { $0.ink.ink } }
    public static var inkWhite: Color { .themed { $0.ink.white } }
    public static var inkBlack: Color { .themed { $0.ink.black } }

    public static var hueRed: Color { .themed { $0.hue.red } }
    public static var hueOrange: Color { .themed { $0.hue.orange } }
    public static var hueYellow: Color { .themed { $0.hue.yellow } }
    public static var hueGreen: Color { .themed { $0.hue.green } }
    public static var hueMint: Color { .themed { $0.hue.mint } }
    public static var hueTeal: Color { .themed { $0.hue.teal } }
    public static var hueCyan: Color { .themed { $0.hue.cyan } }
    public static var hueBlue: Color { .themed { $0.hue.blue } }
    public static var hueIndigo: Color { .themed { $0.hue.indigo } }
    public static var huePurple: Color { .themed { $0.hue.purple } }
    public static var huePink: Color { .themed { $0.hue.pink } }
    public static var hueBrown: Color { .themed { $0.hue.brown } }
    public static var hueGray: Color { .themed { $0.hue.gray } }
    public static var hueVolcano: Color { .themed { $0.hue.volcano } }
    public static var hueGold: Color { .themed { $0.hue.gold } }
    public static var hueLime: Color { .themed { $0.hue.lime } }
    public static var hueGeekblue: Color { .themed { $0.hue.geekblue } }
    public static var hueMagenta: Color { .themed { $0.hue.magenta } }
}

extension Color {
    /// Each colour `pick` takes from the current theme, in order, for a gradient.
    public static func themedGradient(_ pick: @escaping @Sendable (ThemePalette) -> [ThemeColor]) -> [Color] {
        let count = max(pick(Theme.current.light).count, pick(Theme.current.dark).count)
        return (0 ..< count).map { index in
            .themed { palette in
                let colors = pick(palette)
                return colors[min(index, colors.count - 1)]
            }
        }
    }
}
