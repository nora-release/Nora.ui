import AppKit

@MainActor
public enum MarkdownCodeProjection {
    public static func apply(to body: NSMutableAttributedString, collapsedCodeBlocks: Set<Int>) {
        var blocks: [(NSRange, MarkdownCodeBlock)] = []
        body.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: body.length)) { value, range, _ in
            guard let block = value as? MarkdownCodeBlock else { return }
            blocks.append((range, block))
        }
        for (ordinal, entry) in blocks.enumerated().reversed() {
            let (range, block) = entry
            let collapsed = collapsedCodeBlocks.contains(ordinal) && !block.isSnippet
            let projected = MarkdownCodeBlock(language: block.language, source: block.source, ordinal: ordinal, isCollapsed: collapsed,
                                              isSnippet: block.isSnippet, title: block.title)
            guard collapsed else {
                body.addAttribute(.markdownCodeBlock, value: projected, range: range)
                continue
            }
            var attributes = body.attributes(at: range.location, effectiveRange: nil)
            let naturalWidth = (attributes[.markdownCodeNaturalWidth] as? CGFloat)
                ?? (attributes[.markdownEmbeddedCode] as? MarkdownEmbeddedCode)?.naturalCardWidth
                ?? MarkdownEmbeddedCode(block: projected, content: body.attributedSubstring(from: range), indent: 0, trailingInset: 0).naturalCardWidth
            attributes[.markdownCodeBlock] = projected
            attributes[.markdownCodeNaturalWidth] = naturalWidth
            attributes.removeValue(forKey: .markdownEmbeddedCode)
            let lastStyle = body.attribute(.paragraphStyle, at: NSMaxRange(range) - 1, effectiveRange: nil) as? NSParagraphStyle
            let style = (attributes[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            attributes[.markdownEmbeddedBlockMargins] = MarkdownEmbeddedBlockMargins(before: style.paragraphSpacingBefore, after: lastStyle?.paragraphSpacing ?? 0)
            style.minimumLineHeight = 0
            style.maximumLineHeight = 0
            style.lineSpacing = 0
            style.paragraphSpacing = 0
            style.paragraphSpacingBefore = 0
            attributes[.paragraphStyle] = style
            body.replaceCharacters(in: range, with: NSAttributedString(string: "\n", attributes: attributes))
        }
        projectExpanded(in: body)
    }

    static func projectExpanded(in body: NSMutableAttributedString) {
        let source = NSAttributedString(attributedString: body)
        source.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: source.length)) { value, range, _ in
            guard let block = value as? MarkdownCodeBlock, !block.isCollapsed,
                  source.attribute(.markdownEmbeddedCode, at: range.location, effectiveRange: nil) == nil else { return }
            let indent = max(0, (source.attribute(.markdownBlockIndent, at: range.location, effectiveRange: nil) as? CGFloat) ?? 0)
            let style = source.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle
            let trailingInset = max(0, -(style?.tailIndent ?? -16) - 16)
            let maximumHeight = source.attribute(.markdownCodeMaximumHeight, at: range.location, effectiveRange: nil) as? CGFloat
            let code = MarkdownEmbeddedCode(block: block, content: source.attributedSubstring(from: range), indent: indent, trailingInset: trailingInset,
                                            maximumHeight: maximumHeight)
            let paragraph = NSMutableParagraphStyle()
            paragraph.firstLineHeadIndent = indent
            paragraph.headIndent = indent
            paragraph.tailIndent = -trailingInset
            paragraph.lineBreakMode = .byCharWrapping
            body.addAttributes([.markdownEmbeddedCode: code, .paragraphStyle: paragraph], range: range)
            MarkdownBlockProjection.applyMargins(from: source, range: range, to: body)
        }
    }
}
