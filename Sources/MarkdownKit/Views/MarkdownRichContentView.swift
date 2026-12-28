import AppKit
import CodeKit
import ContentKit
import Hugeicons
import ThemeKit
import UniformTypeIdentifiers

@MainActor
public final class MarkdownRichContentView: NSView {
    private let imageView = NSImageView()
    private let statusLabel = NSTextField(labelWithString: "")
    private let sourceView = NSTextView()
    private let sourceScroll = MarkdownRichSourceScrollView()
    private let toolbar = MarkdownRichToolbarView()
    private let modeGroup = MarkdownRichModeGroupView()
    private var previewButton: MarkdownRichSegmentButton { modeGroup.previewButton }
    private var sourceButton: MarkdownRichSegmentButton { modeGroup.sourceButton }
    private let loadingView = MarkdownHTMLLoadingView()
    private let sourceHighlighter = CodeHighlighter(fontSize: 12)
    private let copyButton = MarkdownActionButton(frame: .zero)
    private let downloadButton = MarkdownActionButton(frame: .zero)
    private let openButton = MarkdownActionButton(frame: .zero)
    private let languageTag = MarkdownRichLanguageTag()
    private let renderer: MarkdownRichContentRenderer
    private var content: RichContent?
    private var task: Task<Void, Never>?
    private var scheduledRenderTask: Task<Void, Never>?
    private var sizingTask: Task<Void, Never>?
    private var renderContent: (@MainActor (RichContent, CGFloat, NSAppearance) async throws -> MarkdownRenderedRichContent)?
    private var htmlState = MarkdownHTMLPreviewState()
    private var isStreaming = false
    private var renderedContent: RichContent?
    private var failedContent: RichContent?
    private var fileExporter = MarkdownFileExporter()
    private var revision: UInt64 = 0
    private var renderWidth: CGFloat = 0
    private var isDark = false
    private var renderedSize: NSSize?
    private var renderedBaselineOffset: CGFloat?
    private var onHeightChanged: (() -> Void)?
    private var onOpen: (() -> Void)?
    private var onCopy: ((String) -> Void)?
    private lazy var hover = MarkdownHoverTracker(view: self) { [weak self] _, _ in
        self?.updateToolbarVisibility()
    }
    private var isHovered: Bool { hover.isHovered }
    private var isToolbarFocused = false
    private(set) var isShowingSource = false
    var isLoadingPreview: Bool { content.map(isDocumentPreview) == true && htmlState.isLoadingPreview }

    public override var isFlipped: Bool { true }

