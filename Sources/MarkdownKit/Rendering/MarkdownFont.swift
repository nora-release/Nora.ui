import AppKit
import CodeKit
import ThemeKit

@MainActor
public enum MarkdownFont {
    public static func body(ofSize size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        NSFont.app(ofSize: size, weight: weight)
    }

    public static func code(ofSize logical: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        CodeFont.code(ofSize: logical, weight: weight)
    }

    /// The body face at a size measured from drawn text, such as another font's `pointSize`, which
    /// the chosen text size has already scaled.
    static func body(drawnAt size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        body(ofSize: size / ThemeTypography.shared.choice.scale, weight: weight)
    }

    /// The code face at a size measured from drawn text, as ``body(drawnAt:weight:)``.
    static func code(drawnAt size: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        code(ofSize: size / ThemeTypography.shared.choice.scale, weight: weight)
    }
}
