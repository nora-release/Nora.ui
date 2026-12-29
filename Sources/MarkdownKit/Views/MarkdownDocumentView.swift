import AppKit
import ContentKit
import ThemeKit

/// A Markdown document on its own: give it the source and a width, and it is as tall as its text.
/// The timeline draws its messages with the same renderer, body and embeds.
@MainActor
public final class MarkdownDocumentView: NSView {
    public struct Options: Equatable, Sendable {
        public var typography: MarkdownTypography
        /// The corners of tables, images and films.
        public var cornerRadius: CGFloat
        /// Sets `$…$` and `$$…$$` as formulas.
        public var formulas: Bool
        /// Draws Mermaid fences as diagrams.
        public var diagrams: Bool
        /// Shows ```html fences as pages, each in a sandbox of its own.
        public var pages: Bool
        public var footnotes: Bool
        /// Draws a quote that opens with `[!NOTE]` and the like as GitHub does.
        public var alerts: Bool

        public init(typography: MarkdownTypography = .document, cornerRadius: CGFloat = 8, formulas: Bool = true,
                    diagrams: Bool = true, pages: Bool = false, footnotes: Bool = true,
                    alerts: Bool = false) {
            self.typography = typography
            self.cornerRadius = cornerRadius
            self.formulas = formulas
            self.diagrams = diagrams
            self.pages = pages
            self.footnotes = footnotes
            self.alerts = alerts
        }
    }

    public var onOpenLink: ((URL) -> Void)?
    /// The document is another height than it was, as when a diagram was drawn or code folded.
    public var onHeightChange: (() -> Void)?
    /// Finds where a picture, film or sound is, for an owner that fetches them itself; without it
    /// each is loaded from the address it is written with. Set it before the source.
    public var mediaURLProvider: MediaURLProvider? {
        didSet { embeds.urlProvider = mediaURLProvider ?? Self.url }
    }

    private let body = MarkdownBodyView()
    private let embeds = MarkdownEmbeds()
    private var renderer = MarkdownRenderer(typography: .document, tableFormulas: true)
    private var options = Options()
    private var source = ""
    private var isStreaming = false
    private var blocks: [ContentBlock] = []
    private var text = NSAttributedString()
    private var sizes: [String: MarkdownEmbedSize] = [:]
    private var collapsedCodeBlocks: Set<Int> = []
    private var measured: (width: CGFloat, height: CGFloat)?
    private var isRebuildScheduled = false

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        addSubview(body)
        body.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
        body.onCopyCode = { [weak self] text in self?.copy(text) }
        body.onToggleCode = { [weak self] ordinal in
            self?.collapsedCodeBlocks.formSymmetricDifference([ordinal])
            self?.rebuild()
        }
        body.onLayoutContent = { [weak self] in self?.embeds.layout() }
        embeds.urlProvider = Self.url
        embeds.onCopy = { [weak self] text in self?.copy(text) }
        embeds.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
        embeds.onSizeChanged = { [weak self] id, size, baseline in self?.embed(id, is: .init(size: size, baselineOffset: baseline)) }
        embeds.onOpen = { [weak self] attachment in
            guard let url = Self.location(attachment) else { return }
            self?.onOpenLink?(url)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(typographyChanged), name: ThemeTypography.didChange, object: nil)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override var isFlipped: Bool { true }

    /// - Parameter isStreaming: The source is still being written: text added to it fades in.
    public func configure(source: String, options: Options = .init(), isStreaming: Bool = false) {
        guard source != self.source || options != self.options || isStreaming != self.isStreaming else { return }
        if options.typography != self.options.typography || options.alerts != self.options.alerts || options.formulas != self.options.formulas {
            renderer = MarkdownRenderer(typography: options.typography, alerts: options.alerts, tableFormulas: options.formulas)
            embeds.renderer = MarkdownRichContentRenderer(fontSize: options.typography.fontSize)
            embeds.invalidate()
            sizes.removeAll()
        }
        if !source.hasPrefix(self.source) { collapsedCodeBlocks.removeAll() }
        self.source = source
        self.options = options
        self.isStreaming = isStreaming
        body.cornerRadius = options.cornerRadius
        embeds.mediaCornerRadius = options.cornerRadius
        blocks = RichContent.parse(source: source, idPrefix: "document", math: options.formulas, diagrams: options.diagrams,
                                   pages: options.pages, tableMath: options.formulas, isStreaming: isStreaming)
        if isStreaming, case let .markdown(text) = blocks.last {
            blocks[blocks.count - 1] = .markdown(UnfinishedMarkdown.closed(text))
        }
        rebuild()
    }

    public func height(width: CGFloat) -> CGFloat {
        let width = max(1, width)
        if let measured, abs(measured.width - width) < 0.25 { return measured.height }
        let height = MarkdownBodyView.measuredSize(of: text, width: width).height
        measured = (width, height)
        return height
    }

    public var selectedText: String? { body.selectedText }

    public func invalidate() {
        embeds.invalidate()
        body.reset()
        blocks = []
        source = ""
    }

    public override func layout() {
        super.layout()
        body.frame = bounds
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        appearanceChanged()
    }

    private func appearanceChanged() {
        guard !blocks.isEmpty else { return }
        rebuild()
    }

    /// Embeds keep the fonts they were made with, so they are made again.
    @objc private func typographyChanged() {
        embeds.invalidate()
        sizes.removeAll()
        appearanceChanged()
    }

    private func rebuild() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            text = renderer.body(from: blocks, sizes: sizes, collapsedCodeBlocks: collapsedCodeBlocks, showsFootnotes: options.footnotes)
        }
        measured = nil
        embeds.configure(richContents: blocks.compactMap { if case let .rich(content) = $0 { content } else { nil } },
                         attachments: blocks.compactMap { if case let .attachment(attachment) = $0 { attachment } else { nil } },
                         in: body, isStreaming: isStreaming)
        body.configure(attributedText: text, messageID: "document", conversationID: nil, isStreaming: isStreaming, onHeightChanged: {})
        needsLayout = true
        onHeightChange?()
    }

    /// Views say their size while the text is being laid out, so the text is made again after it.
    private func embed(_ id: String, is size: MarkdownEmbedSize) {
        guard size.size.width.isFinite, size.size.height.isFinite, size.size.width > 0, size.size.height > 0,
              sizes[id]?.isClose(to: size) != true else { return }
        sizes[id] = size
        guard !isRebuildScheduled else { return }
        isRebuildScheduled = true
        Task { [weak self] in
            guard let self else { return }
            isRebuildScheduled = false
            rebuild()
        }
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        guard NSPasteboard.general.setString(text, forType: .string) else { return }
        body.copyDidComplete(text: text)
        embeds.copyDidComplete(text: text)
    }

    private static func location(_ attachment: MediaAttachment) -> URL? {
        if attachment.source.hasPrefix("/") { return URL(fileURLWithPath: attachment.source) }
        return URL(string: attachment.source)
    }

    private static func url(_ attachment: MediaAttachment) async throws -> URL {
        guard let url = location(attachment), let scheme = url.scheme?.lowercased(),
              ["http", "https", "file", "data"].contains(scheme) else { throw CocoaError(.fileReadUnsupportedScheme) }
        return url
    }
}
