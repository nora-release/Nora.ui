import AppKit

extension NSAttributedString.Key {
    /// Something drawn in the text that the source does not hold, so copying and quoting leave it out.
    static let markdownAdornment = NSAttributedString.Key("MarkdownAdornment")
}

/// A small picture in a line of text that is not part of what it says: a skill's icon, an alert's,
/// or the colour a code names.
@MainActor
final class MarkdownAdornmentAttachment: NSTextAttachment {
    /// - Parameters:
    ///   - baseline: How far the picture's foot is from the line's baseline.
    ///   - draw: Draws the picture in a rect of `size`.
    init(size: NSSize, baseline: CGFloat, draw: @escaping @MainActor (NSRect) -> Void) {
        super.init(data: nil, ofType: nil)
        attachmentCell = Cell(size: size, baseline: baseline, draw: draw)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// The attachment as text in the look of what it stands beside, joined to it across a wrap.
    static func text(_ attachment: MarkdownAdornmentAttachment, attributes: [NSAttributedString.Key: Any], isLeading: Bool) -> NSAttributedString {
        var attributes = attributes
        attributes[.markdownAdornment] = true
        attributes[.kern] = 0
        // A real attachment reserves glyph width at a wrap; the joiner keeps it beside its label.
        let text = NSMutableAttributedString(string: isLeading ? "\u{FFFC}\u{2060}" : "\u{2060}\u{FFFC}", attributes: attributes)
        text.addAttribute(.attachment, value: attachment, range: NSRange(location: isLeading ? 0 : 1, length: 1))
        return text
    }

    @MainActor
    private final class Cell: NSTextAttachmentCell {
        private let size: NSSize
        private let baseline: CGFloat
        private let picture: @MainActor (NSRect) -> Void

        init(size: NSSize, baseline: CGFloat, draw: @escaping @MainActor (NSRect) -> Void) {
            self.size = size
            self.baseline = baseline
            picture = draw
            super.init(textCell: "")
        }

        @available(*, unavailable)
        required init(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

        override func cellSize() -> NSSize { MainActor.assumeIsolated { size } }
        override func cellBaselineOffset() -> NSPoint { MainActor.assumeIsolated { NSPoint(x: 0, y: baseline) } }
        override func draw(withFrame cellFrame: NSRect, in _: NSView?) {
            MainActor.assumeIsolated { picture(cellFrame) }
        }
    }
}