    public init(frame frameRect: NSRect = .zero, renderer: MarkdownRichContentRenderer = MarkdownRichContentRenderer()) {
        self.renderer = renderer
        super.init(frame: frameRect)
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.imageAlignment = .alignTop
        statusLabel.font = MarkdownFont.body(ofSize: 12)
        statusLabel.textColor = MarkdownStyle.descriptionText
        statusLabel.lineBreakMode = .byTruncatingTail
        sourceView.isEditable = false
        sourceView.isSelectable = true
        sourceView.isRichText = false
        sourceView.drawsBackground = false
        sourceView.selectedTextAttributes = [.backgroundColor: MarkdownStyle.selectionBackground]
        sourceView.textContainerInset = NSSize(width: 16, height: 16)
        sourceView.textContainer?.lineFragmentPadding = 0
        sourceView.textContainer?.widthTracksTextView = false
        sourceView.isHorizontallyResizable = true
        sourceView.isVerticallyResizable = true
        sourceScroll.documentView = sourceView
        sourceScroll.drawsBackground = false
        sourceScroll.hasVerticalScroller = true
        sourceScroll.hasHorizontalScroller = true
        sourceScroll.autohidesScrollers = true
        sourceScroll.scrollerStyle = .overlay
        sourceScroll.borderType = .noBorder
        sourceScroll.isHidden = true
        previewButton.title = "Preview"
        previewButton.target = self
        previewButton.action = #selector(showPreview)
        sourceButton.title = "Source"
        sourceButton.target = self
        sourceButton.action = #selector(showSource)
        configureAction(copyButton, icon: .copy01, title: "Copy", action: #selector(copySource))
        configureAction(downloadButton, icon: .download04, title: "Download HTML", action: #selector(download))
        configureAction(openButton, icon: .arrowExpand01, title: "Open full preview", action: #selector(open))
        toolbar.addSubview(modeGroup)
        for button in [copyButton, downloadButton, openButton] { toolbar.addSubview(button) }
        for child in [imageView, sourceScroll, statusLabel, loadingView, toolbar, languageTag] { addSubview(child) }
        loadingView.setLoading(false)
        copyButton.onCopyFeedbackChanged = { [weak self] _ in self?.updateToolbarVisibility() }
        toolbar.alphaValue = 0
        languageTag.alphaValue = 0
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    convenience init(renderContent: @escaping @MainActor (RichContent, CGFloat, NSAppearance) async throws -> MarkdownRenderedRichContent) {
        self.init()
        self.renderContent = renderContent
    }

    convenience init(fileExporter: MarkdownFileExporter,
                     renderContent: @escaping @MainActor (RichContent, CGFloat, NSAppearance) async throws -> MarkdownRenderedRichContent) {
        self.init(renderContent: renderContent)
        self.fileExporter = fileExporter
    }

    public func configure(content: RichContent, width: CGFloat, appearance: NSAppearance, isStreaming: Bool = false,
                          onHeightChanged: @escaping () -> Void, onOpen: @escaping () -> Void = {}, onCopy: ((String) -> Void)? = nil) {
        self.onHeightChanged = onHeightChanged
        self.onOpen = onOpen
        self.onCopy = onCopy
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        guard self.content != content || abs(renderWidth - width) > 1 || isDark != dark || self.isStreaming != isStreaming else { return }
        let sameIdentity = self.content?.id == content.id
        let sameSource = self.content?.source == content.source
        let selection = sourceView.selectedRange()
        let selectedText = selection.length > 0 && NSMaxRange(selection) <= sourceView.string.utf16.count
            ? (sourceView.string as NSString).substring(with: selection) : nil
        let geometryChanged = abs(renderWidth - width) > 1 || isDark != dark
        let streamingStarted = isStreaming && !self.isStreaming
        if !sameIdentity {
            reset(cancelInteraction: true)
            htmlState = MarkdownHTMLPreviewState()
            modeGroup.resetSelection()
        } else if !sameSource || self.content?.htmlPresentation != content.htmlPresentation {
            failedContent = nil
            sourceScroll.toolTip = nil
            fileExporter.cancel()
            copyButton.resetCopyFeedback()
        }
        if streamingStarted {
            cancelRendering()
            imageView.image = nil
            renderedSize = nil
            renderedBaselineOffset = nil
            renderedContent = nil
        }
        self.content = content
        renderWidth = width
        isDark = dark
        self.isStreaming = isStreaming
        let html = isHTML(content)
        let document = isDocumentPreview(content)
        let fragment = html && !document
        if document { htmlState.update(source: content.source, isStreaming: isStreaming) }
        isShowingSource = (document && htmlState.effectiveMode == .source) || failedContent == content
        toolbar.isHidden = content.isInline || content.kind == .math || fragment
        toolbar.hasPanel = document
        layer?.cornerRadius = fragment ? 0 : 8
        modeGroup.isHidden = !document || htmlState.isFragment
        previewButton.isHidden = modeGroup.isHidden
        sourceButton.isHidden = modeGroup.isHidden
        downloadButton.isHidden = !html && content.kind != .mermaid
        downloadButton.title = content.kind == .mermaid ? "Download diagram" : "Download HTML"
        downloadButton.toolTip = downloadButton.title
        downloadButton.setAccessibilityLabel(downloadButton.title)
        openButton.isHidden = !html && content.kind != .mermaid
        languageTag.isHidden = content.kind != .mermaid || content.isInline
        languageTag.title = content.language ?? "mermaid"
        sourceView.setAccessibilityLabel("Source")
        sourceView.setAccessibilityIdentifier("markdown.rich.source.\(content.id)")
        copyButton.setAccessibilityIdentifier("markdown.rich.copy.\(content.id)")
        downloadButton.setAccessibilityIdentifier("markdown.rich.download.\(content.id)")
        openButton.setAccessibilityIdentifier("markdown.rich.open.\(content.id)")
        previewButton.setAccessibilityIdentifier("markdown.rich.preview.\(content.id)")
        sourceButton.setAccessibilityIdentifier("markdown.rich.mode.source.\(content.id)")
        renderSource()
        if sameIdentity, let selectedText, NSMaxRange(selection) <= sourceView.string.utf16.count,
           (sourceView.string as NSString).substring(with: selection) == selectedText { sourceView.setSelectedRange(selection) }
        updateMode()
        updateAppearance()
        statusLabel.stringValue = "Preparing preview…"
        statusLabel.isHidden = isShowingSource || isLoadingPreview || imageView.image != nil
        setAccessibilityLabel(content.title ?? content.source)
        if document && (!htmlState.isStable || htmlState.isFragment) {
            cancelRendering()
        } else {
            scheduleRender(appearance: appearance, force: geometryChanged)
        }
        needsLayout = true
        updateToolbarVisibility()
        if document && isShowingSource {
            // Source-only fragments have no renderer completion to report their
            // natural height. Defer the report until the parent's text-storage
            // enumeration has finished, just as a preview render would.
            sizingTask?.cancel()
            let expectedRevision = revision
            sizingTask = Task { [weak self] in
                await Task.yield()
                guard let self, !Task.isCancelled, revision == expectedRevision else { return }
                self.onHeightChanged?()
            }
        }
    }

    private func scheduleRender(appearance: NSAppearance, force: Bool = false) {
        guard let content, failedContent != content else { return }
        if !force, renderedContent == content { return }
        let document = isDocumentPreview(content)
        let delay = document && !force ? htmlState.commitDelay(at: ProcessInfo.processInfo.systemUptime) : 0
        if delay > 0 {
            guard scheduledRenderTask == nil else { return }
            scheduledRenderTask = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(delay)) } catch { return }
                guard let self, !Task.isCancelled else { return }
                scheduledRenderTask = nil
                guard let latest = self.content, isDocumentPreview(latest), htmlState.isStable, !htmlState.isFragment else { return }
                performRender(appearance: effectiveAppearance)
            }
            return
        }
        scheduledRenderTask?.cancel()
        scheduledRenderTask = nil
        performRender(appearance: appearance)
    }

    private func performRender(appearance: NSAppearance) {
        guard let content else { return }
        revision &+= 1
        task?.cancel()
        if isDocumentPreview(content) { htmlState.didCommit(at: ProcessInfo.processInfo.systemUptime) }
        let width = renderWidth
        let requestRevision = revision
        task = Task { [weak self] in
            do {
                guard let self else { return }
                let result: MarkdownRenderedRichContent
                if let renderContent { result = try await renderContent(content, width, appearance) }
                else { result = try await renderer.render(content, width: width, appearance: appearance) }
                guard revision == requestRevision, !Task.isCancelled else { return }
                renderedContent = content
                renderedSize = result.size
                renderedBaselineOffset = result.baselineOffset
                imageView.image = result.image
                statusLabel.isHidden = true
                needsLayout = true
                self.onHeightChanged?()
            } catch {
                guard let self, revision == requestRevision, !Task.isCancelled else { return }
                if isDocumentPreview(content) {
                    htmlState.select(.source)
                    isShowingSource = true
                    updateMode()
                    updateAppearance()
                    statusLabel.isHidden = true
                } else {
                    failedContent = content
                    renderedContent = nil
                    isShowingSource = true
                    imageView.image = nil
                    renderedSize = nil
                    renderedBaselineOffset = nil
                    sourceScroll.toolTip = "Preview unavailable"
                    updateMode()
                    updateAppearance()
                    statusLabel.isHidden = true
                }
                needsLayout = true
                self.onHeightChanged?()
            }
        }
    }

    public func measuredSize(width: CGFloat) -> NSSize {
        guard let content else { return .zero }
        let available = max(1, width)
        if isLoadingPreview { return NSSize(width: available, height: 400) }
        if isShowingSource { return NSSize(width: available, height: sourceSize(width: available).height) }
        guard let size = renderedSize else { return Self.size(for: content, width: width) }
        let scale = min(1, available / max(1, size.width))
        let height = content.kind == .mermaid ? min(512, size.height * scale) : size.height * scale
        return NSSize(width: content.isInline ? min(available, size.width) : available,
                      height: isDocumentPreview(content) ? max(400, height) : height)
    }

    public func baselineOffset(width: CGFloat) -> CGFloat? {
        guard let renderedBaselineOffset, let size = renderedSize, content?.isInline == true else { return nil }
        return renderedBaselineOffset * min(1, max(1, width) / max(1, size.width))
    }

    public func measuredHeight(width: CGFloat) -> CGFloat { measuredSize(width: width).height }

    public static func size(for content: RichContent, width: CGFloat) -> NSSize {
        if content.isInline { return NSSize(width: min(240, max(1, width)), height: 28) }
        let height: CGFloat
        switch content.kind {
        case .math: height = 60
        case .mermaid: height = 220
        case .html, .artifact: height = content.htmlPresentation == .fragment ? 32 : 400
        }
        return NSSize(width: max(1, width), height: height)
    }

    public static func height(for content: RichContent, width: CGFloat) -> CGFloat { size(for: content, width: width).height }

    public func invalidate() { reset(cancelInteraction: true) }

    private func reset(cancelInteraction: Bool) {
        cancelRendering()
        sizingTask?.cancel()
        sizingTask = nil
        if cancelInteraction {
            fileExporter.cancel()
            copyButton.resetCopyFeedback()
            isToolbarFocused = false
            if let responder = window?.firstResponder as? NSView,
               responder === self || responder.isDescendant(of: self) { window?.makeFirstResponder(nil) }
            sourceView.string = ""
        }
        content = nil
        renderedSize = nil
        renderedBaselineOffset = nil
        renderedContent = nil
        failedContent = nil
        sourceScroll.toolTip = nil
        isStreaming = false
        imageView.image = nil
        toolbar.isHidden = true
        languageTag.isHidden = true
        sourceScroll.isHidden = true
        statusLabel.isHidden = true
        loadingView.setLoading(false)
    }

    private func cancelRendering() {
        revision &+= 1
        task?.cancel()
        task = nil
        scheduledRenderTask?.cancel()
        scheduledRenderTask = nil
    }

    public func copyDidComplete(text: String) {
        guard text == content?.source.trimmingCharacters(in: .whitespacesAndNewlines) else { return }
        copyButton.showCopied()
    }

    public func openPreview() {
        guard let content, isHTML(content) || content.kind == .mermaid else { return }
        renderer.openPreview(content, appearance: effectiveAppearance)
        onOpen?()
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateAppearance()
        guard let content, let onHeightChanged else { return }
        configure(content: content, width: renderWidth, appearance: effectiveAppearance, isStreaming: isStreaming, onHeightChanged: onHeightChanged, onOpen: onOpen ?? {}, onCopy: onCopy)
    }

    public override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow == nil { fileExporter.cancel() }
        super.viewWillMove(toWindow: newWindow)
    }

