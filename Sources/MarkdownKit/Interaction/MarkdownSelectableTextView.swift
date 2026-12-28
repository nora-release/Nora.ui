import AppKit

/// The clip view of a list that keeps the reader's place while text in it changes size: a text view
/// otherwise scrolls to its selection.
@MainActor
public protocol MarkdownScrollPreserving: NSClipView {
    var preservesScrollPosition: Bool { get set }
}

@MainActor
public final class MarkdownSelectableTextView: NSTextView, NSTextViewDelegate, MarkdownEmbeddedSelectionHost {
    public var onOpenLink: ((URL) -> Void)?
    public var onCopyCode: ((String) -> Void)?
    public var onToggleCode: ((Int) -> Void)?
    public var onSelectionChanged: (() -> Void)?
    public var onLayoutContent: (() -> Void)?
    public var exposesTextArea = false
    weak var embeddedSelectionParent: (any MarkdownEmbeddedSelectionHost)?
    weak var embeddedSelectionViewport: NSView?
    var embeddedSelectionRange: NSRange?
    private let retainedTextStorage: NSTextStorage?
    private var codeHeaders: [MarkdownCodeHeaderView] = []
    private var codeTrackingAreas: [NSTrackingArea] = []
    private var codeTrackingRects: [NSRect] = []
    private var tableViewports: [MarkdownTableViewport] = []
    private var tableRanges: [NSRange] = []
    private var codeViewports: [MarkdownCodeViewport] = []
    private var codeRanges: [NSRange] = []
    private var codeViewportOrigins: [Int: NSPoint] = [:]
    private var codeExpansionStates: [Int: (isCollapsed: Bool, source: String)] = [:]
    private var synchronizingEmbeddedSelection = false
    private var embeddedDragAnchor: Int?
    private var draggingThroughParent = false
    let linkHoverState = MarkdownLinkHoverState()

    public convenience init() {
        self.init(frame: .zero, textContainer: nil)
    }

