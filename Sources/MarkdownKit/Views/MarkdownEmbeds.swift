import AppKit
import ContentKit

/// The views a Markdown body shows in its text: formulas, diagrams and pages, and the images,
/// sound, films and files a reply names. A body keeps a place for each; this makes the views, puts
/// each in its place as the text is laid out, and tells the owner once a view knows its size.
@MainActor
public final class MarkdownEmbeds: NSObject {
    public var urlProvider: MediaURLProvider?
    public var imageAction: ImageAction?
    public var renderer = MarkdownRichContentRenderer()
    public var mediaCornerRadius: CGFloat = 8
    /// A view found its size, which the body's text has to be made again with.
    public var onSizeChanged: ((_ id: String, _ size: NSSize, _ baselineOffset: CGFloat?) -> Void)?
    /// Opens a file, film or sound; a picture opens in the viewer.
    public var onOpen: ((MediaAttachment) -> Void)?
    /// Opens the link around a picture; without it such a picture opens in the viewer too.
    public var onOpenLink: ((URL) -> Void)?
    public var onAnnotate: ((MediaAttachment, URL) -> Void)?
    public var onRetryGeneration: ((_ callID: String) -> Void)?
    public var onCopy: ((String) -> Void)?

    private weak var body: MarkdownBodyView?
    private var isStreaming = false
    private var rich: [String: MarkdownRichContentView] = [:]
    private var media: [String: MarkdownMediaView] = [:]
    private var files: [String: MarkdownAttachmentButton] = [:]
    private var attachments: [MediaAttachment] = []

    public func configure(richContents: [RichContent], attachments: [MediaAttachment], in body: MarkdownBodyView, isStreaming: Bool) {
        self.body = body
        self.isStreaming = isStreaming
        self.attachments = attachments
        configureMedia(attachments.filter { $0.kind != .file }, in: body)
        configureFiles(attachments.filter { $0.kind == .file }, in: body)
        let ids = Set(richContents.map(\.id))
        for id in Array(rich.keys) where !ids.contains(id) { rich.removeValue(forKey: id).map(remove) }
        for content in richContents {
            let view = rich[content.id] ?? MarkdownRichContentView(renderer: renderer)
            rich[content.id] = view
            if view.superview !== body { body.addSubview(view) }
        }
        body.attachmentViewProvider = { [weak self] attachment in
            guard let self else { return nil }
            if let marker = attachment as? MarkdownRichAttachment { return rich[marker.content.id] }
            guard let marker = attachment as? MarkdownInlineMediaAttachment else { return nil }
            return media[marker.attachment.id] ?? files[marker.attachment.id]
        }
    }

    private func configureMedia(_ shown: [MediaAttachment], in body: MarkdownBodyView) {
        let ids = Set(shown.map(\.id))
        for id in Array(media.keys) where !ids.contains(id) { media.removeValue(forKey: id).map(remove) }
        for attachment in shown {
            let view = media[attachment.id] ?? MarkdownMediaView()
            media[attachment.id] = view
            view.cornerRadius = mediaCornerRadius
            if view.superview !== body { body.addSubview(view) }
            view.onOpenLink = onOpenLink == nil ? nil : { [weak self] in self?.onOpenLink?($0) }
            view.configure(attachment: attachment, urlProvider: urlProvider ?? Self.localURL, onHeightChanged: { [weak self, weak view] in
                guard let self, let view, view.bounds.width > 0 else { return }
                onSizeChanged?(attachment.id, view.measuredSize(width: self.body?.bounds.width ?? view.bounds.width), nil)
            }, onOpen: { [weak self, weak view] in
                if view?.openPicture() != true { self?.onOpen?(attachment) }
            })
            view.imageAction = imageAction
            view.onAnnotate = { [weak self] attachment, url in self?.onAnnotate?(attachment, url) }
            view.onRetryGeneration = { [weak self] callID in self?.onRetryGeneration?(callID) }
        }
    }

    private func configureFiles(_ shown: [MediaAttachment], in body: MarkdownBodyView) {
        let ids = Set(shown.map(\.id))
        for id in Array(files.keys) where !ids.contains(id) { files.removeValue(forKey: id)?.removeFromSuperview() }
        for attachment in shown {
            let button = files[attachment.id] ?? MarkdownAttachmentButton(frame: .zero)
            files[attachment.id] = button
            button.configure(attachment: attachment)
            button.identifier = NSUserInterfaceItemIdentifier(attachment.id)
            button.target = self
            button.action = #selector(openFile(_:))
            if button.superview !== body { body.addSubview(button) }
        }
    }

