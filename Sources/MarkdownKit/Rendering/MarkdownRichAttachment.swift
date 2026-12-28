import AppKit
import ContentKit

@MainActor
public final class MarkdownRichAttachment: NSTextAttachment {
    public let content: RichContent
    private let measuredSize: NSSize?
    private let baselineOffset: CGFloat?

    public init(content: RichContent, size: NSSize?, baselineOffset: CGFloat? = nil) {
        self.content = content
        measuredSize = size
        self.baselineOffset = baselineOffset
        super.init(data: nil, ofType: nil)
        attachmentCell = MarkdownRichAttachmentCell()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func prepare(width: CGFloat) {
        guard let cell = attachmentCell as? MarkdownRichAttachmentCell else { return }
        let available = max(1, width)
        if content.isInline {
            let size = measuredSize ?? NSSize(width: 80, height: 24)
            let scale = min(1, available / max(1, size.width))
            cell.size = NSSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
            cell.baseline = (baselineOffset ?? -3) * scale
        } else {
            let size = measuredSize ?? NSSize(width: available, height: content.kind == .math ? 64 : 180)
            cell.size = NSSize(width: available, height: max(1, size.height * available / max(1, size.width)))
        }
    }
}

@MainActor
private final class MarkdownRichAttachmentCell: NSTextAttachmentCell {
    var size = NSSize(width: 1, height: 1)
    var baseline: CGFloat = -3
    override func cellSize() -> NSSize { MainActor.assumeIsolated { size } }
    override func draw(withFrame cellFrame: NSRect, in controlView: NSView?) {}
    override func cellBaselineOffset() -> NSPoint { MainActor.assumeIsolated { NSPoint(x: 0, y: baseline) } }
}

extension NSAttributedString.Key {
    public static let markdownRichContent = NSAttributedString.Key("MarkdownRichContent")
}

@MainActor
extension NSAttributedString {
    func markdownCopyText(in range: NSRange) -> String {
        let copy = NSMutableAttributedString(attributedString: attributedSubstring(from: range))
        var replacements: [(NSRange, String)] = []
        copy.enumerateAttribute(.markdownRichContent, in: NSRange(location: 0, length: copy.length)) { value, range, _ in
            if let rich = value as? MarkdownRichAttachment { replacements.append((range, rich.content.source)) }
        }
        copy.enumerateAttribute(.markdownInlineMedia, in: NSRange(location: 0, length: copy.length)) { value, range, _ in
            if let media = value as? MarkdownInlineMediaAttachment {
                let attachment = media.attachment
                let name = attachment.name.replacingOccurrences(of: "]", with: "\\]")
                replacements.append((range, "\(attachment.kind == .image ? "!" : "")[\(name)](\(attachment.source))"))
            }
        }
        copy.enumerateAttribute(.markdownCellFormula, in: NSRange(location: 0, length: copy.length)) { value, range, _ in
            if let source = value as? String { replacements.append((range, source)) }
        }
        copy.enumerateAttribute(.markdownAdornment, in: NSRange(location: 0, length: copy.length)) { value, range, _ in
            if value as? Bool == true { replacements.append((range, "")) }
        }
        for (range, source) in replacements.sorted(by: { $0.0.location > $1.0.location }) { copy.replaceCharacters(in: range, with: source) }
        return copy.string.replacingOccurrences(of: "\u{2028}", with: "\n")
    }
}