    public override init(frame frameRect: NSRect, textContainer container: NSTextContainer?) {
        let resolvedContainer: NSTextContainer
        if let container {
            resolvedContainer = container
            retainedTextStorage = nil
        } else {
            let storage = NSTextStorage()
            let layoutManager = MarkdownTextLayoutManager()
            resolvedContainer = NSTextContainer(containerSize: NSSize(width: 1, height: CGFloat.greatestFiniteMagnitude))
            storage.addLayoutManager(layoutManager)
            layoutManager.addTextContainer(resolvedContainer)
            retainedTextStorage = storage
        }
        super.init(frame: frameRect, textContainer: resolvedContainer)
        isEditable = false
        isSelectable = true
        isRichText = true
        drawsBackground = false
        selectedTextAttributes = [.backgroundColor: MarkdownStyle.selectionBackground]
        textContainerInset = .zero
        textContainer?.lineFragmentPadding = 0
        textContainer?.widthTracksTextView = true
        textContainer?.heightTracksTextView = false
        isHorizontallyResizable = false
        isVerticallyResizable = false
        delegate = self
        // Replacing the defaults drops their pointing hand, so links name it again.
        linkTextAttributes = [
            .underlineStyle: 0,
            .cursor: NSCursor.pointingHand,
        ]
        setAccessibilityRole(.staticText)
        configureLinkHover()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public var selectedText: String? {
        let selection = selectedRange()
        if selection.length > 0, NSMaxRange(selection) <= (string as NSString).length {
            return textStorage?.markdownCopyText(in: selection) ?? (string as NSString).substring(with: selection)
        }
        if let focused = codeViewports.first(where: { window?.firstResponder === $0.textView }) {
            return focused.selectedText
        }
        if let focused = tableViewports.first(where: { window?.firstResponder === $0.textView }) {
            return focused.selectedText
        }
        return codeViewports.compactMap(\.selectedText).first ?? tableViewports.compactMap(\.selectedText).first
    }

    public var selectionForRestoration: NSRange {
        let parent = selectedRange()
        guard parent.length == 0 else { return parent }
        for (viewport, range) in zip(tableViewports, tableRanges) {
            if let selection = viewport.selectedRangeInParent(parentRange: range) {
                return selection
            }
        }
        for (viewport, range) in zip(codeViewports, codeRanges) {
            if let selection = viewport.selectedRangeInParent(parentRange: range) { return selection }
        }
        return parent
    }

    func focusQuote(source: String, sourceRange: NSRange, expectedText: String?, offsetsAreRendered: Bool) -> MarkdownQuoteFocus.Attempt {
        let searchable = NSMutableString(string: string)
        var adornments: [NSRange] = []
        textStorage?.enumerateAttribute(.markdownAdornment, in: NSRange(location: 0, length: searchable.length)) { value, range, _ in
            if value as? Bool == true { adornments.append(range) }
        }
        textStorage?.enumerateAttribute(.markdownDetail, in: NSRange(location: 0, length: searchable.length)) { value, range, _ in
            if value as? Bool == true { searchable.replaceCharacters(in: range, with: String(repeating: " ", count: range.length)) }
        }
        for adornment in adornments.reversed() { searchable.deleteCharacters(in: adornment) }
        guard let found = MarkdownQuoteFocus.range(source: source, sourceRange: sourceRange, rendered: searchable as String, expectedText: expectedText, offsetsAreRendered: offsetsAreRendered), found.length > 0 else { return .unmapped }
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
        layoutSubtreeIfNeeded()
        resetTableSelections()
        setSelectedRange(range)
        synchronizeTableSelection(forceFocused: true)
        let children = Array(zip(tableViewports.map(\.textView), tableRanges)) + Array(zip(codeViewports.map(\.textView), codeRanges))
        if let (child, parentRange) = children.first(where: { NSLocationInRange(range.location, $0.1) }) {
            let overlap = NSIntersectionRange(range, parentRange)
            let childRange = NSRange(location: overlap.location - parentRange.location, length: overlap.length)
            guard let rect = child.focusRenderedRange(childRange) else { return .notRendered }
            return .selected(convert(rect, from: child))
        }
        guard let rect = focusRenderedRange(range) else { return .notRendered }
        return .selected(rect)
    }

    private func focusRenderedRange(_ range: NSRange) -> NSRect? {
        guard let layoutManager, let textContainer else { return nil }
        layoutManager.ensureLayout(for: textContainer)
        let glyphs = layoutManager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        guard glyphs.length > 0 else { return nil }
        let rect = layoutManager.boundingRect(forGlyphRange: NSRange(location: glyphs.location, length: 1), in: textContainer)
            .offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y)
        guard rect.height > 0, bounds.width > 0 else { return nil }
        setSelectedRange(range)
        window?.makeFirstResponder(self)
        scrollRangeToVisible(NSRange(location: range.location, length: 1))
        showFindIndicator(for: range)
        return rect
    }

    public override func accessibilityChildren() -> [Any]? {
        prepareTables()
        updateCodeViewports(updateCodeHeaders())
        updateTableControls()
        let headers: [NSView] = codeHeaders + codeViewports + tableViewports + subviews.filter { $0 is MarkdownRichContentView || $0 is MarkdownMediaView || $0 is MarkdownAttachmentButton }
        let inherited = (super.accessibilityChildren() ?? []).filter { child in
            !headers.contains { (child as AnyObject) === $0 }
        }
        return inherited + headers + markdownAccessibilityChildren()
    }

    public override func layout() {
        super.layout()
        prepareTables()
        updateCodeViewports(updateCodeHeaders())
        updateTableControls()
        onLayoutContent?()
        refreshLinkHoverAfterLayout()
    }

    public override func setFrameSize(_ newSize: NSSize) {
        let clipView = enclosingScrollView?.contentView as? any MarkdownScrollPreserving
        let wasPreservingScrollPosition = clipView?.preservesScrollPosition ?? false
        clipView?.preservesScrollPosition = true
        defer { clipView?.preservesScrollPosition = wasPreservingScrollPosition }
        super.setFrameSize(newSize)
    }

