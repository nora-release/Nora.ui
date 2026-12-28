import AppKit
import CodeKit
import Hugeicons
import ThemeKit

/// How the timeline draws a fenced code block and inline code, for views outside
/// the timeline (such as the composer) that show the same Markdown while it is edited.
@MainActor
public enum MarkdownCodeBlockStyle {
    public static var headerHeight: CGFloat {
        MarkdownTextLayoutManager.codeHeaderHeight
    }

    public static var separatorHeight: CGFloat {
        MarkdownTextLayoutManager.codeSeparatorHeight
    }

    public static var cornerRadius: CGFloat {
        MarkdownTextLayoutManager.codeCornerRadius
    }

    public static var headerTitleInset: CGFloat {
        MarkdownCodeHeaderView.titleLeading
    }

    public static var bodyInset: CGFloat {
        MarkdownTextLayoutManager.codeHorizontalPadding
    }

    /// The header title and icon draw at this opacity, the icon in grayscale, until the block is hovered.
    public static var headerOpacity: CGFloat {
        MarkdownCodeHeaderView.restingTitleOpacity
    }

    public static var headerBackground: NSColor {
        MarkdownStyle.codeHeader
    }

    public static var bodyBackground: NSColor {
        MarkdownStyle.codeBackground
    }

    public static var border: NSColor {
        MarkdownStyle.inlineCodeBorder
    }

    public static var inlineBackground: NSColor {
        MarkdownStyle.inlineCodeBackground
    }

    public static var text: NSColor {
        MarkdownStyle.text
    }

    public static var controlTint: NSColor {
        MarkdownStyle.tertiaryText
    }

    /// The header title for a fence's info string, such as "Shell" for `bash`.
    public static func title(language: String?) -> String {
        CodeLanguage.matching(language)?.name ?? "Plaintext"
    }

    /// The header icon for a fence's info string, in grayscale like a resting timeline header.
    public static func icon(language: String?, size: CGFloat = 18) -> NSImage? {
        let key = IconKey(language: language, size: size)
        if let cached = grayscaleIcons[key] { return cached }
        guard let image = MarkdownFileIcon.image(language: language, size: size) else { return nil }
        let grayscale = NSImage(size: image.size, flipped: false) { rect in
            image.draw(in: rect)
            NSColor.inkWhite.setFill()
            rect.fill(using: .saturation)
            image.draw(in: rect, from: .zero, operation: .destinationIn, fraction: 1)
            return true
        }
        grayscaleIcons[key] = grayscale
        return grayscale
    }

    /// A header control icon as a template image, by the SF Symbol name the timeline uses for it.
    public static func controlIcon(symbol: String, size: CGFloat = 14) -> NSImage? {
        Hugeicon(symbolName: symbol).map { .hugeiconTemplate($0, size: size) }
    }

    public static func codeFont(ofSize size: CGFloat) -> NSFont {
        MarkdownFont.code(ofSize: size)
    }

    private struct IconKey: Hashable {
        let language: String?
        let size: CGFloat
    }

    private static var grayscaleIcons: [IconKey: NSImage] = [:]
}