    /// Puts each view where the body's text keeps its place; call it whenever the text is laid out.
    public func layout() {
        // Without a width there is no place yet, nor a height a picture could tell.
        guard let body, body.bounds.width > 0, let storage = body.textStorage else { return }
        let all = NSRange(location: 0, length: storage.length)
        storage.enumerateAttribute(.markdownRichContent, in: all) { value, range, _ in
            guard let marker = value as? MarkdownRichAttachment else { return }
            layoutRich(marker, at: range, in: body)
        }
        storage.enumerateAttribute(.markdownInlineMedia, in: all) { value, range, _ in
            guard let marker = value as? MarkdownInlineMediaAttachment else { return }
            layoutMedia(marker, at: range, in: body)
        }
    }

    private func layoutRich(_ marker: MarkdownRichAttachment, at range: NSRange, in body: MarkdownBodyView) {
        let content = marker.content
        guard let view = rich[content.id] else { return }
        let width = max(1, body.bounds.width)
        marker.prepare(width: width)
        guard let cell = marker.attachmentCell, var frame = content.isInline
            ? body.frameForInlineView(at: range, size: cell.cellSize(), baselineOffset: cell.cellBaselineOffset().y)
            : body.frameForCharacterRange(range) else { return }
        frame.size = cell.cellSize()
        view.frame = view.superview?.convert(frame, from: body) ?? frame
        view.configure(content: content, width: content.isInline ? width : frame.width, appearance: body.effectiveAppearance, isStreaming: isStreaming, onHeightChanged: { [weak self, weak view] in
            guard let self, let view else { return }
            let width = content.isInline ? max(1, self.body?.bounds.width ?? 1) : view.bounds.width
            onSizeChanged?(content.id, view.measuredSize(width: width), view.baselineOffset(width: width))
        }, onOpen: {}, onCopy: { [weak self] source in self?.onCopy?(source) })
    }

    private func layoutMedia(_ marker: MarkdownInlineMediaAttachment, at range: NSRange, in body: MarkdownBodyView) {
        let width = max(1, body.bounds.width)
        marker.prepare(width: width)
        guard var frame = body.frameForCharacterRange(range) else { return }
        frame.size = marker.attachmentCell?.cellSize() ?? frame.size
        if let view = media[marker.attachment.id] {
            view.frame = view.superview?.convert(frame, from: body) ?? frame
            onSizeChanged?(marker.attachment.id, view.measuredSize(width: width), nil)
        } else if let button = files[marker.attachment.id] {
            let frame = frame.insetBy(dx: 0, dy: MarkdownInlineMediaAttachment.fileMargin)
            button.frame = button.superview?.convert(frame, from: body) ?? frame
        }
    }

    /// The view of one of the contents.
    public func view(of id: String) -> NSView? {
        (rich[id] as NSView?) ?? media[id] ?? files[id]
    }

    public func copyDidComplete(text: String) {
        for view in rich.values { view.copyDidComplete(text: text) }
    }

    public func invalidate() {
        for view in rich.values { remove(view) }
        for view in media.values { remove(view) }
        for button in files.values { button.removeFromSuperview() }
        rich.removeAll()
        media.removeAll()
        files.removeAll()
        attachments.removeAll()
    }

    private func remove(_ view: MarkdownRichContentView) {
        view.invalidate()
        view.removeFromSuperview()
    }

    private func remove(_ view: MarkdownMediaView) {
        view.invalidate()
        view.removeFromSuperview()
    }

    @objc private func openFile(_ sender: NSButton) {
        guard let id = sender.identifier?.rawValue, let attachment = attachments.first(where: { $0.id == id }) else { return }
        onOpen?(attachment)
    }

    /// Finds a file on this Mac, for an owner that does not fetch any from elsewhere.
    public static func localURL(_ attachment: MediaAttachment) async throws -> URL {
        if let url = URL(string: attachment.source), url.isFileURL { return url }
        if attachment.source.hasPrefix("/") { return URL(fileURLWithPath: attachment.source) }
        throw CocoaError(.fileReadNoSuchFile)
    }
}
