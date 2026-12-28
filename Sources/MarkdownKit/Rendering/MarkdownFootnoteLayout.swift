import AppKit
import ThemeKit

final class MarkdownFootnoteCitation: NSObject {}

final class MarkdownFootnoteCard: NSObject {
    let numberLength: Int
    let fontSize: CGFloat
    var naturalWidth: CGFloat = 0

    init(numberLength: Int, fontSize: CGFloat) {
        self.numberLength = numberLength
        self.fontSize = fontSize
    }
}

extension NSAttributedString.Key {
    static let markdownFootnoteCitation = NSAttributedString.Key("MarkdownFootnoteCitation")
    static let markdownFootnoteCard = NSAttributedString.Key("MarkdownFootnoteCard")
    static let markdownFootnoteNumber = NSAttributedString.Key("MarkdownFootnoteNumber")
    static let markdownFootnoteSpacingApplied = NSAttributedString.Key("MarkdownFootnoteSpacingApplied")
}

@MainActor
enum MarkdownFootnoteLayout {
    /// The mark behind a note's number is at least a square of this height.
    nonisolated static var citationHeight: CGFloat { ThemeTypography.scaled(16) }

    static func apply(to text: NSMutableAttributedString) {
        guard text.length > 0 else { return }
        let all = NSRange(location: 0, length: text.length)
        var citations: [NSRange] = []
        text.enumerateAttribute(.markdownFootnoteCitation, in: all) { value, range, _ in
            if value != nil, text.attribute(.markdownFootnoteSpacingApplied, at: range.location, effectiveRange: nil) == nil { citations.append(range) }
        }
        for range in citations {
            guard let font = text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont else { continue }
            let width = ((text.string as NSString).substring(with: range) as NSString).size(withAttributes: [.font: font]).width
            let padding = max(2, (citationHeight - width) * 0.5)
            addBoundarySpacing(padding + 2, to: text, range: range)
        }
        var cards: [(MarkdownFootnoteCard, NSRange)] = []
        text.enumerateAttribute(.markdownFootnoteCard, in: all) { value, range, _ in
            if let card = value as? MarkdownFootnoteCard { cards.append((card, range)) }
        }
        for (card, range) in cards {
            if text.attribute(.markdownFootnoteSpacingApplied, at: range.location, effectiveRange: nil) == nil {
                addBoundarySpacing(card.fontSize * 0.66, to: text, range: range)
            }
            let content = NSMutableAttributedString(attributedString: text.attributedSubstring(from: range))
            content.removeAttribute(.paragraphStyle, range: NSRange(location: 0, length: content.length))
            card.naturalWidth = content.size().width + card.fontSize * 0.66
        }
    }

    private static func addBoundarySpacing(_ amount: CGFloat, to text: NSMutableAttributedString, range: NSRange) {
        let string = text.string as NSString
        let paragraph = string.paragraphRange(for: NSRange(location: range.location, length: 0))
        if range.location == paragraph.location {
            let style = (text.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
            style.firstLineHeadIndent += amount
            text.addAttribute(.paragraphStyle, value: style, range: paragraph)
        } else {
            let previous = string.rangeOfComposedCharacterSequence(at: range.location - 1)
            if !string.substring(with: previous).unicodeScalars.contains(where: CharacterSet.newlines.contains) {
                addKern(amount, to: text, range: previous)
            }
        }
        addKern(amount, to: text, range: string.rangeOfComposedCharacterSequence(at: NSMaxRange(range) - 1))
        text.addAttribute(.markdownFootnoteSpacingApplied, value: true, range: range)
    }

    private static func addKern(_ amount: CGFloat, to text: NSMutableAttributedString, range: NSRange) {
        var spans: [(NSRange, CGFloat)] = []
        text.enumerateAttribute(.kern, in: range) { value, range, _ in
            spans.append((range, (value as? NSNumber).map { CGFloat(truncating: $0) } ?? 0))
        }
        for (range, kern) in spans { text.addAttribute(.kern, value: kern + amount, range: range) }
    }
}

extension MarkdownTextLayoutManager {
    func footnoteCardLink(at point: NSPoint, origin: NSPoint, onlyPadding: Bool = false) -> URL? {
        guard let textStorage, let container = textContainers.first else { return nil }
        ensureLayout(for: container)
        let local = NSPoint(x: point.x - origin.x, y: point.y - origin.y)
        var target: URL?
        textStorage.enumerateAttribute(.markdownFootnoteCard, in: NSRange(location: 0, length: textStorage.length)) { value, range, stop in
            guard let card = value as? MarkdownFootnoteCard,
                  let link = textStorage.attribute(.link, at: range.location, effectiveRange: nil) as? URL else { return }
            let glyphs = glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            guard glyphs.length > 0, footnoteCardRects(card, glyphs: glyphs, container: container).contains(where: { $0.contains(local) }) else { return }
            let glyph = glyphIndex(for: local, in: container)
            if NSLocationInRange(glyph, glyphs) {
                let character = characterIndexForGlyph(at: glyph)
                let containsGlyph = boundingRect(forGlyphRange: NSRange(location: glyph, length: 1), in: container).contains(local)
                if onlyPadding, containsGlyph { return }
                if let nested = textStorage.attribute(.link, at: character, effectiveRange: nil) as? URL, nested != link, containsGlyph { return }
            }
            target = link
            stop.pointee = true
        }
        return target
    }

