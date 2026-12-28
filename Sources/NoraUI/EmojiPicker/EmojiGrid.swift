import AppKit
import SwiftUI
import ThemeKit

/// Emoji Mart's measures.
enum EmojiMetrics {
    static let perLine = 9
    static let button: CGFloat = 36
    static let emoji: CGFloat = 24
    static let heading: CGFloat = 30
    static let padding: CGFloat = 12
    static let scroller: CGFloat = 16
    static let height: CGFloat = 435
    static let width = padding + CGFloat(perLine) * button + scroller
}

/// Drives the grid from outside it: where the tabs go, and what the arrows and Return do.
@MainActor
final class EmojiGridHandle {
    fileprivate weak var grid: EmojiGridView?

    func scroll(to category: String) { grid?.scroll(to: category) }
}

/// The emoji by category in rows of nine. The two thousand cells are an AppKit collection, which
/// makes only those in sight and uses them again.
struct EmojiGrid: NSViewRepresentable {
    let categories: [EmojiCategory]
    let handle: EmojiGridHandle
    /// Points at the first one from the start, so Return takes it, as while searching.
    let startsAtFirst: Bool
    let onCategory: (String) -> Void
    let onSelect: (Emoji) -> Void

    func makeNSView(context _: Context) -> EmojiGridView { EmojiGridView() }

    func updateNSView(_ view: EmojiGridView, context _: Context) {
        handle.grid = view
        view.onSelect = onSelect
        view.onCategory = onCategory
        view.show(categories, startsAtFirst: startsAtFirst)
    }
}

final class EmojiGridView: NSScrollView, NSCollectionViewDataSource {
    var onSelect: (Emoji) -> Void = { _ in }
    var onCategory: (String) -> Void = { _ in }

    private(set) var categories: [EmojiCategory] = []
    let collection = NSCollectionView()
    private let tooltip = TooltipPopup()
    private var keys: Any?
    private var current: String?
    /// The emoji the pointer or the arrows are on, which Return takes.
    private(set) var pointed: IndexPath?

