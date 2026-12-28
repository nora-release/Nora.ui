import AppKit
import Litext

struct MarkdownBodyInsets {
    let top: CGFloat
    let bottom: CGFloat
}

@MainActor
enum MarkdownBodyMetrics {
    static func measurement(of layout: TextLabel.Layout, width: CGFloat) -> (size: NSSize, insets: MarkdownBodyInsets) {
        let suggested = layout.sizeThatFits(NSSize(width: width, height: .greatestFiniteMagnitude))
        if layout.containerSize.width != width {
            layout.containerSize = NSSize(width: width, height: suggested.height)
        }
        var lines = layout.layoutLines
        if lines.isEmpty, layout.attributedString.length > 0 {
            layout.containerSize = NSSize(width: width, height: suggested.height)
            lines = layout.layoutLines
        }
        let insets = insets(for: layout.attributedString, lines: lines)
        let naturalHeight = lines.last.map { layout.containerSize.height - $0.rect.minY } ?? 0
        let size = NSSize(width: min(width, suggested.width), height: naturalHeight + insets.top + insets.bottom)
        return (size, insets)
    }

    static func size(of layout: TextLabel.Layout, width: CGFloat) -> NSSize {
        measurement(of: layout, width: width).size
    }

    private static func insets(for text: NSAttributedString, lines: [TextLabel.LayoutLine]) -> MarkdownBodyInsets {
        guard text.length > 0, let first = lines.first, let last = lines.last else {
            return MarkdownBodyInsets(top: 0, bottom: 0)
        }
        func paragraph(at location: Int) -> NSParagraphStyle? {
            text.attribute(.paragraphStyle, at: min(location, text.length - 1), effectiveRange: nil) as? NSParagraphStyle
        }
        func leading(for line: TextLabel.LayoutLine) -> CGFloat {
            guard text.attribute(.litextAttachment, at: line.stringRange.location, effectiveRange: nil) == nil else { return 0 }
            return max(0, (paragraph(at: line.stringRange.location)?.minimumLineHeight ?? 0) - line.rect.height) / 2
        }
        // CoreText measures ink metrics at the document edges. The message body
        // keeps the logical line boxes used by the existing chat typography.
        let top = leading(for: first) + max(0, paragraph(at: first.stringRange.location)?.paragraphSpacingBefore ?? 0)
        let bottom = leading(for: last) + max(0, paragraph(at: last.stringRange.location)?.paragraphSpacing ?? 0)
        return MarkdownBodyInsets(top: top, bottom: bottom)
    }

}
