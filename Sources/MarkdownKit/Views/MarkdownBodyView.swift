import AppKit
import Litext
import LitextAnimation
import MarkdownParser
import MarkdownView

@MainActor
public final class MarkdownBodyView: MarkdownStreamView, MarkdownEmbeddedSelectionHost {
    private struct Identity: Hashable {
        let conversationID: String?
        let messageID: String
    }

    public var onOpenLink: ((URL) -> Void)?
    public var onCopyCode: ((String) -> Void)?
    public var onToggleCode: ((Int) -> Void)?
    public var onSelectionChanged: (() -> Void)?
    public var onLayoutContent: (() -> Void)?
    /// The corners of the tables in the text.
    public var cornerRadius: CGFloat {
        get { attachments.cornerRadius }
        set { attachments.cornerRadius = newValue }
    }
    public var attachmentViewProvider: ((NSTextAttachment) -> NSView?)? {
        get { attachments.attachmentViewProvider }
        set { attachments.attachmentViewProvider = newValue }
    }

    private let attachments = MarkdownAttachments()
    private let arrivalAnimator = MarkdownArrivalAnimator()
    private let decorations = MarkdownBodyLineRenderer()
    private let metadataStorage = NSTextStorage()
    private let textContainerView = MarkdownTextContainer()
    private let proseAccessibilityElement = MarkdownBodyAccessibilityElement()
    private var taskAccessibilityElements: [Int: MarkdownBodyAccessibilityElement] = [:]
    private var linkAccessibilityElements: [NSRange: MarkdownBodyAccessibilityLink] = [:]
    private var latestSource = NSAttributedString()
    private var displayedSource = NSAttributedString()
    private var documents: [String: NSAttributedString] = [:]
    private var documentOrder: [String] = []
    private var revision: UInt64 = 0
    private var identity: Identity?
    /// The text has ended, and the last of it is being shown.
    private var isEnding = false
    private var renderedWidth: CGFloat = 0
    private var lastReportedSize: NSSize = .zero
    private var onHeightChanged: (() -> Void)?
    private var isLayingOut = false
    private var isChangingSelection = false
    private var sourceSelectionOverride: NSRange?
    private var cachedBodyMetrics: (width: CGFloat, size: NSSize, insets: MarkdownBodyInsets)?

