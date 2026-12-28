import AppKit

extension MarkdownTextLayoutManager {
    nonisolated func drawInlineCodeBackgrounds(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        guard glyphsToShow.length > 0, let textStorage else { return }
        let characters = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
        let fullText = NSRange(location: 0, length: textStorage.length)
        textStorage.enumerateAttribute(.markdownInlineCode, in: characters) { value, visibleRange, _ in
            guard let color = value as? NSColor,
                  textStorage.attribute(.markdownEmbeddedTable, at: visibleRange.location, effectiveRange: nil) == nil,
                  textStorage.attribute(.markdownEmbeddedCode, at: visibleRange.location, effectiveRange: nil) == nil else { return }
            var range = NSRange()
            _ = textStorage.attribute(.markdownInlineCode, at: visibleRange.location, longestEffectiveRange: &range, in: fullText)
            let glyphs = glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            guard glyphs.length > 0, let container = textContainer(forGlyphAt: glyphs.location, effectiveRange: nil) else { return }
            let font = textStorage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont
            let pointSize = textStorage.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat ?? font?.pointSize ?? 12.25
            let metrics = MarkdownInlineCodeMetrics(pointSize: pointSize)
            for fragment in MarkdownInlineCodeLayout.fragments(for: glyphs, in: self, container: container) {
                guard NSIntersectionRange(fragment.glyphRange, glyphsToShow).length > 0 else { continue }
                let background = metrics.backgroundRect(
                    for: fragment.enclosingRect,
                    containerWidth: container.containerSize.width,
                    isFirstFragment: fragment.isFirst,
                    isLastFragment: fragment.isLast
                ).offsetBy(dx: origin.x, dy: origin.y)
                drawInlineCodeFragment(background, first: fragment.isFirst, last: fragment.isLast, metrics: metrics, color: color)
            }
        }
    }

    private nonisolated func drawInlineCodeFragment(_ rect: NSRect, first: Bool, last: Bool, metrics: MarkdownInlineCodeMetrics, color: NSColor) {
        guard !rect.isEmpty else { return }
        var unsliced = rect
        let extensionWidth = metrics.cornerRadius + 1
        if !first {
            unsliced.origin.x -= extensionWidth
            unsliced.size.width += extensionWidth
        }
        if !last { unsliced.size.width += extensionWidth }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        // CSS box-decoration-break: slice has no end border or rounded corners at a wrap.
        NSBezierPath(rect: rect.insetBy(dx: -0.5, dy: -0.5)).addClip()
        let path = NSBezierPath(roundedRect: unsliced, xRadius: metrics.cornerRadius, yRadius: metrics.cornerRadius)
        color.setFill()
        path.fill()
        MainActor.assumeIsolated { MarkdownStyle.inlineCodeBorder }.setStroke()
        path.lineWidth = 1
        path.stroke()
    }
}