    public override func layout() {
        super.layout()
        imageView.frame = bounds
        sourceScroll.frame = bounds
        loadingView.frame = bounds
        let sourceSize = sourceSize(width: bounds.width)
        let padding: CGFloat = isLoadingPreview ? 0 : 32
        sourceView.textContainer?.containerSize = NSSize(width: max(1, sourceSize.width - padding), height: .greatestFiniteMagnitude)
        sourceView.frame = NSRect(origin: .zero, size: sourceSize)
        if isLoadingPreview {
            sourceScroll.contentView.scroll(to: NSPoint(x: 0, y: max(0, sourceSize.height - sourceScroll.contentSize.height)))
        }
        statusLabel.frame = NSRect(x: 16, y: 12, width: max(1, bounds.width - 32), height: max(16, bounds.height - 24))
        let buttons = [copyButton, downloadButton, openButton].filter { !$0.isHidden }
        let panel = toolbar.hasPanel
        var x: CGFloat = panel ? 4 : 0
        let groupSize = modeGroup.measuredSize
        let height: CGFloat = panel && !modeGroup.isHidden ? groupSize.height : 24
        if !modeGroup.isHidden {
            modeGroup.frame = NSRect(x: x, y: 4, width: groupSize.width, height: groupSize.height)
            x += groupSize.width + 4
        }
        for button in buttons {
            button.frame = NSRect(x: x, y: panel ? 4 + (height - 24) / 2 : 0, width: 24, height: 24)
            x += 28
        }
        let toolbarWidth = max(0, x - (buttons.isEmpty ? 0 : 4) + (panel ? 4 : 0))
        toolbar.frame = NSRect(x: bounds.width - toolbarWidth - 8, y: 8, width: toolbarWidth, height: panel ? height + 8 : 24)
        let tagWidth = ceil((languageTag.title as NSString).size(withAttributes: [.font: MarkdownFont.code(ofSize: 12)]).width) + 14
        let tagHeight = ThemeTypography.scaled(16) + 6
        languageTag.frame = NSRect(x: max(0, bounds.width - tagWidth - 8), y: max(0, bounds.height - tagHeight - 8), width: min(tagWidth, bounds.width), height: tagHeight)
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        hover.updateTrackingArea()
    }