    init() {
        super.init(frame: .zero)
        let layout = NSCollectionViewFlowLayout()
        layout.itemSize = NSSize(width: EmojiMetrics.button, height: EmojiMetrics.button)
        layout.minimumInteritemSpacing = 0
        layout.minimumLineSpacing = 0
        layout.headerReferenceSize = NSSize(width: 0, height: EmojiMetrics.heading)
        layout.sectionHeadersPinToVisibleBounds = true
        layout.sectionInset = NSEdgeInsets(top: 0, left: EmojiMetrics.padding, bottom: 0, right: EmojiMetrics.scroller)
        collection.collectionViewLayout = layout
        collection.dataSource = self
        collection.isSelectable = false
        collection.backgroundColors = [.clear]
        collection.register(EmojiGridItem.self, forItemWithIdentifier: EmojiGridItem.identifier)
        collection.register(
            EmojiGridHeading.self, forSupplementaryViewOfKind: NSCollectionView.elementKindSectionHeader,
            withIdentifier: EmojiGridHeading.identifier
        )
        documentView = collection
        drawsBackground = false
        hasVerticalScroller = true
        contentView.postsBoundsChangedNotifications = true
        NotificationCenter.default.addObserver(self, selector: #selector(scrolled), name: NSView.boundsDidChangeNotification, object: contentView)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    /// Over the emoji whatever the system's setting: beside them it would leave room for eight in a row.
    override var scrollerStyle: NSScroller.Style {
        get { .overlay }
        set { super.scrollerStyle = .overlay }
    }

    func show(_ categories: [EmojiCategory], startsAtFirst: Bool) {
        guard categories != self.categories else { return }
        self.categories = categories
        pointed = nil
        current = nil
        tooltip.set(nil, for: self)
        collection.reloadData()
        contentView.scroll(to: .zero)
        reflectScrolledClipView(contentView)
        if startsAtFirst, categories.first?.emojis.isEmpty == false { point(at: IndexPath(item: 0, section: 0)) }
        // After SwiftUI's update, which this may run in and may not change what it reads.
        DispatchQueue.main.async { [weak self] in self?.scrolled() }
    }

    func scroll(to category: String) {
        guard let section = categories.firstIndex(where: { $0.id == category }) else { return }
        collection.layoutSubtreeIfNeeded()
        let end = max(0, top(of: categories.count) - contentView.bounds.height)
        contentView.scroll(to: NSPoint(x: 0, y: min(top(of: section), end)))
        reflectScrolledClipView(contentView)
        tell(category)
    }

    /// Where a category starts. Worked out rather than asked of its heading, which stands at the
    /// top of what is in sight while its category does.
    func top(of section: Int) -> CGFloat {
        categories.prefix(section).reduce(0) { height, category in
            let rows = (category.emojis.count + EmojiMetrics.perLine - 1) / EmojiMetrics.perLine
            return height + EmojiMetrics.heading + CGFloat(rows) * EmojiMetrics.button
        }
    }

    @objc private func scrolled() {
        let y = contentView.bounds.minY + 1
        guard let section = categories.indices.last(where: { top(of: $0) <= y }) ?? categories.indices.first else { return }
        // At the very end the last categories may be too short to reach the top.
        if let current, let shown = categories.firstIndex(where: { $0.id == current }), shown > section,
           contentView.bounds.maxY >= top(of: categories.count) - 1 { return }
        tell(categories[section].id)
    }

    private func tell(_ category: String) {
        guard category != current else { return }
        current = category
        onCategory(category)
    }

    // MARK: Pointing

    func point(at path: IndexPath?, showsName: Bool = false) {
        if let pointed, pointed != path { item(at: pointed)?.isPointed = false }
        pointed = path
        guard let path, let item = item(at: path) else { return tooltip.set(nil, for: self) }
        item.isPointed = true
        if showsName { tooltip.set(categories[path.section].emojis[path.item].name, for: item.view) }
    }

    fileprivate func left(_ item: EmojiGridItem) {
        tooltip.set(nil, for: item.view)
        if let pointed, self.item(at: pointed) === item { point(at: nil) }
    }

    fileprivate func pointer(on item: EmojiGridItem) {
        point(at: collection.indexPath(for: item), showsName: true)
    }

    private func item(at path: IndexPath) -> EmojiGridItem? {
        collection.item(at: path) as? EmojiGridItem
    }

    /// The emoji an arrow goes to from the one pointed at: along the row, or the nearest above or below.
    func path(from path: IndexPath?, _ key: Arrow) -> IndexPath? {
        guard let path else {
            guard key == .down || key == .right else { return nil }
            return categories.firstIndex { !$0.emojis.isEmpty }.map { IndexPath(item: 0, section: $0) }
        }
        let perLine = EmojiMetrics.perLine
        let count = categories[path.section].emojis.count
        let (row, column) = path.item.quotientAndRemainder(dividingBy: perLine)
        switch key {
        case .left:
            if path.item > 0 { return IndexPath(item: path.item - 1, section: path.section) }
            return section(before: path.section).map { IndexPath(item: categories[$0].emojis.count - 1, section: $0) }
        case .right:
            if path.item + 1 < count { return IndexPath(item: path.item + 1, section: path.section) }
            return section(after: path.section).map { IndexPath(item: 0, section: $0) }
        case .up:
            if row > 0 { return IndexPath(item: path.item - perLine, section: path.section) }
            guard let above = section(before: path.section) else { return nil }
            let last = categories[above].emojis.count - 1
            return IndexPath(item: min(last / perLine * perLine + column, last), section: above)
        case .down:
            if (row + 1) * perLine < count { return IndexPath(item: min(path.item + perLine, count - 1), section: path.section) }
            guard let below = section(after: path.section) else { return nil }
            return IndexPath(item: min(column, categories[below].emojis.count - 1), section: below)
        }
    }

    enum Arrow: UInt16 {
        case left = 123, right, down, up
    }

    private func section(before section: Int) -> Int? {
        categories.indices.prefix(section).last { !categories[$0].emojis.isEmpty }
    }

    private func section(after section: Int) -> Int? {
        categories.indices.dropFirst(section + 1).first { !categories[$0].emojis.isEmpty }
    }

    // MARK: Keys

    /// The keys go to the search field, which would take the arrows for its caret.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if let keys { NSEvent.removeMonitor(keys) }
        keys = nil
        guard window != nil else { return }
        keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === window, !event.isForInputMethod else { return event }
            return take(event) ? nil : event
        }
    }

    /// Whether the grid had use for a key.
    func take(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .control, .option, .shift]).isEmpty else { return false }
        if event.keyCode == 36 || event.keyCode == 76 {
            guard let pointed else { return false }
            onSelect(categories[pointed.section].emojis[pointed.item])
            return true
        }
        guard let arrow = Arrow(rawValue: event.keyCode) else { return false }
        // Left and right are the caret's while there is text to move it in.
        if arrow == .left || arrow == .right, let text = window?.firstResponder as? NSText, !text.string.isEmpty { return false }
        if let next = path(from: pointed, arrow) {
            reveal(next)
            point(at: next)
        } else if arrow == .up {
            point(at: nil)
        }
        return true
    }

    private func reveal(_ path: IndexPath) {
        let row = CGFloat(path.item / EmojiMetrics.perLine)
        let y = top(of: path.section) + EmojiMetrics.heading + row * EmojiMetrics.button
        let visible = contentView.bounds
        if y - EmojiMetrics.heading < visible.minY {
            contentView.scroll(to: NSPoint(x: 0, y: y - EmojiMetrics.heading))
        } else if y + EmojiMetrics.button > visible.maxY {
            contentView.scroll(to: NSPoint(x: 0, y: y + EmojiMetrics.button - visible.height))
        }
        reflectScrolledClipView(contentView)
        collection.layoutSubtreeIfNeeded()
    }

    // MARK: Cells

    func numberOfSections(in _: NSCollectionView) -> Int { categories.count }

    func collectionView(_: NSCollectionView, numberOfItemsInSection section: Int) -> Int {
        categories[section].emojis.count
    }

    func collectionView(_ view: NSCollectionView, itemForRepresentedObjectAt path: IndexPath) -> NSCollectionViewItem {
        let item = view.makeItem(withIdentifier: EmojiGridItem.identifier, for: path)
        if let item = item as? EmojiGridItem {
            let emoji = categories[path.section].emojis[path.item]
            item.show(emoji, isPointed: path == pointed, in: self) { [weak self] in self?.onSelect(emoji) }
        }
        return item
    }

    func collectionView(
        _ view: NSCollectionView, viewForSupplementaryElementOfKind kind: NSCollectionView.SupplementaryElementKind, at path: IndexPath
    ) -> NSView {
        let heading = view.makeSupplementaryView(ofKind: kind, withIdentifier: EmojiGridHeading.identifier, for: path)
        (heading as? EmojiGridHeading)?.text = categories[path.section].name
        return heading
    }
}

