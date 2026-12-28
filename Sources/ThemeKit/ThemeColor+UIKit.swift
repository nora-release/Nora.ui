#if canImport(UIKit)
import UIKit

extension UIColor {
    public convenience init(_ color: ThemeColor) {
        self.init(red: color.red, green: color.green, blue: color.blue, alpha: color.alpha)
    }

    /// The colour `pick` takes from `theme`'s palette, or the current theme's when drawn, for the
    /// appearance it is drawn in.
    public static func themed(
        _ theme: Theme? = nil,
        _ pick: @escaping @Sendable (ThemePalette) -> ThemeColor
    ) -> UIColor {
        UIColor { traits in
            UIColor(pick((theme ?? .current).palette(isDark: traits.userInterfaceStyle == .dark)))
        }
    }
}
#endif

#if canImport(UIKit)
/// The theme's text colours, by the same names the Mac uses.
extension UIColor {
    public static let textPrimary = UIColor.themed { $0.label.primary }
    public static let textSecondary = UIColor.themed { $0.label.secondary }
    public static let textTertiary = UIColor.themed { $0.label.tertiary }
    public static let textQuaternary = UIColor.themed { $0.label.quaternary }
}
#endif