    public override func mouseEntered(with _: NSEvent) { hover.mouseEntered() }
    public override func mouseExited(with _: NSEvent) { hover.mouseExited() }

    private func configureAction(_ button: MarkdownActionButton, icon: Hugeicon, title: String, action: Selector) {
        button.image = .hugeiconTemplate(icon, size: 14)
        button.imagePosition = .imageOnly
        button.title = title
        button.setAccessibilityLabel(title)
        button.toolTip = title
        button.target = self
        button.action = action
        button.onFocusChanged = { [weak self] focused in
            self?.isToolbarFocused = focused
            self?.updateToolbarVisibility()
        }
    }

    private func isHTML(_ content: RichContent) -> Bool { content.kind == .html || content.kind == .artifact }
    private func isDocumentPreview(_ content: RichContent) -> Bool { isHTML(content) && content.htmlPresentation == .document }
    private func renderSource() {
        guard let content else { return }
        let body = NSMutableAttributedString(attributedString: sourceHighlighter.attributedString(code: content.source.trimmingCharacters(in: .whitespacesAndNewlines), language: content.language ?? (isHTML(content) ? "html" : content.kind == .math ? "latex" : "mermaid")))
        let paragraph = NSMutableParagraphStyle()
        paragraph.minimumLineHeight = ThemeTypography.scaled(12 * 1.6)
        paragraph.maximumLineHeight = paragraph.minimumLineHeight
        paragraph.paragraphSpacing = 4
        paragraph.lineBreakMode = .byClipping
        paragraph.tabStops = []
        paragraph.defaultTabInterval = (" " as NSString).size(withAttributes: [.font: MarkdownFont.code(ofSize: 12)]).width * 8
        body.addAttributes([.paragraphStyle: paragraph, .ligature: 0, .kern: 0], range: NSRange(location: 0, length: body.length))
        if body.length > 0 {
            let final = (body.string as NSString).paragraphRange(for: NSRange(location: body.length - 1, length: 0))
            let lastStyle = paragraph.mutableCopy() as! NSMutableParagraphStyle
            lastStyle.paragraphSpacing = 0
            body.addAttribute(.paragraphStyle, value: lastStyle, range: final)
        }
        sourceView.textStorage?.setAttributedString(body)
    }

