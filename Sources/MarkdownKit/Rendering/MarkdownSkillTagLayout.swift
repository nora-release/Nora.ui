import AppKit
import Hugeicons

extension NSAttributedString.Key {
    static let markdownSkillTag = NSAttributedString.Key("MarkdownSkillTag")
    static let markdownSkillTagSpacingApplied = NSAttributedString.Key("MarkdownSkillTagSpacingApplied")
}

@MainActor
enum MarkdownSkillTagLayout {
    static func apply(to text: NSMutableAttributedString) {
        guard text.length > 0 else { return }
        var ranges: [NSRange] = []
        text.enumerateAttribute(.markdownSkillTag, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard value != nil, text.attribute(.markdownSkillTagSpacingApplied, at: range.location, effectiveRange: nil) == nil else { return }
            ranges.append(range)
        }
        for range in ranges.reversed() {
            guard let font = text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont,
                  let color = text.attribute(.foregroundColor, at: range.location, effectiveRange: nil) as? NSColor else { continue }
            text.addAttribute(.markdownSkillTagSpacingApplied, value: true, range: range)
            let size = font.pointSize
            let icon = MarkdownAdornmentAttachment(size: NSSize(width: size + 6, height: size), baseline: font.descender) { rect in
                Hugeicon.sparkles.draw(in: NSRect(x: rect.minX + 2, y: rect.minY, width: size, height: size), color: color, strokeWidth: 2)
            }
            text.insert(MarkdownAdornmentAttachment.text(icon, attributes: text.attributes(at: range.location, effectiveRange: nil), isLeading: true), at: range.location)
        }
    }
}
