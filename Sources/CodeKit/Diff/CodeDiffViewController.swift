import AppKit
import Hugeicons
import ThemeKit

/// A diff: its files under headers that fold them, their lines numbered and highlighted, in one
/// column or the old beside the new.
@MainActor
public final class CodeDiffViewController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    /// How the diff takes its place.
    public enum Presentation: Sendable {
        /// It scrolls in the room it is given, a map of the changes beside it.
        case pane
        /// It is a part of a page, as tall as its rows, which the page scrolls. The unchanged
        /// lines a hunk leaves out are counted, and open when they are known.
        case embedded
    }

    public private(set) var contentHeight: CGFloat = 0
    public var onContentHeightChange: (@MainActor (CGFloat) -> Void)? {
        didSet { onContentHeightChange?(contentHeight) }
    }
    public var backgroundColor: NSColor = .windowTextBackground {
        didSet {
            guard isViewLoaded else { return }
            updateBackgroundColor()
        }
    }

    /// The language every file is highlighted in, rather than its name's.
    public var language: String?

    private var shownLanguage: String?
    private let presentation: Presentation
    private let scrollView: NSScrollView
    private let tableView = CodeDiffTableView()
    private let afterScrollView: NSScrollView
    private let afterTableView = CodeDiffTableView()
    private let splitDivider = NSBox()
    private let emptyLabel = NSTextField(labelWithString: "")
    private let highlighter = CodeHighlighter(fontSize: 13)
    private let changeMap = CodeDiffChangeMap()
    private var document = CodeDiffDocument(files: [])
    private var rows: [CodeDiffRow] = []
    private var patch: String?
    private var fileName: String?
    private var diffLayout: CodeDiffLayout = .split
    private var showsFileHeaders = true
    private var collapsedFiles: Set<Int> = []
    private var openGaps: Set<CodeDiffRow.Gap> = []
    private var revision: UInt64 = 0
    private var parseTask: Task<Void, Never>?
    private var parseWork: Task<CodeDiffDocument, Never>?
    private var projectionTask: Task<Void, Never>?
    private var projectionWork: Task<[CodeDiffRow], Never>?
    private var projectionRevision: UInt64 = 0
    private var isLoadingDocument = false
    private var maximumColumns = 0
    private var synchronizingScroll = false
    private var synchronizingSelection = false
    private var layingOutContent = false
    private(set) var isParsing = false

    public init(presentation: Presentation = .pane) {
        self.presentation = presentation
        scrollView = presentation == .pane ? NSScrollView() : CodeDiffPageScrollView()
        afterScrollView = presentation == .pane ? NSScrollView() : CodeDiffPageScrollView()
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    public override func loadView() {
        let root = CodeDiffRootView()
        root.backgroundColor = backgroundColor
        root.onLayout = { [weak self] in self?.layoutContent() }
        view = root
        for table in [tableView, afterTableView] {
            table.headerView = nil
            table.intercellSpacing = .zero
            table.backgroundColor = backgroundColor
            table.allowsMultipleSelection = true
            table.columnAutoresizingStyle = .noColumnAutoresizing
            table.style = .plain
            table.dataSource = self
            table.delegate = self
            guard presentation == .embedded else { continue }
            table.selectionHighlightStyle = .none
        }
        tableView.setAccessibilityIdentifier("code.diff.table")
        afterTableView.setAccessibilityIdentifier("code.diff.after.table")
        tableView.onCopy = { [weak self] in
            guard let self else { return }
            copySelectedRows(in: tableView)
        }
        afterTableView.onCopy = { [weak self] in
            guard let self else { return }
            copySelectedRows(in: afterTableView)
        }
        for identifier in ["before", "after"] {
            let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier(identifier))
            column.minWidth = 100
            column.resizingMask = []
            tableView.addTableColumn(column)
        }
        tableView.tableColumns[1].isHidden = true
        let afterColumn = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("after"))
        afterColumn.minWidth = 100
        afterColumn.resizingMask = []
        afterTableView.addTableColumn(afterColumn)
        scrollView.documentView = tableView
        afterScrollView.documentView = afterTableView
        for scroll in [scrollView, afterScrollView] {
            scroll.hasVerticalScroller = presentation == .pane
            scroll.hasHorizontalScroller = true
            scroll.autohidesScrollers = true
            scroll.drawsBackground = false
            scroll.borderType = .noBorder
            scroll.contentView.postsBoundsChangedNotifications = true
            NotificationCenter.default.addObserver(self, selector: #selector(scrollBoundsChanged(_:)),
                                                   name: NSView.boundsDidChangeNotification, object: scroll.contentView)
        }
        afterScrollView.isHidden = true
        splitDivider.boxType = .separator
        splitDivider.isHidden = true
        emptyLabel.alignment = .center
        emptyLabel.textColor = .textSecondary
        emptyLabel.font = .app(ofSize: 13)
        emptyLabel.isSelectable = true
        changeMap.onSelectRow = { [weak self] row in self?.tableView.scrollRowToVisible(row) }
        for child in [scrollView, afterScrollView, splitDivider, emptyLabel, changeMap] { view.addSubview(child) }
        NotificationCenter.default.addObserver(self, selector: #selector(typographyDidChange), name: ThemeTypography.didChange, object: nil)
    }

    /// Draws the rows in the new text size, the ones that were in sight still there.
    @objc private func typographyDidChange() {
        emptyLabel.font = .app(ofSize: 13)
        let clip = scrollView.contentView, read = clip.bounds.minY / max(1, contentHeight)
        applyRows()
        for table in [tableView, afterTableView] { table.layoutSubtreeIfNeeded() }
        restoreScrollPositions(before: NSPoint(x: clip.bounds.minX, y: read * contentHeight),
                               after: NSPoint(x: afterScrollView.contentView.bounds.minX, y: read * contentHeight))
    }

    private static var lineHeight: CGFloat { ThemeTypography.scaled(22) }

    private static func height(of row: CodeDiffRow) -> CGFloat {
        row.kind == .file ? 36 : lineHeight
    }

    /// Shows a diff already read, at once.
    public func configure(document: CodeDiffDocument, layout: CodeDiffLayout = .split, showsFileHeaders: Bool = false) {
        loadViewIfNeeded()
        let isShown = !isParsing && diffLayout == layout && self.showsFileHeaders == showsFileHeaders && shownLanguage == language
        guard self.document != document || !isShown else { return }
        if self.document != document {
            cancelWork()
            patch = nil
            fileName = nil
            collapsedFiles.removeAll()
            openGaps.removeAll()
            isLoadingDocument = false
            self.document = document
            maximumColumns = document.maximumColumns
        }
        isParsing = false
        shownLanguage = language
        diffLayout = layout
        self.showsFileHeaders = showsFileHeaders
        rows = projectedRows()
        applyRows()
    }

    public func configure(patch: String, layout: CodeDiffLayout = .split, showsFileHeaders: Bool = true, fileName: String? = nil) {
        loadViewIfNeeded()
        let contentChanged = self.patch != patch || self.fileName != fileName
        let layoutChanged = diffLayout != layout || self.showsFileHeaders != showsFileHeaders
        guard contentChanged || layoutChanged else { return }
        diffLayout = layout
        self.showsFileHeaders = showsFileHeaders
        if !contentChanged {
            if !isLoadingDocument { reloadRows() }
            return
        }
        self.patch = patch
        self.fileName = fileName
        collapsedFiles.removeAll()
        openGaps.removeAll()
        parseTask?.cancel()
        parseWork?.cancel()
        projectionTask?.cancel()
        projectionWork?.cancel()
        rows.removeAll(keepingCapacity: true)
        updateContentHeight()
        tableView.reloadData()
        afterTableView.reloadData()
        revision &+= 1
        let expected = revision
        isParsing = true
        isLoadingDocument = true
        emptyLabel.stringValue = "Preparing preview…"
        emptyLabel.isHidden = false
        scrollView.isHidden = true
        afterScrollView.isHidden = true
        splitDivider.isHidden = true
        changeMap.isHidden = true
        let work = Task.detached(priority: .userInitiated) { CodeDiffDocument.parse(patch) }
        parseWork = work
        parseTask = Task { [weak self] in
            let parsed = await work.value
            guard let self, !Task.isCancelled, revision == expected else { return }
            document = parsed
            isLoadingDocument = false
            maximumColumns = parsed.maximumColumns
            reloadRows(resettingScroll: true)
        }
    }

    private func cancelWork() {
        revision &+= 1
        parseTask?.cancel()
        parseWork?.cancel()
        projectionTask?.cancel()
        projectionWork?.cancel()
        parseTask = nil
        parseWork = nil
        projectionTask = nil
        projectionWork = nil
    }

    public func invalidate() {
        cancelWork()
        patch = nil
        fileName = nil
        collapsedFiles.removeAll()
        openGaps.removeAll()
        isParsing = false
        isLoadingDocument = false
        rows.removeAll(keepingCapacity: true)
        updateContentHeight()
        if isViewLoaded { applyRows() }
    }

    public func numberOfRows(in tableView: NSTableView) -> Int { rows.count }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard rows.indices.contains(row) else { return nil }
        let model = rows[row]
        let isRight = tableColumn?.identifier.rawValue == "after"
        if model.kind == .file {
            if isRight { return nil }
            let identifier = NSUserInterfaceItemIdentifier("diff.file")
            let cell = tableView.makeView(withIdentifier: identifier, owner: nil) as? CodeDiffFileCell ?? CodeDiffFileCell()
            cell.identifier = identifier
            let file = document.files[model.fileIndex]
            cell.configure(title: file.title, additions: file.additions, deletions: file.deletions, collapsed: collapsedFiles.contains(model.fileIndex))
            cell.onToggle = { [weak self] in self?.toggleFile(model.fileIndex) }
            return cell
        }
        let identifier = NSUserInterfaceItemIdentifier("diff.line")
        let cell = tableView.makeView(withIdentifier: identifier, owner: nil) as? CodeDiffLineCell ?? CodeDiffLineCell()
        cell.identifier = identifier
        if model.kind != .line {
            cell.configureMetadata(isRight ? "" : model.title, isHunk: model.kind == .hunk)
            cell.onOpen = model.gap.map { gap in { [weak self] in self?.open(gap) } }
            return cell
        }
        let line = isRight ? model.right : model.left
        let changedRange = isRight ? model.rightChange : model.leftChange
        let file = document.files[model.fileIndex]
        let path = isRight ? file.newPath : file.oldPath == "/dev/null" ? file.newPath : file.oldPath
        let language = language ?? SourceDocument.language(fileName: path.isEmpty ? fileName ?? "" : path)
        cell.configure(line: line, split: diffLayout == .split, isRight: isRight, embedded: presentation == .embedded, highlighter: highlighter, language: language, changedRange: changedRange)
        return cell
    }

    public func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        guard rows.indices.contains(row) else { return nil }
        let view = CodeDiffRowView()
        view.row = rows[row]
        view.isRight = tableView === afterTableView
        view.isEmbedded = presentation == .embedded
        view.isSplit = diffLayout == .split
        view.backgroundColor = backgroundColor
        return view
    }

    public func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat { Self.height(of: rows[row]) }

    public func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool { rows[row].kind != .file }

    public func tableViewSelectionDidChange(_ notification: Notification) {
        guard diffLayout == .split, !synchronizingSelection,
              let source = notification.object as? NSTableView,
              source === tableView || source === afterTableView else { return }
        let target = source === tableView ? afterTableView : tableView
        guard target.selectedRowIndexes != source.selectedRowIndexes else { return }
        synchronizingSelection = true
        defer { synchronizingSelection = false }
        target.selectRowIndexes(source.selectedRowIndexes, byExtendingSelection: false)
    }

    @objc private func scrollBoundsChanged(_ notification: Notification) {
        guard diffLayout == .split, !isParsing, !layingOutContent, !synchronizingScroll,
              let source = notification.object as? NSClipView else { return }
        let target = source === scrollView.contentView ? afterScrollView : scrollView
        guard target.contentView.bounds.origin.y != source.bounds.origin.y else { return }
        synchronizingScroll = true
        defer { synchronizingScroll = false }
        let origin = NSPoint(x: target.contentView.bounds.origin.x, y: source.bounds.origin.y)
        target.contentView.scroll(to: origin)
        target.reflectScrolledClipView(target.contentView)
    }

    private func toggleFile(_ index: Int) {
        if !collapsedFiles.insert(index).inserted { collapsedFiles.remove(index) }
        reloadRows()
    }

    /// Shows the unchanged lines a row counts.
    private func open(_ gap: CodeDiffRow.Gap) {
        openGaps.insert(gap)
        reloadRows()
    }

    private func projectedRows() -> [CodeDiffRow] {
        CodeDiffRow.rows(
            document: document, split: diffLayout == .split, collapsedFiles: collapsedFiles,
            showsFileHeaders: showsFileHeaders, hunkHeaders: .unmodified(open: openGaps)
        )
    }

    private func reloadRows(resettingScroll: Bool = false) {
        if presentation == .embedded {
            rows = projectedRows()
            isParsing = false
            applyRows()
            return
        }
        projectionTask?.cancel()
        projectionWork?.cancel()
        projectionRevision &+= 1
        let expectedProjection = projectionRevision
        let expectedContent = revision
        let document = document
        let split = diffLayout == .split
        let collapsed = collapsedFiles
        let headers = showsFileHeaders
        let origin = resettingScroll ? NSPoint.zero : scrollView.contentView.bounds.origin
        let afterOrigin = resettingScroll ? NSPoint.zero : afterScrollView.contentView.bounds.origin
        isParsing = true
        emptyLabel.stringValue = "Preparing preview…"
        emptyLabel.isHidden = false
        scrollView.isHidden = true
        afterScrollView.isHidden = true
        splitDivider.isHidden = true
        changeMap.isHidden = true
        let work = Task.detached(priority: .userInitiated) {
            CodeDiffRow.rows(document: document, split: split, collapsedFiles: collapsed, showsFileHeaders: headers)
        }
        projectionWork = work
        projectionTask = Task { [weak self] in
            let projected = await work.value
            guard let self, !Task.isCancelled, revision == expectedContent, projectionRevision == expectedProjection else { return }
            rows = projected
            isParsing = false
            applyRows()
            restoreScrollPositions(before: origin, after: afterOrigin)
        }
    }

    private func applyRows() {
        updateContentHeight()
        for table in [tableView, afterTableView] { table.rowHeight = Self.lineHeight }
        tableView.reloadData()
        afterTableView.reloadData()
        scrollView.isHidden = rows.isEmpty
        afterScrollView.isHidden = rows.isEmpty || diffLayout != .split
        splitDivider.isHidden = afterScrollView.isHidden
        emptyLabel.isHidden = !rows.isEmpty
        emptyLabel.stringValue = "No diff content is available for this file."
        changeMap.rows = rows
        changeMap.isHidden = presentation == .embedded || rows.isEmpty || !rows.contains { $0.left?.kind == .deletion || $0.left?.kind == .addition || $0.right?.kind == .addition }
        layoutContent()
    }

    private func updateContentHeight() {
        let height = rows.reduce(CGFloat.zero) { $0 + Self.height(of: $1) }
        guard contentHeight != height else { return }
        contentHeight = height
        onContentHeightChange?(height)
    }

    private func updateBackgroundColor() {
        (view as? CodeDiffRootView)?.backgroundColor = backgroundColor
        for table in [tableView, afterTableView] {
            table.backgroundColor = backgroundColor
            table.enumerateAvailableRowViews { row, _ in
                row.backgroundColor = self.backgroundColor
                row.needsDisplay = true
            }
            table.needsDisplay = true
        }
    }

    private func layoutContent() {
        guard isViewLoaded, !layingOutContent else { return }
        layingOutContent = true
        defer { layingOutContent = false }
        let beforeOrigin = scrollView.contentView.bounds.origin
        let afterOrigin = afterScrollView.contentView.bounds.origin
        let mapWidth: CGFloat = changeMap.isHidden ? 0 : 10
        let availableWidth = max(0, view.bounds.width - mapWidth)
        let split = diffLayout == .split
        let beforeWidth = split ? max(0, floor((availableWidth - 1) / 2)) : availableWidth
        if presentation == .pane {
            scrollView.hasVerticalScroller = !split
            scrollView.autohidesScrollers = !split
            afterScrollView.autohidesScrollers = false
        }
        scrollView.frame = NSRect(x: 0, y: 0, width: beforeWidth, height: view.bounds.height)
        afterScrollView.frame = NSRect(x: beforeWidth + 1, y: 0, width: max(0, availableWidth - beforeWidth - 1), height: view.bounds.height)
        splitDivider.frame = NSRect(x: beforeWidth, y: 0, width: 1, height: view.bounds.height)
        changeMap.frame = NSRect(x: availableWidth, y: 0, width: mapWidth, height: view.bounds.height)
        emptyLabel.frame = NSRect(x: 16, y: max(16, view.bounds.midY - 20), width: max(0, view.bounds.width - 32), height: 40)
        let column = ("0" as NSString).size(withAttributes: [.font: CodeFont.code(ofSize: 13)]).width
        let gutter = CodeDiffLineCell.gutter(split: split, embedded: presentation == .embedded)
        let minimum = CGFloat(maximumColumns) * column + gutter
        let beforeDocumentWidth = max(scrollView.contentSize.width, minimum)
        let afterDocumentWidth = max(afterScrollView.contentSize.width, minimum)
        tableView.tableColumns[0].width = beforeDocumentWidth
        tableView.frame.size.width = beforeDocumentWidth
        afterTableView.tableColumns[0].width = afterDocumentWidth
        afterTableView.frame.size.width = afterDocumentWidth
        restoreScrollPositions(before: beforeOrigin, after: afterOrigin)
    }

    private func restoreScrollPositions(before: NSPoint, after: NSPoint) {
        let wasSynchronizing = synchronizingScroll
        synchronizingScroll = true
        defer { synchronizingScroll = wasSynchronizing }
        scrollView.contentView.scroll(to: before)
        scrollView.reflectScrolledClipView(scrollView.contentView)
        afterScrollView.contentView.scroll(to: NSPoint(x: after.x, y: scrollView.contentView.bounds.origin.y))
        afterScrollView.reflectScrolledClipView(afterScrollView.contentView)
    }

    private func copySelectedRows(in source: NSTableView) {
        let selected = source.selectedRowIndexes.compactMap { index -> String? in
            guard rows.indices.contains(index) else { return nil }
            let row = rows[index]
            if row.kind != .line { return row.title }
            if diffLayout == .split {
                return [row.left?.content, row.right?.content].compactMap { $0 }.joined(separator: "\t")
            }
            return row.left?.content
        }.joined(separator: "\n")
        guard !selected.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(selected, forType: .string)
    }
}