    private func sourceSize(width: CGFloat) -> NSSize {
        let lines = sourceView.string.components(separatedBy: "\n")
        let font = MarkdownFont.code(ofSize: 12)
        let widest = lines.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let padding: CGFloat = isLoadingPreview ? 0 : 32
        let height = CGFloat(lines.count) * 12 * 1.6 + CGFloat(max(0, lines.count - 1)) * 4 + padding
        return NSSize(width: max(1, max(width, ceil(widest) + padding)), height: height)
    }

    private func updateMode(animated: Bool = false) {
        let loading = isLoadingPreview
        sourceScroll.isHidden = !isShowingSource && !loading
        sourceScroll.blocksInteraction = loading
        sourceScroll.alphaValue = loading ? 0.45 : 1
        sourceScroll.hasVerticalScroller = !loading
        sourceScroll.hasHorizontalScroller = !loading
        sourceView.isSelectable = !loading
        sourceView.setAccessibilityElement(!loading)
        sourceView.textContainerInset = loading ? .zero : NSSize(width: 16, height: 16)
        imageView.isHidden = isShowingSource || loading
        loadingView.setLoading(loading)
        modeGroup.select(source: isShowingSource, animated: animated)
        for button in [previewButton, sourceButton] {
            button.onFocusChanged = { [weak self] focused in
                self?.isToolbarFocused = focused
                self?.updateToolbarVisibility()
            }
            button.onMove = { [weak self] source in
                guard let self else { return }
                changeMode(source: source)
                window?.makeFirstResponder(source ? sourceButton : previewButton)
            }
        }
    }

