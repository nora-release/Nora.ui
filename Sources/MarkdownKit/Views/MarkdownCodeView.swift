import AppKit

@MainActor
final class MarkdownCodeView: NSView {
    var onCopy: ((String) -> Void)?
    var onToggle: ((Int) -> Void)?
    var onOpenLink: ((URL) -> Void)?
    var onSelectionChanged: (() -> Void)?

    let header = MarkdownCodeHeaderView()
    let viewport = MarkdownCodeViewport()
    private let headerBackground = NSView()
    private let bodyBackground = NSView()
    private let separator = NSView()
    private(set) var code: MarkdownEmbeddedCode?
    private(set) var block: MarkdownCodeBlock?
    private lazy var hover = MarkdownHoverTracker(view: self) { [weak self] hovered, _ in
        self?.header.isCodeHovered = hovered
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        clipsToBounds = true
        layer?.cornerRadius = MarkdownTextLayoutManager.codeCornerRadius
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        for view in [headerBackground, bodyBackground, separator] { view.wantsLayer = true }
        for view in [headerBackground, bodyBackground, separator, viewport, header] { addSubview(view) }
        header.onCopy = { [weak self] text in self?.onCopy?(text) }
        header.onToggle = { [weak self] ordinal in self?.onToggle?(ordinal) }
        viewport.textView.onCopyCode = { [weak self] text in self?.onCopy?(text) }
        viewport.textView.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
        viewport.textView.onSelectionChanged = { [weak self] in self?.onSelectionChanged?() }
        setAccessibilityRole(.group)
        setAccessibilityElement(true)
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    static func size(block: MarkdownCodeBlock, code: MarkdownEmbeddedCode?, width: CGFloat) -> NSSize {
        let width = max(1, width)
        guard !block.isCollapsed else { return NSSize(width: width, height: MarkdownTextLayoutManager.codeHeaderHeight) }
        guard let code else { return NSSize(width: width, height: MarkdownTextLayoutManager.codeHeaderHeight) }
        let cardWidth = code.preferredCardWidth(availableWidth: width)
        if block.isSnippet { return NSSize(width: cardWidth, height: MarkdownEmbeddedCode.snippetHeight) }
        let naturalHeight = MarkdownTextLayoutManager.codeHeaderHeight + MarkdownTextLayoutManager.codeSeparatorHeight
            + code.measurement(viewportWidth: cardWidth).height
        return NSSize(width: cardWidth, height: min(naturalHeight, code.maximumHeight ?? naturalHeight))
    }

    func configure(block: MarkdownCodeBlock, code: MarkdownEmbeddedCode?, inheritsDescriptionColor: Bool) {
        self.block = block
        self.code = code
        header.block = block
        header.inheritsDescriptionColor = inheritsDescriptionColor
        viewport.isHidden = block.isCollapsed || code == nil
        headerBackground.isHidden = block.isSnippet
        bodyBackground.isHidden = block.isSnippet || block.isCollapsed
        separator.isHidden = block.isSnippet || block.isCollapsed
        layer?.borderWidth = block.isSnippet ? 0 : 1
        updateAppearance()
        layoutContent()
        if let code, !block.isCollapsed { viewport.configure(code: code) }
        needsLayout = true
    }

    var selectedText: String? { viewport.isHidden ? nil : viewport.selectedText }

    func clearSelection() { viewport.textView.setSelectedRange(NSRange(location: 0, length: 0)) }

    func copyDidComplete(text: String) { header.copyDidComplete(text: text) }
    func resetCopyFeedback() { header.resetCopyFeedback() }

    override func layout() { super.layout(); layoutContent() }

    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); updateAppearance() }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        hover.updateTrackingArea()
    }

    override func mouseEntered(with _: NSEvent) { hover.mouseEntered() }
    override func mouseExited(with _: NSEvent) { hover.mouseExited() }

    override func accessibilityChildren() -> [Any]? {
        NSAccessibility.unignoredChildren(from: viewport.isHidden ? [header] : [header, viewport])
    }

    private func layoutContent() {
        guard let block else { return }
        if block.isSnippet {
            header.frame = bounds
            viewport.frame = NSRect(x: 0, y: 0, width: max(1, bounds.width - MarkdownEmbeddedCode.snippetCopyAreaWidth), height: bounds.height)
            return
        }
        let headerHeight = MarkdownTextLayoutManager.codeHeaderHeight
        let separatorHeight = MarkdownTextLayoutManager.codeSeparatorHeight
        header.frame = NSRect(x: 0, y: 0, width: bounds.width, height: headerHeight)
        headerBackground.frame = header.frame
        bodyBackground.frame = NSRect(x: 0, y: headerHeight, width: bounds.width, height: max(0, bounds.height - headerHeight))
        separator.frame = NSRect(x: 0, y: headerHeight, width: bounds.width, height: separatorHeight)
        viewport.frame = NSRect(x: 0, y: headerHeight + separatorHeight, width: bounds.width,
                                height: max(0, bounds.height - headerHeight - separatorHeight))
    }

    private func updateAppearance() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = (block?.isSnippet == true ? MarkdownStyle.controlBackground : NSColor.clear).cgColor
            layer?.borderColor = MarkdownStyle.inlineCodeBorder.cgColor
            headerBackground.layer?.backgroundColor = MarkdownStyle.codeHeader.cgColor
            bodyBackground.layer?.backgroundColor = MarkdownStyle.codeBackground.cgColor
            separator.layer?.backgroundColor = MarkdownStyle.inlineCodeBorder.cgColor
        }
    }
}