@MainActor
private final class CodeDiffTableView: NSTableView {
    var onCopy: (() -> Void)?
    @objc func copy(_ sender: Any?) { onCopy?() }
}

/// Scrolls sideways and leaves the rest to the page.
@MainActor
private final class CodeDiffPageScrollView: NSScrollView {
    override func scrollWheel(with event: NSEvent) {
        if abs(event.scrollingDeltaY) > abs(event.scrollingDeltaX), !event.modifierFlags.contains(.shift) {
            nextResponder?.scrollWheel(with: event)
        } else {
            super.scrollWheel(with: event)
        }
    }
}

@MainActor
private final class CodeDiffRootView: NSView {
    var onLayout: (() -> Void)?
    var backgroundColor: NSColor = .windowTextBackground {
        didSet { needsDisplay = true }
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        clipsToBounds = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var isFlipped: Bool { true }
    override var wantsDefaultClipping: Bool { true }
    override func layout() { super.layout(); onLayout?() }
    override func draw(_ dirtyRect: NSRect) {
        backgroundColor.setFill()
        dirtyRect.intersection(bounds).fill()
    }
}

@MainActor
private final class CodeDiffLineCell: NSTableCellView {
    private let numbers = NSTextField(labelWithString: "")
    private let content = NSTextField(labelWithString: "")
    private var gutter: CGFloat = 54