    private func updateToolbarVisibility() {
        MarkdownVisibility.setVisible(isHovered || isToolbarFocused || copyButton.isShowingCopyFeedback, for: toolbar)
        MarkdownVisibility.setVisible(isHovered, for: languageTag, duration: 0.1)
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            let background: NSColor?
            if content?.kind == .math { background = nil }
            else if isLoadingPreview { background = MarkdownStyle.surface.blended(withFraction: 0.03, of: MarkdownStyle.text) }
            else if isShowingSource { background = MarkdownStyle.codeBackground }
            else if let content, isHTML(content), content.htmlPresentation == .fragment { background = nil }
            else { background = content.map(isHTML) == true ? .inkWhite : MarkdownStyle.codeBackground }
            layer?.backgroundColor = background?.usingColorSpace(.sRGB)?.cgColor
        }
        toolbar.needsDisplay = true
        modeGroup.needsDisplay = true
        languageTag.needsDisplay = true
    }

    @objc private func showPreview() { changeMode(source: false) }
    @objc private func showSource() { changeMode(source: true) }
    private func changeMode(source: Bool) {
        guard let content, isDocumentPreview(content), !htmlState.isFragment, isShowingSource != source else { return }
        htmlState.select(source ? .source : .preview)
        isShowingSource = source
        sourceView.setSelectedRange(NSRange(location: 0, length: 0))
        updateMode(animated: true)
        updateAppearance()
        statusLabel.isHidden = source || isLoadingPreview || imageView.image != nil
        if !source && htmlState.isStable { scheduleRender(appearance: effectiveAppearance) }
        needsLayout = true
        onHeightChanged?()
    }

    @objc private func copySource() {
        guard let content else { return }
        let source = content.source.trimmingCharacters(in: .whitespacesAndNewlines)
        if let onCopy { onCopy(source); return }
        NSPasteboard.general.clearContents()
        if NSPasteboard.general.setString(source, forType: .string) { copyDidComplete(text: source) }
    }

    @objc private func download() {
        guard let content else { return }
        if content.kind == .mermaid {
            MarkdownPopups.presenter?.toggleMenu(diagramExportItems(), under: downloadButton)
            return
        }
        guard isHTML(content) else { return }
        let filename = ContentExport.filename(title: content.title, fallback: "preview", extension: "html")
        fileExporter.save(data: Data(content.source.trimmingCharacters(in: .whitespacesAndNewlines).utf8),
                          filename: filename, contentType: .html, window: window, onError: { [weak self] in self?.showExportError($0) })
    }

    func diagramExportItems() -> [MarkdownMenuItem] {
        DiagramExportFormat.allCases.map { format in
            MarkdownMenuItem(id: "markdown.rich.export.\(format.rawValue)", title: format.rawValue.uppercased()) { [weak self] in
                self?.exportDiagram(format)
            }
        }
    }

    private func exportDiagram(_ format: DiagramExportFormat) {
        guard let content, content.kind == .mermaid else { return }
        let filename = ContentExport.filename(title: content.title, fallback: "diagram", extension: format.rawValue)
        let width = renderWidth
        let appearance = effectiveAppearance
        fileExporter.save(filename: filename, contentType: format.contentType, window: window, provideData: { [renderer] in
            try await renderer.exportDiagram(content, format: format, width: width, appearance: appearance)
        }, onError: { [weak self] in self?.showExportError($0) })
    }

    private func showExportError(_ error: Error) {
        let title = content?.kind == .mermaid ? "Could not save the diagram" : "Could not save the page"
        MarkdownPopups.presenter?.showFailure(title, error: error, beside: downloadButton)
    }

    @objc private func open() { openPreview() }
}