    /// Takes no view provider: one as a default argument has whatever links MarkdownKit link
    /// MarkdownView too.
    public init() {
        super.init(viewProvider: ReusableViewProvider())
        textContainerView.clipsToBounds = true
        addSubview(textContainerView)
        textContainerView.addSubview(textLabelView)
        theme = MarkdownBodyTheme.make()
        animator = arrivalAnimator
        streamLabel.animationPolicy = LTXClosureAnimationPolicy { [weak self] context in
            guard let self else { return false }
            // The last of the text fades in as the rest did, and a new style leaves what is fading in to finish.
            return ((isStreaming || isEnding) && LTXDefaultAnimationPolicy().shouldAnimate(context))
                || (!context.change.hasInsertion && context.wasAnimating)
        }
        textLabelView.lineRenderer = decorations
        textLabelView.selectionBackgroundColor = MarkdownStyle.selectionBackground
        textLabelView.setAccessibilityRole(.staticText)
        textLabelView.setAccessibilityElement(true)
        setAccessibilityRole(.group)
        setAccessibilityElement(true)
        proseAccessibilityElement.setAccessibilityRole(.staticText)
        proseAccessibilityElement.setAccessibilityParent(self)
        attachments.embeddedSelectionHost = self
        linkHandler = { [weak self] payload, _, _ in
            let url: URL?
            switch payload {
            case let .url(value): url = value
            case let .string(value): url = URL(string: value)
            }
            guard let self, let url else { return }
            if !handleFootnoteLink(url) { onOpenLink?(url) }
        }
        attachments.onCopyCode = { [weak self] source in self?.onCopyCode?(source) }
        attachments.onToggleCode = { [weak self] ordinal in self?.onToggleCode?(ordinal) }
        attachments.onOpenLink = { [weak self] url in
            guard let self else { return }
            if !handleFootnoteLink(url) { onOpenLink?(url) }
        }
        attachments.onSelectionChanged = { [weak self] in self?.embeddedSelectionDidChange() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public var string: String { displayedSource.string }
    public var textStorage: NSTextStorage? { metadataStorage }

    public override var intrinsicContentSize: NSSize {
        guard displayedSource.length > 0 else { return .zero }
        return bodyMetrics.size
    }

    public func configure(
        attributedText: NSAttributedString,
        messageID: String,
        conversationID: String?,
        isStreaming: Bool,
        onHeightChanged: @escaping () -> Void
    ) {
        self.onHeightChanged = onHeightChanged
        let nextIdentity = Identity(conversationID: conversationID, messageID: messageID)
        let identityChanged = identity != nextIdentity
        let sourceChanged = !latestSource.isEqual(to: attributedText)
        // Text is still arriving, or the last of it still fading in.
        let isArriving = self.isStreaming || streamLabel.isAnimating
        if identityChanged {
            clearSelection()
            attachments.reset()
            streamIdentity = nextIdentity
            identity = nextIdentity
        }
        guard identityChanged || sourceChanged else {
            setStreaming(isStreaming)
            return
        }

        // More of the same text, or the same in another style, leaves what is fading in to finish.
        let continuesText = !identityChanged && isArriving
            && Self.isUTF16Prefix(latestSource.string, of: attributedText.string)
        latestSource = attributedText.copy() as! NSAttributedString
        revision &+= 1
        let token = "Nora.MarkdownBody.\(revision)"
        documents[token] = latestSource
        documentOrder.append(token)
        while documentOrder.count > 3 {
            guard let removable = documentOrder.firstIndex(where: { $0 != contentToken }) else { break }
            let oldest = documentOrder.remove(at: removable)
            documents.removeValue(forKey: oldest)
        }
        // A small revision token uses MarkdownStreamView's pacing without
        // rebuilding the host's styled document through upstream paragraph styles.
        let content = MarkdownContent(
            blocks: [.paragraph(content: [.text(token)])],
            rendered: [:],
            highlightMaps: [:]
        )
        if continuesText {
            self.isStreaming = true
            setContent(content)
            setStreaming(isStreaming)
        } else {
            self.isStreaming = isStreaming
            setContentImmediately(content)
            streamLabel.finishAnimations()
        }
    }

    /// Ending shows what still waits to be drawn at once, where it fades in.
    private func setStreaming(_ streaming: Bool) {
        isEnding = !streaming
        isStreaming = streaming
        isEnding = false
    }

    public override func applyDocument(_ document: NSAttributedString, newContextViews: [NSView], animated: Bool) {
        guard let token = contentToken, let source = documents[token] else {
            super.applyDocument(document, newContextViews: newContextViews, animated: animated)
            return
        }
        let selection = selectionForRestoration
        if selection.length > 0, !Self.preservesSelection(selection, from: displayedSource.string, to: source.string) {
            clearSelection()
        }
        displayedSource = source
        arrivalAnimator.appearance = effectiveAppearance
        if !metadataStorage.isEqual(to: source) { metadataStorage.setAttributedString(source) }
        let width = max(1, bounds.width)
        textLabelView.preferredMaxLayoutWidth = width
        let transformed = attachments.convert(source, width: width)
        renderedWidth = width
        cachedBodyMetrics = nil
        decorations.invalidate()
        // The host supplies fully styled text; the upstream paragraph wrapper must
        // not replace its heading, quote, footnote or collapsed-margin attributes.
        super.applyDocument(transformed, newContextViews: newContextViews, animated: animated)
        textLabelView.setAccessibilityValue(source.markdownCopyText(in: NSRange(location: 0, length: source.length)))
        reportHeightIfChanged()
    }

    public override func layout() {
        guard !isLayingOut else { return }
        isLayingOut = true
        defer { isLayingOut = false }
        let width = max(1, bounds.width)
        if abs(renderedWidth - width) > 0.25 {
            let transformed = attachments.convert(displayedSource, width: width)
            renderedWidth = width
            cachedBodyMetrics = nil
            decorations.invalidate()
            streamLabel.setAttributedText(transformed, animated: false)
            textLabelView.reloadTextLayout()
        }
        super.layout()
        let insets = bodyMetrics.insets
        textContainerView.frame = NSRect(x: 0, y: insets.top, width: bounds.width, height: max(0, bounds.height - insets.top - insets.bottom))
        preserveAttachmentGeometry()
        trackedScrollView = enclosingScrollView
        onLayoutContent?()
        reportHeightIfChanged()
    }

    public override func reset() {
        onHeightChanged = nil
        super.reset()
        clearSelection()
        attachments.reset()
        latestSource = .init()
        displayedSource = .init()
        metadataStorage.setAttributedString(.init())
        documents.removeAll()
        documentOrder.removeAll()
        taskAccessibilityElements.removeAll()
        linkAccessibilityElements.removeAll()
        identity = nil
        isStreaming = false
        streamIdentity = nil
        renderedWidth = 0
        cachedBodyMetrics = nil
        streamLabel.finishAnimations()
    }

    public static func measuredSize(of source: NSAttributedString, width: CGFloat) -> NSSize {
        guard source.length > 0 else { return .zero }
        let width = max(1, width)
        let attachments = MarkdownAttachments(allowsViews: false)
        let transformed = attachments.convert(source, width: width)
        let layout = TextLabel.Layout(attributedString: transformed)
        return MarkdownBodyMetrics.size(of: layout, width: width)
    }

    public var selectedText: String? {
        if let selection = sourceSelectionOverride, selection.length > 0, NSMaxRange(selection) <= metadataStorage.length {
            return metadataStorage.markdownCopyText(in: selection)
        }
        if let selected = textLabelView.selectionRange, selected.length > 0,
           let sourceRange = attachments.sourceRange(forDisplayRange: selected),
           NSMaxRange(sourceRange) <= metadataStorage.length {
            return metadataStorage.markdownCopyText(in: sourceRange)
        }
        return attachments.selectedText
    }

    public var selectionForRestoration: NSRange {
        if let sourceSelectionOverride { return sourceSelectionOverride }
        if let selection = textLabelView.selectionRange, selection.length > 0,
           let mapped = attachments.sourceRange(forDisplayRange: selection) {
            return mapped
        }
        return attachments.selectionForRestoration ?? NSRange(location: 0, length: 0)
    }

    func selectedRange() -> NSRange { selectionForRestoration }

    public func setSelectedRange(_ range: NSRange) {
        guard range.location >= 0, range.length > 0,
              range.location <= metadataStorage.length,
              range.length <= metadataStorage.length - range.location,
              let displayRange = attachments.displayRange(forSourceRange: range) else {
            clearSelection()
            return
        }
        isChangingSelection = true
        defer {
            isChangingSelection = false
            onSelectionChanged?()
        }
        sourceSelectionOverride = range
        attachments.clearSelections()
        textLabelView.clearSelection()
        if attachments.setSelectedRange(inSource: range) { return }
        textLabelView.selectionRange = displayRange
        attachments.setEmbeddedSelection(range)
    }

    func clearSelection() {
        let hadSelection = selectionForRestoration.length > 0
        isChangingSelection = true
        sourceSelectionOverride = nil
        textLabelView.clearSelection()
        attachments.clearSelections()
        isChangingSelection = false
        if hadSelection { onSelectionChanged?() }
    }

    @objc func copy(_ sender: Any?) {
        guard let selectedText, !selectedText.isEmpty else { return }
        if let onCopyCode {
            onCopyCode(selectedText)
        } else {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(selectedText, forType: .string)
        }
    }

    public override func selectAll(_ sender: Any?) {
        setSelectedRange(NSRange(location: 0, length: metadataStorage.length))
    }

    public func resetTableSelections() { attachments.clearSelections() }
    public func resetCopyFeedback() { attachments.resetCopyFeedback() }
    public func copyDidComplete(text: String) { attachments.copyDidComplete(text: text) }

    public func frameForCharacterRange(_ sourceRange: NSRange) -> NSRect? {
        guard let displayRange = attachments.displayRange(forSourceRange: sourceRange), displayRange.length > 0 else { return nil }
        layoutSubtreeIfNeeded()
        let rects = textLabelView.textLayout.rects(for: displayRange)
            .map { convert(textLabelView.viewRect(fromLayoutRect: $0), from: textLabelView) }
        guard let first = rects.first else { return nil }
        return rects.dropFirst().reduce(first) { $0.union($1) }
    }

    /// Where a view of `size` in the line goes, its foot `baselineOffset` from the line's baseline.
    func frameForInlineView(at sourceRange: NSRange, size: NSSize, baselineOffset: CGFloat) -> NSRect? {
        guard let display = attachments.displayRange(forSourceRange: sourceRange), display.length > 0 else { return nil }
        layoutSubtreeIfNeeded()
        let layout = textLabelView.textLayout
        guard let line = layout.layoutLines.first(where: { NSLocationInRange(display.location, $0.stringRange) }),
              let rect = layout.rects(for: NSRange(location: display.location, length: 1)).first else { return nil }
        let frame = NSRect(x: rect.minX, y: line.baselineOrigin.y + baselineOffset, width: size.width, height: size.height)
        return convert(textLabelView.viewRect(fromLayoutRect: frame), from: textLabelView)
    }

    public func focusQuote(source: String, sourceRange: NSRange, expectedText: String?, offsetsAreRendered: Bool) -> MarkdownQuoteFocus.Attempt {
        let searchable = NSMutableString(string: string)
        let all = NSRange(location: 0, length: metadataStorage.length)
        var adornments: [NSRange] = []
        metadataStorage.enumerateAttribute(.markdownAdornment, in: all) { value, range, _ in
            if value as? Bool == true { adornments.append(range) }
        }
        metadataStorage.enumerateAttribute(.markdownDetail, in: all) { value, range, _ in
            if value as? Bool == true { searchable.replaceCharacters(in: range, with: String(repeating: " ", count: range.length)) }
        }
        for adornment in adornments.reversed() { searchable.deleteCharacters(in: adornment) }
        guard let found = MarkdownQuoteFocus.range(source: source, sourceRange: sourceRange, rendered: searchable as String,
                                                  expectedText: expectedText, offsetsAreRendered: offsetsAreRendered), found.length > 0 else {
            return .unmapped
        }
        func originalOffset(_ offset: Int) -> Int {
            var original = offset
            for adornment in adornments {
                guard original >= adornment.location else { break }
                original += adornment.length
            }
            return original
        }
        let start = originalOffset(found.location)
        let range = NSRange(location: start, length: originalOffset(NSMaxRange(found) - 1) + 1 - start)
        return focusSourceRange(range)
    }

    public override func textLabelView(_ label: TextLabelView, didChangeSelection selection: NSRange?) {
        super.textLabelView(label, didChangeSelection: selection)
        guard !isChangingSelection else { return }
        sourceSelectionOverride = nil
        if label === textLabelView {
            isChangingSelection = true
            if let selection, let range = attachments.sourceRange(forDisplayRange: selection) {
                attachments.setEmbeddedSelection(range)
            } else { attachments.clearSelections() }
            isChangingSelection = false
        }
        onSelectionChanged?()
    }

    func insertionIndex(atWindowPoint point: NSPoint) -> Int {
        let viewPoint = textLabelView.convert(point, from: nil)
        let layoutPoint = textLabelView.layoutPoint(fromViewPoint: viewPoint)
        guard let displayIndex = textLabelView.textLayout.nearestTextIndex(at: layoutPoint),
              let sourceRange = attachments.sourceRange(forDisplayRange: NSRange(location: displayIndex, length: 0)) else {
            return viewPoint.y < 0 ? 0 : metadataStorage.length
        }
        return sourceRange.location
    }

    func setEmbeddedSelection(_ range: NSRange) { setSelectedRange(range) }
    func finishEmbeddedSelectionDrag() { window?.makeFirstResponder(textLabelView) }

    func scrollRangeToVisible(_ range: NSRange) {
        guard let rect = frameForCharacterRange(range) else { return }
        scrollToVisible(rect)
    }

    public override func accessibilityChildren() -> [Any]? {
        proseAccessibilityElement.setAccessibilityLabel(accessibilityLabel())
        proseAccessibilityElement.setAccessibilityValue(metadataStorage.markdownCopyText(in: NSRange(location: 0, length: metadataStorage.length)))
        proseAccessibilityElement.setAccessibilityFrame(window.map { $0.convertToScreen(convert(bounds, to: nil)) } ?? .zero)
        proseAccessibilityElement.setAccessibilityWindow(window)
        proseAccessibilityElement.setAccessibilityTopLevelUIElement(window)
        let views = attachments.entries.compactMap(\.view)
        for view in views { view.setAccessibilityParent(self) }
        return [proseAccessibilityElement] + markdownAccessibilityChildren() + NSAccessibility.unignoredChildren(from: views)
    }

    public override func accessibilityChildrenInNavigationOrder() -> [any NSAccessibilityElementProtocol]? {
        accessibilityChildren()?.compactMap { $0 as? any NSAccessibilityElementProtocol }
    }

    private func markdownAccessibilityChildren() -> [NSAccessibilityElement] {
        let all = NSRange(location: 0, length: metadataStorage.length)
        let text = metadataStorage.string as NSString
        var result: [NSAccessibilityElement] = []
        var taskPositions: Set<Int> = []
        var linkRanges: Set<NSRange> = []
        metadataStorage.enumerateAttribute(.markdownTaskMarker, in: all) { value, range, _ in
            guard let task = value as? MarkdownTaskMarker, range.location < text.length,
                  let lineRect = frameForCharacterRange(range) else { return }
            let paragraph = text.paragraphRange(for: range)
            let labelRange = NSRange(location: NSMaxRange(range), length: max(0, NSMaxRange(paragraph) - NSMaxRange(range)))
            let element = taskAccessibilityElements[range.location] ?? MarkdownBodyAccessibilityElement()
            element.setAccessibilityRole(.checkBox)
            element.setAccessibilityParent(self)
            element.setAccessibilityWindow(window)
            element.setAccessibilityTopLevelUIElement(window)
            element.setAccessibilityLabel(text.substring(with: labelRange).trimmingCharacters(in: .whitespacesAndNewlines))
            let rect = NSRect(x: task.indent, y: lineRect.midY - 6.5, width: 13, height: 13)
            element.setAccessibilityFrame(window.map { $0.convertToScreen(convert(rect, to: nil)) } ?? .zero)
            element.setAccessibilityValue(NSNumber(value: task.checked))
            element.setAccessibilityEnabled(false)
            taskAccessibilityElements[range.location] = element
            taskPositions.insert(range.location)
            result.append(element)
        }
        metadataStorage.enumerateAttribute(.link, in: all) { value, range, _ in
            guard let value, metadataStorage.attribute(.markdownEmbeddedCode, at: range.location, effectiveRange: nil) == nil,
                  metadataStorage.attribute(.markdownEmbeddedTable, at: range.location, effectiveRange: nil) == nil else { return }
            let url = (value as? URL) ?? (value as? String).flatMap(URL.init(string:))
            guard let url, let rect = frameForCharacterRange(range) else { return }
            let element: MarkdownBodyAccessibilityLink
            if let cached = linkAccessibilityElements[range], cached.url == url {
                element = cached
            } else {
                element = MarkdownBodyAccessibilityLink(url: url) { [weak self] in
                    guard let self else { return false }
                    if !handleFootnoteLink(url) { onOpenLink?(url) }
                    return true
                }
            }
            element.setAccessibilityRole(.link)
            element.setAccessibilityParent(self)
            element.setAccessibilityWindow(window)
            element.setAccessibilityTopLevelUIElement(window)
            element.setAccessibilityLabel(metadataStorage.markdownCopyText(in: range))
            element.setAccessibilityValue(url.absoluteString)
            element.setAccessibilityFrame(window.map { $0.convertToScreen(convert(rect, to: nil)) } ?? .zero)
            linkAccessibilityElements[range] = element
            linkRanges.insert(range)
            result.append(element)
        }
        taskAccessibilityElements = taskAccessibilityElements.filter { taskPositions.contains($0.key) }
        linkAccessibilityElements = linkAccessibilityElements.filter { linkRanges.contains($0.key) }
        return result
    }

    private func embeddedSelectionDidChange() {
        guard !isChangingSelection else { return }
        if attachments.selectedText != nil {
            isChangingSelection = true
            sourceSelectionOverride = nil
            textLabelView.clearSelection()
            attachments.clearOtherSelections()
            isChangingSelection = false
        }
        onSelectionChanged?()
    }

    private var contentToken: String? {
        guard case let .paragraph(nodes)? = content.blocks.first,
              case let .text(token)? = nodes.first else { return nil }
        return token
    }

    private func focusSourceRange(_ range: NSRange) -> MarkdownQuoteFocus.Attempt {
        layoutSubtreeIfNeeded()
        clearSelection()
        if let target = attachments.focusQuote(inSourceRange: range) {
            let rect = convert(target.rect, from: target.view)
            scrollToVisible(rect)
            return .selected(rect)
        }
        guard let rect = frameForCharacterRange(range), rect.height > 0, bounds.width > 0 else { return .notRendered }
        setSelectedRange(range)
        window?.makeFirstResponder(textLabelView)
        scrollToVisible(rect)
        return .selected(rect)
    }

    func handleFootnoteLink(_ url: URL) -> Bool {
        guard url.scheme?.lowercased() == "markdown-footnote" else { return false }
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.query = nil
        components?.fragment = nil
        guard let anchor = components?.url?.absoluteString else { return true }
        var target: NSRange?
        metadataStorage.enumerateAttribute(.markdownFootnoteAnchor, in: NSRange(location: 0, length: metadataStorage.length)) { value, range, stop in
            guard value as? String == anchor else { return }
            target = range
            stop.pointee = true
        }
        if let target { _ = focusSourceRange(target) }
        return true
    }

    private func reportHeightIfChanged() {
        let size = intrinsicContentSize
        guard size.width.isFinite, size.height.isFinite,
              abs(size.width - lastReportedSize.width) > 0.25 || abs(size.height - lastReportedSize.height) > 0.25 else { return }
        lastReportedSize = size
        onHeightChanged?()
    }

    private func preserveAttachmentGeometry() {
        for run in textLabelView.layoutRuns(matching: .litextAttachment) {
            guard let attachment = run.attributes[.litextAttachment] as? TextLabel.Attachment,
                  let view = attachment.view, view.superview === textLabelView else { continue }
            let frame = textLabelView.viewRect(fromLayoutRect: run.rect)
            if view.frame != frame { view.frame = frame }
        }
    }

    private var bodyMetrics: (size: NSSize, insets: MarkdownBodyInsets) {
        let width = max(1, bounds.width)
        if let cachedBodyMetrics, cachedBodyMetrics.width == width { return (cachedBodyMetrics.size, cachedBodyMetrics.insets) }
        let layout = textLabelView.textLayout
        let (size, insets) = MarkdownBodyMetrics.measurement(of: layout, width: width)
        cachedBodyMetrics = (width, size, insets)
        return (size, insets)
    }

    private static func isUTF16Prefix(_ prefix: String, of string: String) -> Bool {
        prefix.utf16.elementsEqual(string.utf16.prefix(prefix.utf16.count))
    }

    private static func preservesSelection(_ range: NSRange, from previous: String, to next: String) -> Bool {
        guard range.location >= 0, range.length > 0, NSMaxRange(range) <= previous.utf16.count,
              NSMaxRange(range) <= next.utf16.count else { return false }
        return previous.utf16.prefix(NSMaxRange(range)).elementsEqual(next.utf16.prefix(NSMaxRange(range)))
    }
}

@MainActor
private final class MarkdownTextContainer: NSView {
    override var isFlipped: Bool { true }
}

// Transfer only the immutable action across AppKit's nonisolated AX entry point.
@MainActor
private final class MarkdownBodyAccessibilityLink: MarkdownBodyAccessibilityElement {
    let url: URL
    private nonisolated let onPress: @MainActor @Sendable () -> Bool

    init(url: URL, onPress: @escaping @MainActor @Sendable () -> Bool) {
        self.url = url
        self.onPress = onPress
        super.init()
    }

    override nonisolated func accessibilityPerformPress() -> Bool {
        let action = onPress
        return MainActor.assumeIsolated { action() }
    }
}

// NSAccessibilityElement itself lacks this protocol. AppKit's navigation-order
// bridge requires it for custom children alongside native controls.
private class MarkdownBodyAccessibilityElement: NSAccessibilityElement, NSAccessibilityElementProtocol {
    override func accessibilityFrame() -> NSRect { super.accessibilityFrame() }
    override func accessibilityParent() -> Any? { super.accessibilityParent() }
    override func accessibilityIdentifier() -> String { super.accessibilityIdentifier() ?? "" }
}