    /// Opens the lines this row counts, making all of it a button.
    var onOpen: (() -> Void)? {
        didSet {
            content.isSelectable = onOpen == nil
            setAccessibilityElement(onOpen != nil)
            setAccessibilityRole(onOpen == nil ? .cell : .button)
            setAccessibilityLabel(onOpen == nil ? nil : "Show \(content.stringValue)")
            window?.invalidateCursorRects(for: self)
        }
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        let hit = super.hitTest(point)
        return onOpen == nil || hit == nil ? hit : self
    }

    override func mouseDown(with event: NSEvent) {
        if let onOpen { onOpen() } else { super.mouseDown(with: event) }
    }

    override func resetCursorRects() {
        super.resetCursorRects()
        if onOpen != nil { addCursorRect(bounds, cursor: .pointingHand) }
    }

    override func accessibilityPerformPress() -> Bool {
        onOpen?()
        return onOpen != nil
    }

    static func gutter(split: Bool, embedded: Bool) -> CGFloat { ThemeTypography.scaled(embedded ? 52 : split ? 54 : 88) }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        numbers.textColor = .textSecondary
        numbers.alignment = .right
        content.isSelectable = true
        content.lineBreakMode = .byClipping
        content.maximumNumberOfLines = 1
        addSubview(numbers)
        addSubview(content)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(line: CodeDiffDocument.Line?, split: Bool, isRight: Bool, embedded: Bool, highlighter: CodeHighlighter, language: String?, changedRange: NSRange?) {
        gutter = Self.gutter(split: split, embedded: embedded)
        numbers.font = .appMonospacedDigit(ofSize: 11, weight: .regular)
        numbers.textColor = .textSecondary
        onOpen = nil
        guard let line else { numbers.stringValue = ""; content.stringValue = ""; return }
        let marker = line.kind == .addition ? "+" : line.kind == .deletion ? "−" : " "
        if embedded {
            let number = split && !isRight ? line.oldNumber : line.newNumber ?? line.oldNumber
            numbers.stringValue = number.map(String.init) ?? ""
            numbers.textColor = switch line.kind {
            case .addition: .hueGreen
            case .deletion: .hueRed
            case .context, .annotation: .textTertiary
            }
        } else if split { numbers.stringValue = "\(isRight ? line.newNumber.map(String.init) ?? "" : line.oldNumber.map(String.init) ?? "")  \(marker)" }
        else { numbers.stringValue = "\(line.oldNumber.map(String.init) ?? "")  \(line.newNumber.map(String.init) ?? "")  \(marker)" }
        let text = NSMutableAttributedString(attributedString: highlighter.attributedString(code: line.content, language: language))
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byClipping
        style.tabStops = []
        style.defaultTabInterval = ("    " as NSString).size(withAttributes: [.font: CodeFont.code(ofSize: 13)]).width
        text.addAttribute(.paragraphStyle, value: style, range: NSRange(location: 0, length: text.length))
        if let changedRange, changedRange.length > 0, NSMaxRange(changedRange) <= text.length {
            let color = line.kind == .addition ? NSColor.hueGreen : NSColor.hueRed
            text.addAttribute(.backgroundColor, value: color.withAlphaComponent(0.18), range: changedRange)
        }
        content.attributedStringValue = text
        setAccessibilityLabel("\(numbers.stringValue) \(embedded ? marker + " " : "")\(line.content)")
        needsLayout = true
    }