@MainActor
private final class MarkdownRichToolbarView: NSView {
    private let backdrop = NSVisualEffectView()
    var hasPanel = false { didSet { backdrop.isHidden = !hasPanel; needsDisplay = true } }
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        backdrop.material = .popover
        backdrop.blendingMode = .withinWindow
        backdrop.state = .active
        backdrop.wantsLayer = true
        backdrop.layer?.cornerRadius = 12
        backdrop.layer?.masksToBounds = true
        backdrop.setAccessibilityElement(false)
        backdrop.isHidden = true
        addSubview(backdrop)
        setAccessibilityElement(false)
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override var isFlipped: Bool { true }
    override func layout() { super.layout(); backdrop.frame = bounds }
    override func draw(_: NSRect) {
        guard hasPanel else { return }
        let path = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 12, yRadius: 12)
        MarkdownStyle.surface.setFill()
        path.fill()
        MarkdownStyle.border.setStroke()
        path.lineWidth = 1
        path.stroke()
    }
    override func hitTest(_ point: NSPoint) -> NSView? {
        guard alphaValue > 0.01 else { return nil }
        return super.hitTest(point)
    }
}

@MainActor
private final class MarkdownRichSourceScrollView: NSScrollView {
    var blocksInteraction = false
    override func hitTest(_ point: NSPoint) -> NSView? {
        blocksInteraction ? nil : super.hitTest(point)
    }
}

@MainActor
private final class MarkdownRichLanguageTag: NSView {
    var title = "" { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func draw(_: NSRect) {
        MarkdownStyle.inlineCodeBorder.setFill()
        NSBezierPath(roundedRect: bounds, xRadius: 3, yRadius: 3).fill()
        (title as NSString).draw(in: NSRect(x: 7, y: 3, width: max(0, bounds.width - 14), height: max(0, bounds.height - 6)), withAttributes: [.font: MarkdownFont.code(ofSize: 12), .foregroundColor: MarkdownStyle.secondaryText])
    }
    override func hitTest(_: NSPoint) -> NSView? { nil }
}
