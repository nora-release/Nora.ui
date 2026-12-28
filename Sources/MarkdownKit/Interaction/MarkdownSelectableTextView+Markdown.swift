import AppKit
import ThemeKit

extension MarkdownSelectableTextView {
    func drawMarkdownDecorations(in dirtyRect: NSRect) {
        guard let textStorage, let layoutManager, let textContainer else { return }
        layoutManager.ensureLayout(for: textContainer)
        let all = NSRange(location: 0, length: textStorage.length)

        var rules: [(x: CGFloat, width: CGFloat, range: NSRange, top: CGFloat, bottom: CGFloat)] = []
        for attribute in [NSAttributedString.Key.markdownDetail, .markdownQuoteOrigins] {
            textStorage.enumerateAttribute(attribute, in: all) { value, range, _ in
                guard let value else { return }
                let glyphs = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
                var top: CGFloat?
                var bottom: CGFloat = 0
                layoutManager.enumerateLineFragments(forGlyphRange: glyphs) { _, used, _, _, _ in
                    top = min(top ?? used.minY, used.minY)
                    bottom = max(bottom, used.maxY)
                }
                guard let top else { return }
                let origins = attribute == .markdownDetail ? [CGFloat(0)] : (value as? [CGFloat] ?? [])
                let width: CGFloat = attribute == .markdownDetail ? 2 : 4
                for x in origins {
                    if let last = rules.lastIndex(where: { $0.x == x && $0.width == width && NSMaxRange($0.range) == range.location }) {
                        rules[last].range.length += range.length
                        rules[last].bottom = max(rules[last].bottom, bottom)
                    } else {
                        rules.append((x, width, range, top, bottom))
                    }
                }
            }
        }
        for span in rules {
            let isQuote = span.width == 4
            let inset: CGFloat = isQuote ? 0 : 1
            let rule = NSRect(x: textContainerOrigin.x + span.x + inset, y: textContainerOrigin.y + span.top + inset, width: span.width, height: max(0, span.bottom - span.top - inset * 2))
            guard rule.intersects(dirtyRect) else { continue }
            MarkdownStyle.detailRule.setFill()
            if isQuote { NSBezierPath(rect: rule).fill() }
            else { NSBezierPath(roundedRect: rule, xRadius: 1, yRadius: 1).fill() }
        }

        textStorage.enumerateAttribute(.markdownTaskMarker, in: all) { value, range, _ in
            guard let task = value as? MarkdownTaskMarker else { return }
            let glyph = layoutManager.glyphIndexForCharacter(at: range.location)
            let line = layoutManager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
            let rect = NSRect(x: textContainerOrigin.x + task.indent, y: textContainerOrigin.y + line.midY - 6.5, width: 13, height: 13)
            guard rect.intersects(dirtyRect) else { return }
            let path = NSBezierPath(roundedRect: rect.insetBy(dx: 0.5, dy: 0.5), xRadius: 3, yRadius: 3)
            if task.checked {
                NSColor.themeAccent.setFill()
                path.fill()
                let check = NSBezierPath()
                check.move(to: NSPoint(x: rect.minX + 3, y: rect.minY + 6.5))
                check.line(to: NSPoint(x: rect.minX + 5.5, y: rect.minY + 9))
                check.line(to: NSPoint(x: rect.minX + 10, y: rect.minY + 4))
                check.lineWidth = 1.5
                check.lineCapStyle = .round
                check.lineJoinStyle = .round
                NSColor.inkWhite.setStroke()
                check.stroke()
            } else {
                MarkdownStyle.secondaryText.withAlphaComponent(0.45).setStroke()
                path.lineWidth = 1
                path.stroke()
            }
        }

        textStorage.enumerateAttribute(.markdownThematicBreak, in: all) { value, range, _ in
            guard let indent = value as? CGFloat else { return }
            let glyph = layoutManager.glyphIndexForCharacter(at: range.location)
            let line = layoutManager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil)
            let y = textContainerOrigin.y + line.midY
            guard dirtyRect.minY <= y, dirtyRect.maxY >= y else { return }
            let rule = NSBezierPath()
            let paragraph = textStorage.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle
            let trailingInset = max(0, -(paragraph?.tailIndent ?? 0))
            rule.move(to: NSPoint(x: textContainerOrigin.x + indent, y: y))
            rule.line(to: NSPoint(x: textContainerOrigin.x + textContainer.containerSize.width - trailingInset, y: y))
            rule.lineWidth = 1
            rule.setLineDash([2, 3], count: 2, phase: 0)
            MarkdownStyle.detailRule.setStroke()
            rule.stroke()
        }
    }
}