    func configureMetadata(_ text: String, isHunk: Bool) {
        gutter = 14
        numbers.stringValue = ""
        content.attributedStringValue = NSAttributedString(string: text, attributes: [.font: CodeFont.code(ofSize: 11), .foregroundColor: isHunk ? NSColor.textSecondary : NSColor.textTertiary])
        needsLayout = true
    }

    override func layout() {
        super.layout()
        let numberHeight = ThemeTypography.scaled(16), height = ThemeTypography.scaled(18)
        numbers.frame = NSRect(x: 4, y: max(0, (bounds.height - numberHeight) / 2), width: max(0, gutter - 12), height: numberHeight)
        content.frame = NSRect(x: gutter, y: max(0, (bounds.height - height) / 2), width: max(0, bounds.width - gutter - 12), height: height)
    }
}

@MainActor
private final class CodeDiffFileCell: NSTableCellView {
    private let button = NSButton(title: "", target: nil, action: nil)
    var onToggle: (() -> Void)?

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        button.isBordered = false
        button.alignment = .left
        button.lineBreakMode = .byTruncatingMiddle
        button.target = self
        button.action = #selector(toggle)
        addSubview(button)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String, additions: Int, deletions: Int, collapsed: Bool) {
        button.font = .app(ofSize: 12, weight: .medium)
        button.title = title + "   +\(additions) −\(deletions)"
        button.image = .hugeiconTemplate(collapsed ? .arrowRight01 : .arrowDown01, size: 12)
        button.imagePosition = .imageLeading
        button.setAccessibilityLabel(title)
        button.setAccessibilityValue(collapsed ? "Collapsed" : "Expanded")
    }

