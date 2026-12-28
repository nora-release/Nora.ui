import AppKit
import ThemeKit

@MainActor
public enum CodeFont {
    /// Nora's monospaced code face at `logical` points, scaled with the chosen app font size.
    public static func code(ofSize logical: CGFloat, weight: NSFont.Weight = .regular) -> NSFont {
        // Code keeps its monospaced face and follows only the chosen size.
        let size = logical * ThemeTypography.shared.choice.scale
        for name in ["SFMono-Regular", "Consolas", "Liberation Mono", "Menlo-Regular"] {
            guard let font = NSFont(name: name, size: size) else { continue }
            let face = weight >= .semibold ? NSFontManager.shared.convert(font, toHaveTrait: .boldFontMask) : font
            return adjustedCodeFace(face, logicalSize: size)
        }
        return adjustedCodeFace(NSFont.monospacedSystemFont(ofSize: size, weight: weight), logicalSize: size)
    }

    // AppTheme's inherited `font-size-adjust: from-font` uses the body face's
    // x-height ratio for code while CSS line-height keeps the logical size.
    private static func adjustedCodeFace(_ font: NSFont, logicalSize: CGFloat) -> NSFont {
        let reference = NSFont.systemFont(ofSize: 14)
        guard reference.pointSize > 0, font.pointSize > 0, font.xHeight > 0 else { return font }
        let ratio = (reference.xHeight / reference.pointSize) / (font.xHeight / font.pointSize)
        return NSFontManager.shared.convert(font, toSize: logicalSize * ratio)
    }
}