/// A category's name, which stays at the top while its emoji are in sight.
private final class EmojiGridHeading: NSView, NSCollectionViewElement {
    static let identifier = NSUserInterfaceItemIdentifier("heading")

    var text = "" {
        didSet {
            needsDisplay = true
            setAccessibilityLabel(text)
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_: NSRect) {
        NSColor.themed { $0.window.panel }.withAlphaComponent(0.94).setFill()
        bounds.fill()
        let title = NSAttributedString(string: text, attributes: [
            .font: NSFont.app(ofSize: 14, weight: .medium), .foregroundColor: NSColor.textPrimary,
        ])
        title.draw(at: NSPoint(x: EmojiMetrics.padding + 6, y: (bounds.height - title.size().height) / 2))
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}

private final class EmojiGridItem: NSCollectionViewItem {
    static let identifier = NSUserInterfaceItemIdentifier("emoji")
    private var cell: EmojiCellView? { view as? EmojiCellView }

    var isPointed = false {
        didSet { cell?.isPointed = isPointed }
    }

    override func loadView() { view = EmojiCellView() }

    func show(_ emoji: Emoji, isPointed: Bool, in grid: EmojiGridView, onPress: @escaping () -> Void) {
        cell?.emoji = emoji
        cell?.onPress = onPress
        cell?.onHover = { [weak self, weak grid] inside in
            guard let self, let grid else { return }
            if inside { grid.pointer(on: self) } else { grid.left(self) }
        }
        self.isPointed = isPointed
    }
}

private final class EmojiCellView: NSView {
    var onPress: () -> Void = {}
    var onHover: (Bool) -> Void = { _ in }
    var isPointed = false {
        didSet { if isPointed != oldValue { needsDisplay = true } }
    }

    var emoji: Emoji? {
        didSet {
            guard emoji != oldValue else { return }
            setAccessibilityLabel(emoji?.name)
            loadPicture()
            needsDisplay = true
        }
    }

    private var picture: CGImage?
    private var loading: Task<Void, Never>?
    private var tracking: NSTrackingArea?

    init() {
        super.init(frame: .zero)
        setAccessibilityElement(true)
        setAccessibilityRole(.button)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func loadPicture() {
        loading?.cancel()
        picture = nil
        guard let emoji, emoji.isPicture else { return }
        let side = EmojiMetrics.emoji * 2
        if let asset = ImageLoader.cached(.address(emoji.value)) {
            picture = asset.picture(upTo: side)
            return
        }
        loading = Task { [weak self] in
            let picture = try? await ImageLoader.load(.address(emoji.value)).picture(upTo: side)
            guard !Task.isCancelled, let self, self.emoji == emoji else { return }
            self.picture = picture
            needsDisplay = true
        }
    }

    override func draw(_: NSRect) {
        if isPointed {
            NSColor.themed { $0.content.controlHover }.setFill()
            NSBezierPath(ovalIn: bounds).fill()
        }
        let side = EmojiMetrics.emoji
        if let picture {
            NSGraphicsContext.current?.cgContext.interpolationQuality = .high
            NSImage(cgImage: picture, size: .zero).draw(in: NSRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2, width: side, height: side))
        } else if let emoji, !emoji.isPicture {
            let text = NSAttributedString(string: emoji.value, attributes: [.font: NSFont.systemFont(ofSize: side)])
            let size = text.size()
            text.draw(at: NSPoint(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2))
        }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseEntered(with _: NSEvent) { onHover(true) }
    override func mouseExited(with _: NSEvent) { onHover(false) }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .pointingHand) }
    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }
    override func mouseDown(with _: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        if bounds.contains(convert(event.locationInWindow, from: nil)) { onPress() }
    }

    override func accessibilityPerformPress() -> Bool {
        onPress()
        return true
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }
}
