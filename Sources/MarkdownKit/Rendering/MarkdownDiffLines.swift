import AppKit

/// Unified diff lines in a code block read as additions and deletions:
/// each added or removed line is tinted across the block's full width.
@MainActor
enum MarkdownDiffLines {
    static func isDiff(_ language: String?) -> Bool {
        guard let language else { return false }
        return ["diff", "patch"].contains(language.lowercased())
    }

    static func mark(_ text: NSMutableAttributedString) {
        let string = text.string as NSString
        string.enumerateSubstrings(in: NSRange(location: 0, length: string.length), options: [.byLines, .substringNotRequired]) { _, line, _, _ in
            guard let color = tint(for: string.substring(with: line)) else { return }
            let paragraph = string.paragraphRange(for: line)
            text.addAttribute(.markdownDiffLine, value: color, range: paragraph)
        }
    }

    private static func tint(for line: String) -> NSColor? {
        if line.hasPrefix("+++") || line.hasPrefix("---") { return nil }
        if line.hasPrefix("+") { return MarkdownStyle.success.withAlphaComponent(0.14) }
        if line.hasPrefix("-") { return MarkdownStyle.error.withAlphaComponent(0.14) }
        return nil
    }
}

extension MarkdownTextLayoutManager {
    nonisolated func drawDiffLineBackgrounds(forGlyphRange glyphsToShow: NSRange, at origin: NSPoint) {
        guard glyphsToShow.length > 0, let textStorage else { return }
        let characters = characterRange(forGlyphRange: glyphsToShow, actualGlyphRange: nil)
        textStorage.enumerateAttribute(.markdownDiffLine, in: characters) { value, range, _ in
            guard let color = value as? NSColor else { return }
            let glyphs = glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            enumerateLineFragments(forGlyphRange: glyphs) { rect, _, container, _, _ in
                color.setFill()
                NSRect(x: 0, y: rect.minY, width: max(rect.width, container.containerSize.width), height: rect.height)
                    .offsetBy(dx: origin.x, dy: origin.y).fill(using: .sourceOver)
            }
        }
    }
}

extension NSAttributedString.Key {
    static let markdownDiffLine = NSAttributedString.Key("MarkdownDiffLine")
}