    public func layoutManager(_ manager: NSLayoutManager, shouldBreakLineByWordBeforeCharacterAt index: Int) -> Bool {
        guard let textStorage, index < textStorage.length,
              let card = textStorage.attribute(.markdownFootnoteCard, at: index, effectiveRange: nil) as? MarkdownFootnoteCard else { return true }
        var range = NSRange()
        _ = textStorage.attribute(.markdownFootnoteCard, at: index, longestEffectiveRange: &range,
                                  in: NSRange(location: 0, length: textStorage.length))
        guard index > range.location else { return true }
        guard let container = manager.textContainers.first else { return true }
        return card.naturalWidth > container.containerSize.width
    }

    public func layoutManager(_ manager: NSLayoutManager, shouldUseTemporaryAttributes attributes: [NSAttributedString.Key: Any],
                       forDrawingToScreen: Bool, atCharacterIndex index: Int, effectiveRange: NSRangePointer?) -> [NSAttributedString.Key: Any]? {
        guard let textStorage, index < textStorage.length else { return attributes }
        let isCard = textStorage.attribute(.markdownFootnoteCard, at: index, effectiveRange: nil) != nil
        let isCitation = textStorage.attribute(.markdownFootnoteCitation, at: index, effectiveRange: nil) != nil
        guard isCard || isCitation else { return attributes }
        var range = NSRange()
        _ = textStorage.attribute(isCitation ? .markdownFootnoteCitation : .markdownFootnoteCard, at: index,
                                  longestEffectiveRange: &range, in: NSRange(location: 0, length: textStorage.length))
        if let effectiveRange {
            let intersection = NSIntersectionRange(effectiveRange.pointee, range)
            effectiveRange.pointee = intersection.length > 0 ? intersection : range
        }
        var result = attributes
        result[.foregroundColor] = isCitation ? MarkdownStyle.secondaryText : MarkdownStyle.descriptionText
        result[.underlineStyle] = 0
        return result
    }

    nonisolated func drawFootnoteBackgrounds(forGlyphRange visibleGlyphs: NSRange, at origin: NSPoint) {
        guard visibleGlyphs.length > 0, let textStorage else { return }
        let visibleCharacters = characterRange(forGlyphRange: visibleGlyphs, actualGlyphRange: nil)
        let all = NSRange(location: 0, length: textStorage.length)
        for key in [NSAttributedString.Key.markdownFootnoteCard, .markdownFootnoteCitation] {
            textStorage.enumerateAttribute(key, in: visibleCharacters) { value, visible, _ in
                guard value != nil, textStorage.attribute(.markdownEmbeddedTable, at: visible.location, effectiveRange: nil) == nil,
                      textStorage.attribute(.markdownEmbeddedCode, at: visible.location, effectiveRange: nil) == nil else { return }
                var range = NSRange()
                _ = textStorage.attribute(key, at: visible.location, longestEffectiveRange: &range, in: all)
                let glyphs = glyphRange(forCharacterRange: range, actualCharacterRange: nil)
                guard glyphs.length > 0, let container = textContainer(forGlyphAt: glyphs.location, effectiveRange: nil) else { return }
                if let card = value as? MarkdownFootnoteCard {
                    drawFootnoteCard(card, range: range, glyphs: glyphs, container: container, origin: origin)
                } else {
                    drawFootnoteCitation(range: range, glyphs: glyphs, container: container, origin: origin)
                }
            }
        }
    }