    public override func copy(_ sender: Any?) {
        if let parent = embeddedSelectionParent, parent.selectedRange().length > 0 {
            parent.copy(sender)
            return
        }
        let range = selectedRange()
        guard let storage = textStorage, range.length > 0 else { super.copy(sender); return }
        var needsCopyNormalization = false
        storage.enumerateAttribute(.markdownRichContent, in: range) { value, _, _ in
            if value != nil { needsCopyNormalization = true }
        }
        storage.enumerateAttribute(.markdownInlineMedia, in: range) { value, _, _ in
            if value != nil { needsCopyNormalization = true }
        }
        storage.enumerateAttribute(.markdownCellFormula, in: range) { value, _, _ in
            if value != nil { needsCopyNormalization = true }
        }
        storage.enumerateAttribute(.markdownAdornment, in: range) { value, _, _ in
            if value as? Bool == true { needsCopyNormalization = true }
        }
        guard needsCopyNormalization, let selectedText else { super.copy(sender); return }
        onCopyCode?(selectedText)
    }

    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        prepareTables()
        updateCodeViewports(updateCodeHeaders(forceTrackingUpdate: true))
        updateTableControls()
        updateLinkHoverTracking()
    }

    public override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        updateLinkHover(at: convert(event.locationInWindow, from: nil))
    }

    public override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        updateLinkHover(at: convert(event.locationInWindow, from: nil))
    }

    public override func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        resetLinkHover()
    }

    public override func viewWillMove(toWindow newWindow: NSWindow?) {
        if newWindow !== window { resetLinkHover() }
        super.viewWillMove(toWindow: newWindow)
    }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        resetLinkHover()
    }

    private func updateCodeHeaders(forceTrackingUpdate: Bool = false) -> [MarkdownCodeBlockLayout] {
        guard let manager = layoutManager as? MarkdownTextLayoutManager, let textContainer else { return [] }
        let layouts = manager.codeBlockLayouts(in: textContainer)
        while codeHeaders.count > layouts.count {
            codeHeaders.removeLast().removeFromSuperview()
        }
        while codeHeaders.count < layouts.count {
            let header = MarkdownCodeHeaderView()
            header.onCopy = { [weak self] source in self?.onCopyCode?(source) }
            header.onToggle = { [weak self] ordinal in self?.onToggleCode?(ordinal) }
            codeHeaders.append(header)
            addSubview(header)
        }
        for (header, layout) in zip(codeHeaders, layouts) {
            header.block = layout.block
            header.inheritsDescriptionColor = textStorage?.attribute(.markdownReasoning, at: layout.characterRange.location, effectiveRange: nil) as? Bool == true
            header.frame = layout.headerFrame.offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y)
        }
        updateCodeTrackingAreas(layouts, force: forceTrackingUpdate)
        let role: NSAccessibility.Role = layouts.isEmpty && tableViewports.isEmpty && !exposesInteractiveTextArea ? .staticText : .textArea
        if accessibilityRole() != role {
            setAccessibilityRole(role)
        }
        return layouts
    }

    public func copyDidComplete(text: String) {
        for header in codeHeaders { header.copyDidComplete(text: text) }
        for viewport in tableViewports { viewport.copyDidComplete(text: text) }
    }

    public func resetCopyFeedback() {
        codeExpansionStates.removeAll(keepingCapacity: true)
        resetCodeViewports()
        for header in codeHeaders { header.resetCopyFeedback() }
        for viewport in tableViewports { viewport.resetCopyFeedback() }
    }

    public func resetTableSelections() {
        for viewport in tableViewports {
            viewport.textView.setSelectedRange(NSRange(location: 0, length: 0))
        }
        for viewport in codeViewports { viewport.textView.setSelectedRange(NSRange(location: 0, length: 0)) }
    }

    private func prepareTables() {
        guard let textStorage, textStorage.length > 0 else { return }
        var needsProjection = false
        var needsCodeProjection = false
        textStorage.enumerateAttribute(.markdownTable, in: NSRange(location: 0, length: textStorage.length)) { value, range, stop in
            guard value != nil, textStorage.attribute(.markdownEmbeddedTable, at: range.location, effectiveRange: nil) == nil else { return }
            needsProjection = true
            stop.pointee = true
        }
        textStorage.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: textStorage.length)) { value, range, stop in
            guard let code = value as? MarkdownCodeBlock, !code.isCollapsed,
                  textStorage.attribute(.markdownEmbeddedCode, at: range.location, effectiveRange: nil) == nil else { return }
            needsProjection = true
            needsCodeProjection = true
            stop.pointee = true
        }
        guard needsProjection else { return }
        let selection = selectedRange()
        let content = NSMutableAttributedString(attributedString: textStorage)
        if needsCodeProjection {
            var ordinal = 0
            var collapsed: Set<Int> = []
            textStorage.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: textStorage.length)) { value, _, _ in
                guard let code = value as? MarkdownCodeBlock else { return }
                if code.isCollapsed { collapsed.insert(ordinal) }
                ordinal += 1
            }
            MarkdownCodeProjection.apply(to: content, collapsedCodeBlocks: collapsed)
        }
        textStorage.setAttributedString(MarkdownTableProjection.project(content))
        setSelectedRange(selection)
    }

    private func updateCodeViewports(_ layouts: [MarkdownCodeBlockLayout]) {
        guard let textStorage else { return }
        let entries = layouts.compactMap { layout -> (MarkdownEmbeddedCode, NSRange, NSRect)? in
            guard !layout.block.isCollapsed,
                  let code = textStorage.attribute(.markdownEmbeddedCode, at: layout.characterRange.location, effectiveRange: nil) as? MarkdownEmbeddedCode else { return nil }
            if layout.block.isSnippet {
                return (code, layout.characterRange, NSRect(x: textContainerOrigin.x + layout.frame.minX,
                                                          y: textContainerOrigin.y + layout.frame.minY,
                                                          width: max(1, layout.frame.width - MarkdownEmbeddedCode.snippetCopyAreaWidth),
                                                          height: MarkdownEmbeddedCode.snippetHeight))
            }
            return (code, layout.characterRange, NSRect(x: textContainerOrigin.x + layout.frame.minX,
                                                      y: textContainerOrigin.y + layout.headerFrame.maxY + MarkdownTextLayoutManager.codeSeparatorHeight,
                                                      width: layout.frame.width, height: max(0, layout.frame.height - MarkdownTextLayoutManager.codeHeaderHeight - MarkdownTextLayoutManager.codeSeparatorHeight)))
        }
        if layouts.count < codeExpansionStates.count {
            resetCodeViewports()
        }
        var previousViewports: [Int: MarkdownCodeViewport] = [:]
        for viewport in codeViewports {
            guard let ordinal = viewport.embeddedCode?.block.ordinal else { continue }
            previousViewports[ordinal] = viewport
            codeViewportOrigins[ordinal] = viewport.scrollView.contentView.bounds.origin
        }
        let ordinals = Set(layouts.map { $0.block.ordinal })
        codeViewportOrigins = codeViewportOrigins.filter { ordinals.contains($0.key) }
        let expandedOrdinals = Set(entries.map { $0.0.block.ordinal })
        for (ordinal, viewport) in previousViewports where !expandedOrdinals.contains(ordinal) {
            viewport.removeFromSuperview()
        }
        codeViewports = entries.map { entry in
            let viewport = previousViewports[entry.0.block.ordinal] ?? makeCodeViewport()
            if viewport.superview !== self { addSubview(viewport) }
            return viewport
        }
        codeRanges = entries.map { $0.1 }
        for (viewport, entry) in zip(codeViewports, entries) {
            viewport.textView.embeddedSelectionRange = entry.1
            viewport.frame = entry.2
            viewport.configure(code: entry.0)
            if previousViewports[entry.0.block.ordinal] == nil, let origin = codeViewportOrigins[entry.0.block.ordinal] {
                let scroll = viewport.scrollView
                let maximumX = max(0, (scroll.documentView?.frame.width ?? 0) - scroll.contentView.bounds.width)
                let maximumY = max(0, (scroll.documentView?.frame.height ?? 0) - scroll.contentView.bounds.height)
                scroll.contentView.scroll(to: NSPoint(x: min(origin.x, maximumX), y: min(origin.y, maximumY)))
                scroll.reflectScrolledClipView(scroll.contentView)
            }
            let previous = codeExpansionStates[entry.0.block.ordinal]
            if previous?.isCollapsed == true, previous?.source == entry.0.block.source {
                MarkdownVisibility.setOpacity(0, for: viewport, duration: 0)
                MarkdownVisibility.setVisible(true, for: viewport, duration: 0.25)
            }
        }
        codeExpansionStates = Dictionary(layouts.map { ($0.block.ordinal, ($0.block.isCollapsed, $0.block.source)) }, uniquingKeysWith: { _, newest in newest })
        synchronizeTableSelection()
    }

    private func makeCodeViewport() -> MarkdownCodeViewport {
        let viewport = MarkdownCodeViewport()
        viewport.textView.onSelectionChanged = { [weak self, weak viewport] in
            guard let self, let viewport, window?.firstResponder === viewport.textView, !synchronizingEmbeddedSelection else { return }
            setSelectedRange(NSRange(location: 0, length: 0))
            onSelectionChanged?()
        }
        viewport.textView.embeddedSelectionParent = self
        viewport.textView.embeddedSelectionViewport = viewport
        return viewport
    }

    private func resetCodeViewports() {
        for viewport in codeViewports { viewport.removeFromSuperview() }
        codeViewports.removeAll(keepingCapacity: true)
        codeRanges.removeAll(keepingCapacity: true)
        codeViewportOrigins.removeAll(keepingCapacity: true)
    }

    private func updateTableControls() {
        guard let textStorage, let manager = layoutManager, let textContainer else { return }
        manager.ensureLayout(for: textContainer)
        var tables: [(MarkdownEmbeddedTable, NSRange, NSRect)] = []
        textStorage.enumerateAttribute(.markdownEmbeddedTable, in: NSRange(location: 0, length: textStorage.length)) { value, range, _ in
            guard let table = value as? MarkdownEmbeddedTable else { return }
            let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            guard glyphs.length > 0 else { return }
            let line = manager.lineFragmentRect(forGlyphAt: glyphs.location, effectiveRange: nil)
            let margins = textStorage.attribute(.markdownEmbeddedBlockMargins, at: range.location, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins
            let width = max(1, textContainer.containerSize.width - table.indent - table.trailingInset)
            let size = table.measurement(viewportWidth: width)
            let frame = NSRect(x: textContainerOrigin.x + table.indent, y: textContainerOrigin.y + line.minY + (margins?.before ?? 0), width: min(width, size.width), height: size.height)
            tables.append((table, range, frame))
        }
        while tableViewports.count > tables.count {
            tableViewports.removeLast().removeFromSuperview()
        }
        while tableViewports.count < tables.count {
            let viewport = MarkdownTableViewport()
            viewport.onCopy = { [weak self] source in self?.onCopyCode?(source) }
            viewport.onOpenLink = { [weak self] url in self?.onOpenLink?(url) }
            viewport.textView.onSelectionChanged = { [weak self, weak viewport] in
                guard let self, let viewport, window?.firstResponder === viewport.textView, !synchronizingEmbeddedSelection else { return }
                setSelectedRange(NSRange(location: 0, length: 0))
                onSelectionChanged?()
            }
            tableViewports.append(viewport)
            viewport.textView.embeddedSelectionParent = self
            viewport.textView.embeddedSelectionViewport = viewport
            addSubview(viewport)
        }
        tableRanges = tables.map { $0.1 }
        for (viewport, table) in zip(tableViewports, tables) {
            viewport.textView.embeddedSelectionRange = table.1
            viewport.frame = table.2
            viewport.configure(table: table.0)
        }
        synchronizeTableSelection()
        let role: NSAccessibility.Role = codeHeaders.isEmpty && tableViewports.isEmpty && !exposesInteractiveTextArea ? .staticText : .textArea
        if accessibilityRole() != role { setAccessibilityRole(role) }
    }

    private var exposesInteractiveTextArea: Bool {
        guard !exposesTextArea else { return true }
        guard let textStorage, textStorage.length > 0 else { return false }
        var hasLink = false
        textStorage.enumerateAttribute(.link, in: NSRange(location: 0, length: textStorage.length)) { value, _, stop in
            guard value != nil else { return }
            hasLink = true
            stop.pointee = true
        }
        return hasLink
    }

    public func textViewDidChangeSelection(_: Notification) {
        synchronizeTableSelection()
        onSelectionChanged?()
    }

    private func synchronizeTableSelection(forceFocused: Bool = false) {
        let selected = selectedRange()
        let children = Array(zip(tableViewports.map(\.textView), tableRanges)) + Array(zip(codeViewports.map(\.textView), codeRanges))
        for (child, range) in children {
            guard forceFocused || window?.firstResponder !== child else { continue }
            let overlap = NSIntersectionRange(selected, range)
            let childRange = overlap.length > 0
                ? NSRange(location: overlap.location - range.location, length: overlap.length)
                : NSRange(location: 0, length: 0)
            if child.selectedRange() != childRange {
                child.setSelectedRange(childRange)
            }
        }
    }

    public override func mouseDown(with event: NSEvent) {
        if event.clickCount == 1, event.modifierFlags.intersection([.shift, .command, .option]).isEmpty,
           let url = (layoutManager as? MarkdownTextLayoutManager)?.footnoteCardLink(
               at: convert(event.locationInWindow, from: nil), origin: textContainerOrigin, onlyPadding: true
           ) {
            _ = handleFootnoteLink(url)
            return
        }
        if let range = embeddedSelectionRange {
            embeddedDragAnchor = range.location + insertionIndex(at: convert(event.locationInWindow, from: nil))
        }
        draggingThroughParent = false
        super.mouseDown(with: event)
        embeddedDragAnchor = nil
        draggingThroughParent = false
    }

    public override func mouseDragged(with event: NSEvent) {
        guard let parent = embeddedSelectionParent, let viewport = embeddedSelectionViewport,
              let range = embeddedSelectionRange, let anchor = embeddedDragAnchor,
              draggingThroughParent || !viewport.bounds.contains(viewport.convert(event.locationInWindow, from: nil)) else {
            super.mouseDragged(with: event)
            return
        }
        draggingThroughParent = true
        let viewportPoint = viewport.convert(event.locationInWindow, from: nil)
        let target = viewport.bounds.contains(viewportPoint)
            ? range.location + insertionIndex(at: convert(event.locationInWindow, from: nil))
            : parent.insertionIndex(atWindowPoint: event.locationInWindow)
        parent.setEmbeddedSelection(NSRange(location: min(anchor, target), length: abs(target - anchor)))
    }

    public override func mouseUp(with event: NSEvent) {
        super.mouseUp(with: event)
        if draggingThroughParent { embeddedSelectionParent?.finishEmbeddedSelectionDrag() }
    }

    func insertionIndex(atWindowPoint point: NSPoint) -> Int {
        insertionIndex(at: convert(point, from: nil))
    }

    func setEmbeddedSelection(_ range: NSRange) {
        synchronizingEmbeddedSelection = true
        setSelectedRange(range)
        synchronizeTableSelection(forceFocused: true)
        synchronizingEmbeddedSelection = false
        onSelectionChanged?()
    }

    func finishEmbeddedSelectionDrag() { window?.makeFirstResponder(self) }

    private func insertionIndex(at point: NSPoint) -> Int {
        let length = (string as NSString).length
        let index = characterIndexForInsertion(at: point)
        guard index != NSNotFound else { return point.y < textContainerOrigin.y ? 0 : length }
        return min(length, max(0, index))
    }

    private func updateCodeTrackingAreas(_ layouts: [MarkdownCodeBlockLayout], force: Bool) {
        let rects = layouts.map { $0.frame.offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y) }
        guard force || rects != codeTrackingRects else { return }
        for area in codeTrackingAreas {
            removeTrackingArea(area)
        }
        codeTrackingAreas.removeAll(keepingCapacity: true)
        codeTrackingRects = rects
        let pointer = window.map { convert($0.mouseLocationOutsideOfEventStream, from: nil) }
        for (header, rect) in zip(codeHeaders, rects) {
            let pointerIsInside = pointer.map { rect.intersection(visibleRect).contains($0) } == true
            header.isCodeHovered = window?.isKeyWindow == true && pointerIsInside
            let area = NSTrackingArea(
                rect: rect,
                options: [.mouseEnteredAndExited, .activeInKeyWindow, .enabledDuringMouseDrag],
                owner: header
            )
            addTrackingArea(area)
            codeTrackingAreas.append(area)
        }
    }

    public override func draw(_ dirtyRect: NSRect) {
        prepareTables()
        let layouts = updateCodeHeaders()
        updateCodeViewports(layouts)
        for layout in layouts {
            let frame = layout.frame.offsetBy(dx: textContainerOrigin.x, dy: textContainerOrigin.y)
            let rect = layout.block.isSnippet ? frame : frame.insetBy(dx: 0.5, dy: 0.5)
            guard rect.intersects(dirtyRect) else { continue }
            let radius = MarkdownTextLayoutManager.codeCornerRadius
            let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
            if layout.block.isSnippet {
                MarkdownStyle.controlBackground.setFill()
                path.fill()
                continue
            }
            NSGraphicsContext.saveGraphicsState()
            path.addClip()
            let headerRect = NSRect(
                x: rect.minX,
                y: rect.minY,
                width: rect.width,
                height: MarkdownTextLayoutManager.codeHeaderHeight
            )
            MarkdownStyle.codeHeader.setFill()
            NSBezierPath(rect: headerRect).fill()
            if !layout.block.isCollapsed {
                let bodyRect = NSRect(x: rect.minX, y: headerRect.maxY, width: rect.width,
                                      height: max(0, rect.maxY - headerRect.maxY))
                MarkdownStyle.codeBackground.setFill()
                NSBezierPath(rect: bodyRect).fill()
            }
            NSGraphicsContext.restoreGraphicsState()
            MarkdownStyle.inlineCodeBorder.setStroke()
            path.lineWidth = 1
            path.stroke()
            guard !layout.block.isCollapsed else { continue }
            let divider = NSBezierPath()
            divider.move(to: NSPoint(x: rect.minX, y: rect.minY + MarkdownTextLayoutManager.codeHeaderHeight))
            divider.line(to: NSPoint(x: rect.maxX, y: rect.minY + MarkdownTextLayoutManager.codeHeaderHeight))
            divider.lineWidth = 1
            divider.stroke()
        }
        drawMarkdownDecorations(in: dirtyRect)
        super.draw(dirtyRect)
    }

    public func textView(_: NSTextView, clickedOnLink link: Any, at _: Int) -> Bool {
        let url: URL?
        if let value = link as? URL {
            url = value
        } else if let value = link as? String {
            url = URL(string: value)
        } else {
            url = nil
        }
        guard let url else { return false }
        if handleFootnoteLink(url) { return true }
        onOpenLink?(url)
        return true
    }
}
