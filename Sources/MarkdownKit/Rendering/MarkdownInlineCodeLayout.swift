import AppKit

struct MarkdownInlineCodeMetrics: Sendable {
    let padding: CGFloat
    let margin: CGFloat
    let cornerRadius: CGFloat
    let verticalPadding: CGFloat
    let lineHeight: CGFloat

    init(pointSize: CGFloat) {
        padding = pointSize * 0.4
        margin = pointSize * 0.25
        cornerRadius = pointSize * 0.25
        verticalPadding = pointSize * 0.1
        lineHeight = pointSize
    }

    var boundarySpacing: CGFloat { padding + margin + 1 }

    func backgroundRect(for enclosingRect: NSRect, containerWidth: CGFloat, isFirstFragment: Bool = true, isLastFragment: Bool) -> NSRect {
        let left = max(0.5, enclosingRect.minX - (isFirstFragment ? padding + 0.5 : 0))
        let right = min(containerWidth - 0.5, enclosingRect.maxX - (isLastFragment ? margin + 0.5 : 0))
        let height = lineHeight + verticalPadding * 2 + 2
        return NSRect(x: left, y: enclosingRect.midY - height * 0.5, width: max(0, right - left), height: height)
    }
}

struct MarkdownInlineCodeFragment {
    let glyphRange: NSRange
    let enclosingRect: NSRect
    let isFirst: Bool
    let isLast: Bool
}

@MainActor
enum MarkdownInlineCodeLayout {
    nonisolated static func fragments(for glyphs: NSRange, in manager: NSLayoutManager, container: NSTextContainer) -> [MarkdownInlineCodeFragment] {
        guard glyphs.length > 0 else { return [] }
        var fragments: [MarkdownInlineCodeFragment] = []
        manager.enumerateLineFragments(forGlyphRange: glyphs) { _, usedRect, lineContainer, lineGlyphs, _ in
            guard lineContainer === container else { return }
            let fragmentGlyphs = NSIntersectionRange(glyphs, lineGlyphs)
            guard fragmentGlyphs.length > 0 else { return }
            // A multi-line enclosing rect can include unused space at the line end.
            // The inline box ends at its own glyphs, including their space advances.
            var bounds = manager.boundingRect(forGlyphRange: fragmentGlyphs, in: container)
            let lastGlyph = NSMaxRange(fragmentGlyphs) - 1
            if let storage = manager.textStorage {
                let character = manager.characterIndexForGlyph(at: lastGlyph)
                if (storage.string as NSString).character(at: character) == 0x20,
                   let font = storage.attribute(.font, at: character, effectiveRange: nil) as? NSFont {
                    // TextKit may omit a wrapping space from its used bounds; CSS break-spaces keeps it.
                    let line = manager.lineFragmentRect(forGlyphAt: lastGlyph, effectiveRange: nil)
                    let location = manager.location(forGlyphAt: lastGlyph)
                    let kern = (storage.attribute(.kern, at: character, effectiveRange: nil) as? NSNumber).map { CGFloat(truncating: $0) } ?? 0
                    let spaceEnd = line.minX + location.x + font.advancement(forGlyph: font.glyph(withName: "space")).width + kern
                    bounds.size.width = max(0, spaceEnd - bounds.minX)
                }
            }
            fragments.append(MarkdownInlineCodeFragment(
                glyphRange: fragmentGlyphs,
                enclosingRect: NSRect(x: bounds.minX, y: usedRect.minY, width: bounds.width, height: usedRect.height),
                isFirst: fragmentGlyphs.location == glyphs.location,
                isLast: NSMaxRange(fragmentGlyphs) == NSMaxRange(glyphs)
            ))
        }
        return fragments
    }

    static func apply(to text: NSMutableAttributedString) {
        guard text.length > 0 else { return }
        var ranges: [NSRange] = []
        text.enumerateAttribute(.markdownInlineCode, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard value != nil, text.attribute(.markdownInlineCodeSpacingApplied, at: range.location, effectiveRange: nil) == nil else { return }
            ranges.append(range)
        }
        let string = text.string as NSString
        for range in ranges {
            guard range.length > 0, let font = text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont else { continue }
            let logicalPointSize = text.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat ?? font.pointSize
            let spacing = MarkdownInlineCodeMetrics(pointSize: logicalPointSize).boundarySpacing
            let paragraphRange = string.paragraphRange(for: NSRange(location: range.location, length: 0))
            if range.location == paragraphRange.location {
                let paragraph = (text.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle ?? NSMutableParagraphStyle()
                paragraph.firstLineHeadIndent = paragraph.headIndent + spacing
                text.addAttribute(.paragraphStyle, value: paragraph, range: paragraphRange)
            } else {
                let previous = string.rangeOfComposedCharacterSequence(at: range.location - 1)
                if NSMaxRange(previous) <= range.location,
                   !string.substring(with: previous).unicodeScalars.contains(where: CharacterSet.newlines.contains) {
                    addKern(spacing, to: text, range: previous)
                }
            }
            let last = string.rangeOfComposedCharacterSequence(at: NSMaxRange(range) - 1)
            if last.location >= range.location, NSMaxRange(last) <= NSMaxRange(range) {
                addKern(spacing, to: text, range: last)
            }
            text.addAttribute(.markdownInlineCodeSpacingApplied, value: true, range: range)
        }
    }

    private static func addKern(_ amount: CGFloat, to text: NSMutableAttributedString, range: NSRange) {
        var values: [(NSRange, CGFloat)] = []
        text.enumerateAttribute(.kern, in: range) { value, range, _ in
            values.append((range, ((value as? NSNumber).map { CGFloat(truncating: $0) } ?? 0) + amount))
        }
        for (range, kern) in values { text.addAttribute(.kern, value: kern, range: range) }
    }
}

extension NSAttributedString.Key {
    static let markdownInlineCodeSpacingApplied = NSAttributedString.Key("MarkdownInlineCodeSpacingApplied")
    static let markdownInlineCodeFontSize = NSAttributedString.Key("MarkdownInlineCodeFontSize")
}
