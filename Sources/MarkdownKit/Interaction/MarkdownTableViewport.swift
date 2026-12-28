import AppKit

@MainActor
final class MarkdownTableViewport: NSView {
    var onCopy: ((String) -> Void)?
    var onOpenLink: ((URL) -> Void)?
    private lazy var hover = MarkdownHoverTracker(view: self) { [weak self] hovered, _ in
        self?.copyView.isTableHovered = hovered
    }

    private(set) var embeddedTable: MarkdownEmbeddedTable?
    let textView = MarkdownSelectableTextView()
    let scrollView = MarkdownTableScrollView()
    private let copyView = MarkdownTableCopyView()
    private var configuredContent: NSAttributedString?
    private var configuredViewportWidth: CGFloat?

    var cornerRadius: CGFloat = 8 { didSet { layer?.cornerRadius = cornerRadius } }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clipsToBounds = true
        wantsLayer = true
        layer?.cornerRadius = cornerRadius
        layer?.masksToBounds = true
        layer?.borderWidth = 1
        layer?.borderColor = MarkdownStyle.tableBorder.cgColor
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasHorizontalScroller = true
        scrollView.hasVerticalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        textView.exposesTextArea = true
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.heightTracksTextView = false
        textView.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
        scrollView.documentView = textView
        copyView.onCopy = { [weak self] source in self?.onCopy?(source) }
        setAccessibilityRole(.group)
        setAccessibilityElement(true)
        addSubview(scrollView)
        addSubview(copyView)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    var selectedText: String? { textView.selectedText }

    var selectedRange: NSRange { textView.selectedRange() }

    func selectedRangeInParent(parentRange: NSRange) -> NSRange? {
        let selected = selectedRange
        guard selected.length > 0, NSMaxRange(selected) <= parentRange.length else { return nil }
        return NSRange(location: parentRange.location + selected.location, length: selected.length)
    }

    func configure(table: MarkdownEmbeddedTable) {
        let previousSource = embeddedTable?.metadata.source
        let scrollOrigin = scrollView.contentView.bounds.origin
        embeddedTable = table
        copyView.metadata = table.metadata
        let geometryChanged = updateGeometry()
        if geometryChanged || configuredContent?.isEqual(to: table.content) != true {
            replaceLayoutContent()
        }
        let documentWidth = textView.frame.width
        let x = previousSource == nil ? 0 : min(scrollOrigin.x, max(0, documentWidth - bounds.width))
        if scrollView.contentView.bounds.minX != x {
            scrollView.contentView.scroll(to: NSPoint(x: x, y: scrollView.contentView.bounds.minY))
        }
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    override func layout() {
        super.layout()
        if updateGeometry() { replaceLayoutContent() }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        effectiveAppearance.performAsCurrentDrawingAppearance { layer?.borderColor = MarkdownStyle.tableBorder.cgColor }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        hover.updateTrackingArea()
    }

    override func mouseEntered(with _: NSEvent) { hover.mouseEntered() }
    override func mouseExited(with _: NSEvent) { hover.mouseExited() }

    override func accessibilityChildren() -> [Any]? {
        NSAccessibility.unignoredChildren(from: [scrollView, copyView])
    }

    func copyDidComplete(text: String) { copyView.copyDidComplete(text: text) }

    func resetCopyFeedback() { copyView.resetCopyFeedback() }

    func resetSelection() { textView.setSelectedRange(NSRange(location: 0, length: 0)) }

    private func updateGeometry() -> Bool {
        guard let embeddedTable else { return false }
        let size = embeddedTable.measurement(viewportWidth: bounds.width)
        let geometryChanged = configuredViewportWidth != bounds.width || textView.frame.width != size.width
            || textView.textContainer?.containerSize.width != size.width
        configuredViewportWidth = bounds.width
        if scrollView.frame != bounds { scrollView.frame = bounds }
        let documentFrame = NSRect(origin: .zero, size: size)
        if textView.frame != documentFrame { textView.frame = documentFrame }
        let containerSize = NSSize(width: size.width, height: .greatestFiniteMagnitude)
        if textView.textContainer?.containerSize != containerSize {
            textView.textContainer?.containerSize = containerSize
        }
        if !geometryChanged, let container = textView.textContainer {
            textView.layoutManager?.ensureLayout(for: container)
        }
        let font = embeddedTable.content.attribute(.font, at: 0, effectiveRange: nil) as? NSFont
        let fontSize = (embeddedTable.content.attribute(.markdownBodyFontSize, at: 0, effectiveRange: nil) as? CGFloat) ?? font?.pointSize ?? 14
        let y = max(0, min(bounds.height - 24, fontSize * 1.55 - 12))
        copyView.frame = NSRect(x: max(0, bounds.width - fontSize * 0.5 - 24), y: y, width: min(24, bounds.width), height: min(24, bounds.height))
        return geometryChanged
    }

    private func replaceLayoutContent() {
        guard let embeddedTable else { return }
        let range = textView.selectedRange()
        let text = textView.selectedText
        configuredContent = embeddedTable.content
        textView.textStorage?.setAttributedString(embeddedTable.makeLayoutContent(viewportWidth: bounds.width))
        invalidateTableLayout()
        if let container = textView.textContainer {
            textView.layoutManager?.ensureLayout(for: container)
        }
        restoreSelection(range, text: text)
    }

    private func invalidateTableLayout() {
        guard let manager = textView.layoutManager, let storage = textView.textStorage else { return }
        let range = NSRange(location: 0, length: storage.length)
        manager.invalidateGlyphs(forCharacterRange: range, changeInLength: 0, actualCharacterRange: nil)
        manager.invalidateLayout(forCharacterRange: range, actualCharacterRange: nil)
        manager.invalidateDisplay(forCharacterRange: range)
    }

    private func restoreSelection(_ range: NSRange, text: String?) {
        guard let text, range.length > 0 else {
            textView.setSelectedRange(NSRange(location: 0, length: 0))
            return
        }
        let content = textView.string as NSString
        if NSMaxRange(range) <= content.length, content.substring(with: range) == text {
            textView.setSelectedRange(range)
            return
        }
        let matching = content.range(of: text)
        guard matching.location != NSNotFound else {
            textView.setSelectedRange(NSRange(location: 0, length: 0))
            return
        }
        let remaining = NSRange(location: matching.location + 1, length: content.length - matching.location - 1)
        let duplicate = content.range(of: text, range: remaining)
        textView.setSelectedRange(duplicate.location == NSNotFound ? matching : NSRange(location: 0, length: 0))
    }

}

@MainActor
final class MarkdownTableScrollView: NSScrollView {
    override func scrollWheel(with event: NSEvent) {
        if abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX), !event.modifierFlags.contains(.shift) {
            let maximumY = max(0, (documentView?.frame.height ?? 0) - contentView.bounds.height)
            let y = contentView.bounds.minY
            if hasVerticalScroller && ((event.scrollingDeltaY < 0 && y < maximumY) || (event.scrollingDeltaY > 0 && y > 0)) {
                super.scrollWheel(with: event)
                return
            }
            nextResponder?.scrollWheel(with: event)
            return
        }
        super.scrollWheel(with: event)
    }
}
