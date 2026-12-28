#if canImport(AppKit)
import AppKit

extension NSColor {
    public convenience init(_ color: ThemeColor) {
        self.init(srgbRed: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }

    /// The colour `pick` takes from `theme`'s palette, or the current theme's when drawn, for the
    /// appearance it is drawn in.
    public static func themed(
        _ name: String? = nil,
        theme: Theme? = nil,
        _ pick: @escaping @Sendable (ThemePalette) -> ThemeColor
    ) -> NSColor {
        NSColor(name: name.map { NSColor.Name($0) }) { appearance in
            NSColor(pick((theme ?? .current).palette(isDark: appearance.isDarkTheme)))
        }
    }
}

extension NSAppearance {
    /// Whether this appearance draws as dark, the one test every themed colour uses.
    public var isDarkTheme: Bool {
        bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
    }
}
#endif