    override func layout() { super.layout(); button.frame = bounds.insetBy(dx: 12, dy: 4) }
    @objc private func toggle() { onToggle?() }
}

@MainActor
private final class CodeDiffRowView: NSTableRowView {
    var row: CodeDiffRow?
    var isRight = false
    var isEmbedded = false
    var isSplit = false

    override func drawBackground(in dirtyRect: NSRect) {
        backgroundColor.setFill()
        dirtyRect.fill()
        guard let row else { return }
        if row.kind == .file || row.kind == .hunk || row.kind == .unmodified {
            NSColor.textPrimary.withAlphaComponent(row.kind == .file ? 0.04 : 0.025).setFill()
            dirtyRect.fill()
            return
        }
        func fill(_ line: CodeDiffDocument.Line?, rect: NSRect) {
            guard let kind = line?.kind, kind == .addition || kind == .deletion else { return }
            let color = kind == .addition ? NSColor.hueGreen : NSColor.hueRed
            color.withAlphaComponent(0.09).setFill()
            rect.intersection(dirtyRect).fill()
            guard isEmbedded else { return }
            color.setFill()
            NSRect(x: rect.minX, y: rect.minY, width: 3, height: rect.height).intersection(dirtyRect).fill()
        }
        let line = isRight ? row.right : row.left
        fill(line, rect: bounds)
        if isEmbedded, isSplit, row.kind == .line, line == nil { drawHatching(in: dirtyRect) }
    }

