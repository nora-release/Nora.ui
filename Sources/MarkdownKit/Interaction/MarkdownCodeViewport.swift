import AppKit

@MainActor
final class MarkdownCodeViewport: NSView {
    private(set) var embeddedCode: MarkdownEmbeddedCode?
    let textView = MarkdownSelectableTextView()
    let scrollView = MarkdownTableScrollView()
    private let document = MarkdownCodeDocumentView()
    private var configuredContent: NSAttributedString?
    private let arriving = MarkdownArrivingGlyphs(.code)
    private lazy var arrivingTicker = MarkdownFrameTicker { [weak self] _ in
        guard let self else { return false }
        arriving.advance()
        textView.needsDisplay = true
        return arriving.isAnimating
    }

    override var isFlipped: Bool { true }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clipsToBounds = true
        wantsLayer = true
        layer?.cornerRadius = 8
        layer?.masksToBounds = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasHorizontalScroller = true
        scrollView.hasVerticalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.scrollerStyle = .overlay
        textView.exposesTextArea = true
        textView.textContainer?.widthTracksTextView = false
        textView.textContainer?.heightTracksTextView = false
        (textView.layoutManager as? MarkdownTextLayoutManager)?.streamGlyphs = arriving
        document.addSubview(textView)
        scrollView.documentView = document
        addSubview(scrollView)
        setAccessibilityRole(.scrollArea)
        setAccessibilityElement(true)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    var selectedText: String? { textView.selectedText }

    func selectedRangeInParent(parentRange: NSRange) -> NSRange? {
        let selection = textView.selectedRange()
        guard selection.length > 0, NSMaxRange(selection) <= parentRange.length else { return nil }
        return NSRange(location: parentRange.location + selection.location, length: selection.length)
    }

    func configure(code: MarkdownEmbeddedCode) {
        let scrollOrigin = scrollView.contentView.bounds.origin
        let previous = embeddedCode
        embeddedCode = code
        updateGeometry()
        if configuredContent?.isEqual(to: code.content) != true {
            let selection = textView.selectedRange()
            let selectedText = textView.selectedText
            showArriving(code.content.string, after: configuredContent?.string)
            configuredContent = code.content
            textView.textStorage?.setAttributedString(code.content)
            if let container = textView.textContainer { textView.layoutManager?.ensureLayout(for: container) }
            if let selectedText, selection.length > 0,
               NSMaxRange(selection) <= code.content.length,
               (code.content.string as NSString).substring(with: selection) == selectedText {
                textView.setSelectedRange(selection)
            } else {
                textView.setSelectedRange(NSRange(location: 0, length: 0))
            }
        }
        let clipSize = scrollView.contentView.bounds.size
        let x = previous == nil ? 0 : max(0, min(scrollOrigin.x, document.frame.width - clipSize.width))
        let y = previous == nil ? 0 : max(0, min(scrollOrigin.y, document.frame.height - clipSize.height))
        scrollView.contentView.scroll(to: NSPoint(x: x, y: y))
        scrollView.reflectScrolledClipView(scrollView.contentView)
    }

    override func layout() {
        super.layout()
        updateGeometry()
    }

    /// Code that grows as it streams arrives with its effect; any other change shows at once.
    private func showArriving(_ text: String, after previous: String?) {
        let grows = previous.map { text.utf16.count > $0.utf16.count && text.hasPrefix($0) } ?? false
        arriving.appearance = effectiveAppearance
        arriving.update(text, animate: grows && window != nil)
        if arriving.isAnimating { arrivingTicker.start(in: self) } else { arrivingTicker.stop() }
    }

    override func accessibilityChildren() -> [Any]? { NSAccessibility.unignoredChildren(from: [scrollView]) }

    private func updateGeometry() {
        guard let embeddedCode else { return }
        let size = embeddedCode.measurement(viewportWidth: bounds.width)
        scrollView.frame = bounds
        scrollView.hasVerticalScroller = !embeddedCode.block.isSnippet && embeddedCode.maximumHeight != nil && size.height > bounds.height
        document.frame = NSRect(origin: .zero, size: size)
        if embeddedCode.block.isSnippet {
            let height = embeddedCode.snippetTextHeight
            textView.frame = NSRect(x: MarkdownEmbeddedCode.snippetLeadingPadding, y: (size.height - height) / 2,
                                    width: size.width - MarkdownEmbeddedCode.snippetLeadingPadding, height: height)
            textView.textContainer?.containerSize = NSSize(width: textView.frame.width, height: .greatestFiniteMagnitude)
            return
        }
        let horizontal = MarkdownTextLayoutManager.codeHorizontalPadding
        let top = MarkdownTextLayoutManager.codeTopPadding
        let vertical = top + MarkdownTextLayoutManager.codeBottomPadding
        textView.frame = NSRect(x: horizontal, y: top, width: size.width - horizontal * 2, height: max(0, size.height - vertical))
        textView.textContainer?.containerSize = NSSize(width: size.width - horizontal * 2, height: .greatestFiniteMagnitude)
    }
}

@MainActor
private final class MarkdownCodeDocumentView: NSView {
    override var isFlipped: Bool { true }
}
