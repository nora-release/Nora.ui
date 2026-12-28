import AppKit
import ContentKit

@MainActor
public final class MarkdownInlineMediaAttachment: NSTextAttachment {
    /// The room over and under a file's button in a line.
    static let fileMargin: CGFloat = 4
    public let attachment: MediaAttachment
    private let measuredSize: NSSize?

    public init(attachment: MediaAttachment, size: NSSize?) {
        self.attachment = attachment
        measuredSize = size
        super.init(data: nil, ofType: nil)
        attachmentCell = MarkdownInlineMediaAttachmentCell()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public func prepare(width: CGFloat) {
        guard let cell = attachmentCell as? MarkdownInlineMediaAttachmentCell else { return }
        let available = max(1, width)
        if attachment.kind == .file {
            cell.size = NSSize(width: min(available, MarkdownAttachmentButton.preferredWidth(for: attachment.name)), height: MarkdownAttachmentButton.logicalHeight + Self.fileMargin * 2)
            return
        }
        let size = measuredSize ?? MarkdownMediaView.size(for: attachment, width: available)
        let scale = min(1, available / max(1, size.width))
        cell.size = NSSize(width: max(1, size.width * scale), height: max(1, size.height * scale))
    }
}

@MainActor
private final class MarkdownInlineMediaAttachmentCell: NSTextAttachmentCell {
    var size = NSSize(width: 1, height: 1)
    override func cellSize() -> NSSize { MainActor.assumeIsolated { size } }
    override func draw(withFrame cellFrame: NSRect, in controlView: NSView?) {}
    override func cellBaselineOffset() -> NSPoint { .zero }
}

extension NSAttributedString.Key {
    public static let markdownInlineMedia = NSAttributedString.Key("MarkdownInlineMedia")
}