    /// Slants across the side that has no line here, running on from row to row.
    private func drawHatching(in dirtyRect: NSRect) {
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        dirtyRect.intersection(bounds).clip()
        let spacing: CGFloat = 8
        let phase = spacing - frame.minY.truncatingRemainder(dividingBy: spacing)
        let path = NSBezierPath()
        var x = floor(dirtyRect.minX / spacing) * spacing - spacing + phase
        while x < dirtyRect.maxX + bounds.height + spacing {
            path.move(to: NSPoint(x: x, y: bounds.minY))
            path.line(to: NSPoint(x: x - bounds.height, y: bounds.maxY))
            x += spacing
        }
        NSColor.textPrimary.withAlphaComponent(0.06).setStroke()
        path.stroke()
    }
}

@MainActor
private final class CodeDiffChangeMap: NSView {
    private var changes: [(row: Int, mask: Int)] = []
    private var cachedHeight: CGFloat = -1
    private var bins: [Int] = []
    var rows: [CodeDiffRow] = [] {
        didSet {
            changes = rows.enumerated().compactMap { index, row in
                let mask = (row.left?.kind == .deletion ? 1 : 0)
                    | (row.right?.kind == .addition || row.left?.kind == .addition ? 2 : 0)
                return mask == 0 ? nil : (index, mask)
            }
            cachedHeight = -1
            needsDisplay = true
        }
    }
    var onSelectRow: ((Int) -> Void)?
    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        guard !rows.isEmpty, bounds.height > 0 else { return }
        if cachedHeight != bounds.height {
            cachedHeight = bounds.height
            bins = Array(repeating: 0, count: max(1, Int(ceil(bounds.height))))
            for change in changes {
                let index = min(bins.count - 1, change.row * bins.count / rows.count)
                bins[index] |= change.mask
            }
        }
        for (index, mask) in bins.enumerated() where mask != 0 {
            let color = mask == 3 ? NSColor.hueOrange : mask == 2 ? NSColor.hueGreen : NSColor.hueRed
            color.withAlphaComponent(0.65).setFill()
            NSRect(x: 2, y: CGFloat(index), width: max(0, bounds.width - 4), height: 2).fill()
        }
    }

    override func mouseDown(with event: NSEvent) {
        guard !rows.isEmpty, bounds.height > 0 else { return }
        let point = convert(event.locationInWindow, from: nil)
        let row = min(rows.count - 1, max(0, Int(point.y / bounds.height * CGFloat(rows.count))))
        onSelectRow?(row)
    }
}
