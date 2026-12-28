import AppKit

@MainActor
public final class MarkdownTextLayoutManager: NSLayoutManager, @preconcurrency NSLayoutManagerDelegate {
    static let codeHeaderHeight: CGFloat = 32
    static let codeTopPadding: CGFloat = 16
    static let codeBottomPadding: CGFloat = 16
    static let codeSeparatorHeight: CGFloat = 1
    static let codeHorizontalPadding: CGFloat = 16
    static let codeCornerRadius: CGFloat = 8

    public override init() {
        super.init()
        backgroundLayoutEnabled = false
        delegate = self
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public override func drawBackground(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        defer {
            for range in visibleGlyphRanges(in: glyphsToShow) {
                super.drawBackground(forGlyphRange: range, at: origin)
            }
        }
        drawDiffLineBackgrounds(forGlyphRange: glyphsToShow, at: origin)
        drawFootnoteBackgrounds(forGlyphRange: glyphsToShow, at: origin)
        drawInlineCodeBackgrounds(forGlyphRange: glyphsToShow, at: origin)
    }

    /// Draws streamed glyphs in their arriving look while text streams in.
    public weak var streamGlyphs: (any MarkdownStreamGlyphs)?

    public override func drawGlyphs(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        // AppKit draws text on the main thread.
        nonisolated(unsafe) let manager = self
        MainActor.assumeIsolated {
            for range in manager.visibleGlyphRanges(in: glyphsToShow) {
                guard let streamGlyphs = manager.streamGlyphs else {
                    manager.drawSettledGlyphs(range, at: origin)
                    continue
                }
                streamGlyphs.draw(range, at: origin, in: manager) { manager.drawSettledGlyphs($0, at: origin) }
            }
        }
    }

    private func drawSettledGlyphs(_ glyphs: NSRange, at origin: NSPoint) {
        super.drawGlyphs(forGlyphRange: glyphs, at: origin)
    }

    private nonisolated func visibleGlyphRanges(in glyphs: NSRange) -> [NSRange] {
        guard glyphs.length > 0, let textStorage else { return [] }
        let characters = characterRange(forGlyphRange: glyphs, actualGlyphRange: nil)
        var ranges: [NSRange] = []
        textStorage.enumerateAttribute(.markdownEmbeddedTable, in: characters) { value, range, _ in
            guard value == nil else { return }
            textStorage.enumerateAttribute(.markdownEmbeddedCode, in: range) { value, range, _ in
                guard value == nil else { return }
                let visible = NSIntersectionRange(glyphRange(forCharacterRange: range, actualCharacterRange: nil), glyphs)
                if visible.length > 0 { ranges.append(visible) }
            }
        }
        return ranges
    }

    public override func setExtraLineFragmentRect(_ fragmentRect: NSRect, usedRect: NSRect, textContainer: NSTextContainer) {
        var fragment = fragmentRect
        var used = usedRect
        if let textStorage, textStorage.length > 0,
           [NSAttributedString.Key.markdownEmbeddedTable, .markdownEmbeddedCode, .markdownCodeBody, .markdownSpacer, .markdownBodyFontSize].contains(where: {
               textStorage.attribute($0, at: textStorage.length - 1, effectiveRange: nil) != nil
           }) {
            fragment.size.height = 0
            used.size.height = 0
        }
        super.setExtraLineFragmentRect(fragment, usedRect: used, textContainer: textContainer)
    }

    public func layoutManager(
        _: NSLayoutManager,
        shouldSetLineFragmentRect lineFragmentRect: UnsafeMutablePointer<NSRect>,
        lineFragmentUsedRect: UnsafeMutablePointer<NSRect>,
        baselineOffset: UnsafeMutablePointer<CGFloat>,
        in container: NSTextContainer,
        forGlyphRange glyphRange: NSRange
    ) -> Bool {
        guard glyphRange.length > 0, let textStorage else { return false }
        let characters = characterRange(forGlyphRange: glyphRange, actualGlyphRange: nil)
        guard characters.location < textStorage.length else { return false }
        if textStorage.attribute(.markdownSpacer, at: characters.location, effectiveRange: nil) != nil {
            lineFragmentRect.pointee.size.height = 0
            lineFragmentUsedRect.pointee.size.height = 0
            baselineOffset.pointee = 0
            return true
        }
        var tableEntry: (MarkdownEmbeddedTable, NSRange)?
        textStorage.enumerateAttribute(.markdownEmbeddedTable, in: characters) { value, range, stop in
            guard let table = value as? MarkdownEmbeddedTable else { return }
            var fullRange = NSRange()
            _ = textStorage.attribute(.markdownEmbeddedTable, at: range.location, longestEffectiveRange: &fullRange, in: NSRange(location: 0, length: textStorage.length))
            tableEntry = (table, fullRange)
            stop.pointee = true
        }
        if let (table, range) = tableEntry {
            let first = characters.location <= range.location
            let width = max(1, container.containerSize.width - table.indent - table.trailingInset)
            let margins = textStorage.attribute(.markdownEmbeddedBlockMargins, at: range.location, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins
            let height = first ? table.measurement(viewportWidth: width).height + (margins?.before ?? 0) + (margins?.after ?? 0) : 0
            lineFragmentRect.pointee.size.height = height
            lineFragmentUsedRect.pointee = NSRect(x: table.indent, y: lineFragmentRect.pointee.minY, width: width, height: height)
            baselineOffset.pointee = first ? min(baselineOffset.pointee, height) : 0
            return true
        }
        var code: (MarkdownCodeBlock, NSRange)?
        textStorage.enumerateAttribute(.markdownCodeBlock, in: characters) { value, range, stop in
            guard let block = value as? MarkdownCodeBlock else { return }
            var fullRange = NSRange()
            _ = textStorage.attribute(.markdownCodeBlock, at: range.location, longestEffectiveRange: &fullRange, in: NSRange(location: 0, length: textStorage.length))
            code = (block, fullRange)
            stop.pointee = true
        }
        guard let (block, blockRange) = code else {
            guard let paragraph = textStorage.attribute(.paragraphStyle, at: characters.location, effectiveRange: nil) as? NSParagraphStyle else { return false }
            let centeredBaseline = markdownBaseline(in: characters, lineRect: lineFragmentRect.pointee,
                                                    usedRect: lineFragmentUsedRect.pointee)
            if let centeredBaseline { baselineOffset.pointee = centeredBaseline }
            let before = characters.location == 0 ? paragraph.paragraphSpacingBefore : 0
            let after = NSMaxRange(characters) == textStorage.length && !textStorage.string.hasSuffix("\n")
                ? paragraph.paragraphSpacing : 0
            guard before > 0 || after > 0 else { return centeredBaseline != nil }
            lineFragmentRect.pointee.size.height += before + after
            lineFragmentUsedRect.pointee.size.height += before + after
            baselineOffset.pointee += before
            return true
        }
        let margins = textStorage.attribute(.markdownEmbeddedBlockMargins, at: blockRange.location, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins
        let outerHeight = (margins?.before ?? 0) + (margins?.after ?? 0)

        if block.isCollapsed {
            let indent = textStorage.attribute(.markdownBlockIndent, at: blockRange.location, effectiveRange: nil) as? CGFloat ?? 0
            lineFragmentRect.pointee.size.height = Self.codeHeaderHeight + outerHeight
            lineFragmentUsedRect.pointee = NSRect(x: indent, y: lineFragmentRect.pointee.minY,
                                                width: codeCardWidth(for: block, at: blockRange.location, in: container),
                                                height: Self.codeHeaderHeight + outerHeight)
            baselineOffset.pointee = 0
            return true
        }

        if let embedded = textStorage.attribute(.markdownEmbeddedCode, at: blockRange.location, effectiveRange: nil) as? MarkdownEmbeddedCode {
            let first = characters.location <= blockRange.location
            let width = codeCardWidth(for: block, at: blockRange.location, in: container)
            let naturalHeight = block.isSnippet ? MarkdownEmbeddedCode.snippetHeight
                : Self.codeHeaderHeight + Self.codeSeparatorHeight + embedded.measurement(viewportWidth: width).height
            let contentHeight = block.isSnippet ? naturalHeight : min(naturalHeight, embedded.maximumHeight ?? naturalHeight)
            let height = first ? contentHeight + outerHeight : 0
            lineFragmentRect.pointee.size.height = height
            lineFragmentUsedRect.pointee = NSRect(x: embedded.indent, y: lineFragmentRect.pointee.minY, width: width, height: height)
            baselineOffset.pointee = 0
            return true
        }

        if block.isSnippet {
            let first = characters.location <= blockRange.location
            let lineHeight = lineFragmentRect.pointee.height
            let height = first ? MarkdownEmbeddedCode.snippetHeight + outerHeight : 0
            let indent = textStorage.attribute(.markdownBlockIndent, at: blockRange.location, effectiveRange: nil) as? CGFloat ?? 0
            lineFragmentRect.pointee.size.height = height
            lineFragmentUsedRect.pointee = NSRect(x: indent, y: lineFragmentRect.pointee.minY,
                                                width: codeCardWidth(for: block, at: blockRange.location, in: container), height: height)
            baselineOffset.pointee = first ? baselineOffset.pointee + max(0, (MarkdownEmbeddedCode.snippetHeight - lineHeight) / 2) : 0
            return true
        }

        let top = characters.location <= blockRange.location ? Self.codeHeaderHeight + Self.codeTopPadding : 0
        let bottom = NSMaxRange(characters) >= NSMaxRange(blockRange) ? Self.codeBottomPadding : 0
        guard top > 0 || bottom > 0 else { return false }
        lineFragmentRect.pointee.size.height += top + bottom
        lineFragmentUsedRect.pointee.size.height += top + bottom
        baselineOffset.pointee += top
        return true
    }

    private func markdownBaseline(in characters: NSRange, lineRect: NSRect, usedRect: NSRect) -> CGFloat? {
        guard let textStorage,
              let lineFont = textStorage.attribute(.markdownLineFont, at: characters.location, effectiveRange: nil) as? NSFont else { return nil }
        var ascent = lineFont.ascender
        var descent = lineFont.descender
        var containsEmbeddedContent = false
        textStorage.enumerateAttributes(in: characters) { attributes, _, stop in
            if attributes[.attachment] != nil || attributes[.markdownCodeBody] != nil {
                containsEmbeddedContent = true
                stop.pointee = true
                return
            }
            guard let font = attributes[.font] as? NSFont else { return }
            let offset = attributes[.baselineOffset] as? CGFloat ?? 0
            ascent = max(ascent, font.ascender + offset)
            descent = min(descent, font.descender + offset)
        }
        guard !containsEmbeddedContent else { return nil }
        // CSS distributes a line's extra leading equally above and below its font metrics.
        return usedRect.minY - lineRect.minY + (usedRect.height + ascent + descent) / 2
    }

    func codeBlockLayouts(in container: NSTextContainer) -> [MarkdownCodeBlockLayout] {
        guard let textStorage, textStorage.length > 0 else { return [] }
        ensureLayout(for: container)
        var layouts: [MarkdownCodeBlockLayout] = []
        textStorage.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: textStorage.length)) { value, range, _ in
            guard let block = value as? MarkdownCodeBlock else { return }
            let glyphs = glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            var top: CGFloat?
            var bottom: CGFloat = 0
            enumerateLineFragments(forGlyphRange: glyphs) { rect, _, _, _, _ in
                top = min(top ?? rect.minY, rect.minY)
                bottom = max(bottom, rect.maxY)
            }
            guard let top, bottom > top else { return }
            let margins = textStorage.attribute(.markdownEmbeddedBlockMargins, at: range.location, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins
            let before = margins?.before ?? 0
            let after = margins?.after ?? 0
            let indent = (textStorage.attribute(.markdownBlockIndent, at: range.location, effectiveRange: nil) as? CGFloat) ?? 0
            let width = codeCardWidth(for: block, at: range.location, in: container)
            layouts.append(MarkdownCodeBlockLayout(
                block: block,
                characterRange: range,
                glyphRange: glyphs,
                frame: NSRect(x: indent, y: top + before, width: width, height: bottom - top - before - after)
            ))
        }
        return layouts
    }

    private func codeCardWidth(for block: MarkdownCodeBlock, at location: Int, in container: NSTextContainer) -> CGFloat {
        guard let textStorage else { return 1 }
        let embedded = textStorage.attribute(.markdownEmbeddedCode, at: location, effectiveRange: nil) as? MarkdownEmbeddedCode
        let indent = embedded?.indent ?? (textStorage.attribute(.markdownBlockIndent, at: location, effectiveRange: nil) as? CGFloat) ?? 0
        let depth = textStorage.attribute(.markdownQuoteDepth, at: location, effectiveRange: nil) as? Int ?? 0
        let fontSize = textStorage.attribute(.markdownBodyFontSize, at: location, effectiveRange: nil) as? CGFloat ?? 14
        let trailingInset = embedded?.trailingInset ?? CGFloat(depth) * fontSize
        let availableWidth = max(1, container.containerSize.width - indent - trailingInset)
        if let embedded { return embedded.preferredCardWidth(availableWidth: availableWidth) }
        if !block.isSnippet { return availableWidth }
        let naturalWidth = textStorage.attribute(.markdownCodeNaturalWidth, at: location, effectiveRange: nil) as? CGFloat
            ?? MarkdownEmbeddedCode.minimumCardWidth(for: block)
        return min(availableWidth, naturalWidth)
    }
}

@MainActor
struct MarkdownCodeBlockLayout {
    let block: MarkdownCodeBlock
    let characterRange: NSRange
    let glyphRange: NSRange
    let frame: NSRect

    var headerFrame: NSRect {
        NSRect(x: frame.minX, y: frame.minY, width: frame.width,
               height: block.isSnippet ? MarkdownEmbeddedCode.snippetHeight : MarkdownTextLayoutManager.codeHeaderHeight)
    }
}
