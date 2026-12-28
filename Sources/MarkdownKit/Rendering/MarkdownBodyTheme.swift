import AppKit
import MarkdownView

@MainActor
enum MarkdownBodyTheme {
    static func make(fontSize: CGFloat = 14, textColor: NSColor = MarkdownStyle.text) -> MarkdownTheme {
        var theme = MarkdownTheme()
        theme.fonts.body = MarkdownFont.body(ofSize: fontSize)
        theme.fonts.bold = MarkdownFont.body(ofSize: fontSize, weight: .semibold)
        theme.fonts.italic = NSFontManager.shared.convert(theme.fonts.body, toHaveTrait: .italicFontMask)
        theme.fonts.codeInline = MarkdownFont.code(ofSize: fontSize * 0.875)
        theme.fonts.code = MarkdownFont.code(ofSize: fontSize * 0.85)
        theme.fonts.title = MarkdownFont.body(ofSize: fontSize * 1.125, weight: .bold)
        theme.fonts.largeTitle = MarkdownFont.body(ofSize: fontSize * 1.375, weight: .bold)
        theme.fonts.footnote = MarkdownFont.body(ofSize: fontSize * 0.85)

        theme.colors.body = textColor
        theme.colors.highlight = MarkdownStyle.link
        theme.colors.emphasis = textColor
        theme.colors.code = textColor
        theme.colors.codeBackground = MarkdownStyle.inlineCodeBackground
        theme.colors.codeBlockBackground = MarkdownStyle.codeBackground
        theme.colors.codeBlockBarBackground = MarkdownStyle.codeHeader
        theme.colors.selectionBackground = MarkdownStyle.selectionBackground

        theme.spacings.final = 0
        theme.spacings.general = fontSize * 0.5
        theme.spacings.list = fontSize * 0.5
        theme.spacings.paragraph = fontSize * 0.5
        theme.spacings.headingBefore = fontSize
        theme.table.cornerRadius = 8
        theme.table.borderWidth = 1
        theme.table.borderColor = MarkdownStyle.tableBorder
        theme.table.headerBackgroundColor = MarkdownStyle.tableHeader
        theme.table.cellBackgroundColor = .clear
        theme.table.stripeCellBackgroundColor = .clear
        return theme
    }
}
