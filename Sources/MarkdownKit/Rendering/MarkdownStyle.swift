import AppKit
import ThemeKit

@MainActor
public enum MarkdownStyle {
    public static let surface = content("Surface") { $0.surface }
    public static let layoutBackground = content("LayoutBackground") { $0.layoutBackground }
    public static let text = content("Text") { $0.text }
    public static let secondaryText = content("SecondaryText") { $0.secondaryText }
    public static let tertiaryText = content("TertiaryText") { $0.tertiaryText }
    public static let descriptionText = tertiaryText
    public static let disabledText = content("DisabledText") { $0.disabledText }
    public static let border = content("Border") { $0.border }
    // Match the outlined Alert contrast on its original #FF / #0D surfaces,
    // while preserving a light edge on a transparent, darker-mode host.
    public static let alertBorder = content("AlertBorder") { $0.alertBorder }
    public static let strongBorder = content("StrongBorder") { $0.strongBorder }
    public static let primary = content("Primary") { $0.primary }
    public static let primaryText = content("PrimaryText") { $0.primaryText }
    public static let focusRing = status("FocusRing") { $0.focusRing }
    public static let link = status("Link") { $0.link }
    public static let linkHover = status("LinkHover") { $0.linkHover }
    /// Markdown text keeps its own colors while selected, and its selection does not follow
    /// a change of appearance, so this has to read well under any text in light and dark.
    public static let selectionBackground = NSColor.themeAccent.withAlphaComponent(0.35)
    public static let error = status("Error") { $0.error }
    public static let errorActive = status("ErrorActive") { $0.errorActive }
    public static let purple = status("Purple") { $0.purple }
    static let info = NSColor.themed("MarkdownInfo") { $0.hue.blue }
    public static let warning = status("Warning") { $0.warning }
    public static let success = status("Success") { $0.success }
    /// Shared with Nora for iPhone (`UIColor.timelineUserBubble`).
    public static let userBubble = content("UserBubble") { $0.userBubble }
    public static let controlBackground = content("ControlBackground") { $0.controlBackground }
    public static let controlHover = content("ControlHover") { $0.controlHover }
    public static let controlActive = content("ControlActive") { $0.controlActive }
    public static let detailRule = content("DetailRule") { $0.detailRule }
    public static let tableBorder = content("TableBorder") { $0.tableBorder }
    public static let tableHeader = content("TableHeader") { $0.tableHeader }
    public static let inlineCodeBackground = content("InlineCodeBackground") { $0.keywordChip }
    public static let inlineCodeBorder = content("InlineCodeBorder") { $0.inlineCodeBorder }
    public static let codeHeader = content("CodeHeader") { $0.codeHeader }
    public static let codeBackground = NSColor.themed("MarkdownCodeBackground") { $0.base16.base00 }

    private static func content(
        _ name: String,
        _ pick: @escaping @Sendable (ThemeContentColors) -> ThemeColor
    ) -> NSColor {
        NSColor.themed("Markdown" + name) { pick($0.content) }
    }

    private static func status(
        _ name: String,
        _ pick: @escaping @Sendable (ThemeStatusColors) -> ThemeColor
    ) -> NSColor {
        NSColor.themed("Markdown" + name) { pick($0.status) }
    }
}