    private nonisolated func drawFootnoteCitation(range: NSRange, glyphs: NSRange, container: NSTextContainer, origin: NSPoint) {
        guard let textStorage, let font = textStorage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont else { return }
        let text = (textStorage.string as NSString).substring(with: range) as NSString
        let width = text.size(withAttributes: [.font: font]).width
        let height = MarkdownFootnoteLayout.citationHeight
        let padding = max(2, (height - width) * 0.5)
        let line = lineFragmentRect(forGlyphAt: glyphs.location, effectiveRange: nil)
        let location = location(forGlyphAt: glyphs.location)
        let baseline = (textStorage.attribute(.baselineOffset, at: range.location, effectiveRange: nil) as? NSNumber).map { CGFloat(truncating: $0) } ?? 0
        let rect = NSRect(x: max(0, min(container.containerSize.width - width - padding * 2, line.minX + location.x - padding)),
                          y: max(line.minY, line.minY + location.y - baseline - font.ascender - 3),
                          width: width + padding * 2, height: height).offsetBy(dx: origin.x, dy: origin.y)
        MainActor.assumeIsolated { MarkdownStyle.controlHover }.setFill()
        NSBezierPath(roundedRect: rect, xRadius: 4, yRadius: 4).fill()
    }

    private nonisolated func drawFootnoteCard(_ card: MarkdownFootnoteCard, range: NSRange, glyphs: NSRange, container: NSTextContainer, origin: NSPoint) {
        let rects = footnoteCardRects(card, glyphs: glyphs, container: container)
        for (index, local) in rects.enumerated() where !local.isEmpty {
            let rect = local.offsetBy(dx: origin.x, dy: origin.y)
            let path = NSBezierPath(roundedRect: rect, xRadius: 8, yRadius: 8)
            MainActor.assumeIsolated { MarkdownStyle.surface }.setFill()
            path.fill()
            if index == 0, let textStorage {
                let numbers = textStorage.attributedSubstring(from: NSRange(location: range.location, length: card.numberLength))
                let numberWidth = (numbers.string as NSString).size(withAttributes: [.font: numbers.attribute(.font, at: 0, effectiveRange: nil)!]).width
                let width = numberWidth + card.fontSize * 1.32
                NSGraphicsContext.saveGraphicsState()
                path.addClip()
                MainActor.assumeIsolated { MarkdownStyle.controlBackground }.setFill()
                NSBezierPath(rect: NSRect(x: rect.minX, y: rect.minY, width: min(rect.width, width), height: rect.height)).fill()
                NSGraphicsContext.restoreGraphicsState()
            }
            MainActor.assumeIsolated { MarkdownStyle.border }.setStroke()
            path.lineWidth = 1
            path.stroke()
        }
    }

    private nonisolated func footnoteCardRects(_ card: MarkdownFootnoteCard, glyphs: NSRange, container: NSTextContainer) -> [NSRect] {
        let fragments = MarkdownInlineCodeLayout.fragments(for: glyphs, in: self, container: container)
        guard !fragments.isEmpty else { return [] }
        let padding = card.fontSize * 0.66
        var rects: [NSRect] = []
        for fragment in fragments {
            let left = max(0.5, fragment.enclosingRect.minX - (fragment.isFirst ? padding : 0))
            let right = min(container.containerSize.width - 0.5, fragment.enclosingRect.maxX + (fragment.isLast ? 0 : padding))
            rects.append(NSRect(x: left, y: fragment.enclosingRect.midY - card.fontSize * 0.8 - 1,
                                width: max(0, right - left), height: card.fontSize * 1.6 + 2))
        }
        return rects
    }
}
