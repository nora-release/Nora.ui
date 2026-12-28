import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Table (MIT, see LICENSE).

/// Rows in columns, which sort, filter, page, select, open and scroll.
///
/// Write it `NoraUI.Table`: SwiftUI has a `Table` of its own.
public struct Table<Row, ID: Hashable & SendableMetatype>: View {
    private let rows: [Row]
    private let id: KeyPath<Row, ID>
    private let columns: [TableColumnType<Row>]
    private let variant: TableVariant
    private let size: TableSize
    private let layout: TableLayoutMode?
    private let query: Binding<TableQuery>?
    private let pagination: TablePagination?
    private let selection: TableRowSelection<Row, ID>?
    private let expandable: TableExpandable<Row, ID>?
    private let scroll: TableScroll
    private let sticky: Bool
    private let virtual: Bool
    private let loading: Bool
    private let loadingTip: String?
    private let title: String?
    private let titleBar: Bool
    private let searchable: Bool
    private let showHeader: Bool
    private let sorterTooltip: TableSorterTooltip
    private let rowHoverable: Bool
    private let emptyText: String
    private let emptyIcon: Hugeicon?
    private let surface: Color?
    private let proxy: TableProxy?
    private let onRowClick: ((Row) -> Void)?
    private let onRowDoubleClick: ((Row) -> Void)?
    private let onChange: ((TableQuery, TableAction) -> Void)?

    private var titleView: (([Row]) -> AnyView)?
    private var footerView: (([Row]) -> AnyView)?
    private var emptyView: (() -> AnyView)?
    private var summary: (([Row]) -> [TableSummaryRow])?
    private var summaryFixed = TableSummaryFixed.none
    private var rowMenu: ((Row) -> [DropdownMenuItem])?
    private var onReorder: (([Row]) -> Void)?
    private var onReorderColumns: (([String]) -> Void)?

    @State private var localQuery: TableQuery
    @State private var localSelected: [ID]
    @State private var localExpanded: [ID]
    /// Where a ⇧-click selects from, among the rows of the page that can be.
    @State private var anchor: Int?
    @State private var viewport: CGFloat?
    @State private var geometry = TableGeometry()
    @State private var states = TableLineStates<ID>()
    @State private var scrollView = TableScrollView()

    /// - Parameters:
    ///   - layout: Whether columns go by what they hold or by what they say. Without it, by what
    ///     they hold, unless one is pinned or keeps to one line, or the rows scroll.
    ///   - query: The sorting, the filters, the page and the search; without it the table keeps
    ///     them, from what the columns and `pagination` start with.
    ///   - pagination: Nothing shows every row.
    ///   - sticky: Keeps the header in view while the page scrolls.
    ///   - virtual: Only draws the rows that show, all one line tall. It needs `scroll.y`.
    ///   - titleBar: Puts the title in a bar over the table with how many rows it has.
    ///   - searchable: Adds a box to that bar that keeps the rows with a text or number that matches.
    ///   - surface: What the table lies on, which hides rows under a pinned column.
    ///   - proxy: Scrolls the table.
    ///   - onChange: The person changed the query.
    public init(
        _ rows: [Row],
        id: KeyPath<Row, ID>,
        columns: [TableColumnType<Row>],
        variant: TableVariant = .borderless,
        size: TableSize = .middle,
        layout: TableLayoutMode? = nil,
        query: Binding<TableQuery>? = nil,
        pagination: TablePagination? = .init(),
        selection: TableRowSelection<Row, ID>? = nil,
        expandable: TableExpandable<Row, ID>? = nil,
        scroll: TableScroll = .init(),
        sticky: Bool = false,
        virtual: Bool = false,
        loading: Bool = false,
        loadingTip: String? = nil,
        title: String? = nil,
        titleBar: Bool = false,
        searchable: Bool = false,
        showHeader: Bool = true,
        sorterTooltip: TableSorterTooltip = .fullHeader,
        rowHoverable: Bool = true,
        emptyText: String = "No data",
        emptyIcon: Hugeicon? = .inbox,
        surface: Color? = nil,
        proxy: TableProxy? = nil,
        onChange: ((TableQuery, TableAction) -> Void)? = nil,
        onRowClick: ((Row) -> Void)? = nil,
        onRowDoubleClick: ((Row) -> Void)? = nil
    ) {
        self.rows = rows
        self.id = id
        self.columns = columns
        self.variant = variant
        self.size = size
        self.layout = layout
        self.query = query
        self.pagination = pagination
        self.selection = selection
        self.expandable = expandable
        self.scroll = scroll
        self.sticky = sticky
        self.virtual = virtual
        self.loading = loading
        self.loadingTip = loadingTip
        self.title = title
        self.titleBar = titleBar
        self.searchable = searchable
        self.showHeader = showHeader
        self.sorterTooltip = sorterTooltip
        self.rowHoverable = rowHoverable
        self.emptyText = emptyText
        self.emptyIcon = emptyIcon
        self.surface = surface
        self.proxy = proxy
        self.onRowClick = onRowClick
        self.onRowDoubleClick = onRowDoubleClick
        self.onChange = onChange
        _localQuery = State(initialValue: Self.initialQuery(columns, pageSize: pagination?.pageSize ?? 10))
        _localSelected = State(initialValue: selection?.initial ?? [])
        _localExpanded = State(initialValue: Self.initialExpanded(rows, id: id, expandable))
    }

    // MARK: Working out what shows

    /// What is left of the rows at each step.
    private struct Page {
        var sorted: [TableNode<Row, ID>]
        var page: [TableNode<Row, ID>]
        var total: Int
        var number: Int
    }

    private var current: TableQuery { query?.wrappedValue ?? localQuery }
    private var selected: [ID] { selection?.keys?.wrappedValue ?? localSelected }
    private var expanded: [ID] { expandable?.keys?.wrappedValue ?? localExpanded }

    private func nodes(_ rows: [Row]) -> [TableNode<Row, ID>] {
        TableNode.nodes(rows, id: id, children: expandable?.children)
    }

    private func page(_ query: TableQuery, columns: [TableColumnType<Row>]) -> Page {
        let searched = TableMath.searched(nodes(rows), query: searchable ? query.search : "")
        let filtered = TableMath.filtered(searched, columns: columns, filters: query.filters)
        let sorted = TableMath.sorted(filtered, columns: columns, sorts: query.sorts)
        guard let pagination else { return Page(sorted: sorted, page: sorted, total: sorted.count, number: 1) }
        let total = pagination.total ?? sorted.count
        let number = PaginationMath.clamp(query.page, pageCount: PaginationMath.pageCount(total: total, pageSize: query.pageSize))
        // A server's page is the rows themselves.
        let isPage = pagination.total.map { sorted.count < $0 && sorted.count <= query.pageSize } ?? false
        return Page(
            sorted: sorted, page: isPage ? sorted : TableMath.page(sorted, page: number, size: query.pageSize),
            total: total, number: number
        )
    }

    /// The columns with those of the arrows and the checkboxes, where they were asked for or first.
    private var arranged: [TableColumnType<Row>] {
        let hasArrows = expandable?.content != nil && expandable?.showColumn == true
        var columns = TableMath.visible(columns).filter {
            $0.kind == .data || ($0.kind == .expand && hasArrows) || ($0.kind == .selection && selection != nil)
        }
        if selection != nil, !columns.contains(where: { $0.kind == .selection }) { columns.insert(.selection, at: 0) }
        if hasArrows, !columns.contains(where: { $0.kind == .expand }) { columns.insert(.expand, at: 0) }
        let hasStart = TableMath.leaves(columns).contains { $0.fixed == .start }
        return columns.map { column in
            var column = column
            switch column.kind {
            case .data: break
            case .expand:
                column.width = .points(expandable?.columnWidth ?? TableMetrics.expandWidth)
                column.fixed = expandable?.fixed
            case .selection:
                column.width = .points(selection?.width(outlined: variant == .outlined) ?? 32)
                column.fixed = selection?.fixed == true ? .start : nil
            }
            // Pinned with the first column that is, so nothing slides under it.
            if column.kind != .data, column.fixed == nil, hasStart { column.fixed = .start }
            return column
        }
    }

    private func layoutMode(_ leaves: [TableLeaf<Row>]) -> TableLayoutMode {
        layout ?? (leaves.contains { $0.fixed != nil || $0.column.ellipsis?.isOn == true } || scroll.y != nil || sticky || virtual ? .fixed : .auto)
    }

    private var isVirtual: Bool { virtual && scroll.y != nil }

    private func content(_ page: Page, columns: [TableColumnType<Row>]) -> TableContent<Row, ID> {
        let leaves = TableMath.leaves(columns)
        let rows = TableMath.rows(page.page, expanded: expandable?.children == nil ? [] : Set(expanded))
        let marks = marks
        let summaryRows = summary?(page.page.map(\.row)) ?? []
        return TableContent(
            leaves: leaves, header: showHeader ? TableMath.headerCells(columns) : [], rows: rows,
            selected: marks.checked, half: marks.half, expanded: Set(expanded),
            selection: selection, expandable: expandable,
            selectionSummary: TableSelectionMath.summary(pageRows(page).map { ($0.id, isDisabled($0)) }, selected: marks.checked),
            summary: summaryRows, summaryFixed: summaryFixed, query: current,
            variant: variant, size: size, layout: layoutMode(leaves), grouped: columns.contains { !$0.children.isEmpty },
            hoverable: rowHoverable, sorterTooltip: sorterTooltip,
            surface: surface ?? Color.themed { $0.content.surface },
            pinsHeader: sticky || scroll.y != nil, isVirtual: isVirtual, skeleton: loading && rows.isEmpty, empty: empty,
            viewport: scroll.x == nil ? nil : viewport, height: scroll.y ?? 0, click: click,
            reorders: onReorder != nil, reordersColumns: onReorderColumns != nil
        )
    }

    private var empty: AnyView {
        if let emptyView { return emptyView() }
        let text = searchable && !current.search.isEmpty && !rows.isEmpty ? "No rows match your search" : emptyText
        guard let emptyIcon else {
            return AnyView(SwiftUI.Text(verbatim: text).font(.app(size: 12.5)).foregroundStyle(.textTertiary).frame(height: 80))
        }
        return AnyView(Empty(description: text, icon: emptyIcon).padding(.vertical, 16))
    }

    // MARK: Drawing it

    public var body: some View {
        let query = current
        let columns = arranged
        let page = page(query, columns: TableMath.leaves(columns).map(\.column))
        VStack(spacing: 0) {
            pagers(page, query, top: true)
            if showsBar {
                TableTitleBar(
                    title: titleContent(page), count: page.sorted.count,
                    search: searchable ? Binding { query.search } set: { text in change(.search) { $0.search = text } } : nil
                )
            }
            frame(page, columns)
            pagers(page, query, top: false)
        }
    }

    private var showsBar: Bool { searchable || (titleBar && (title != nil || titleView != nil)) }

    private func titleContent(_ page: Page) -> AnyView? {
        titleView.map { $0(page.page.map(\.row)) } ?? title.map { AnyView(SwiftUI.Text(verbatim: $0)) }
    }

    /// The title, the grid and the footer in the variant's frame.
    private func frame(_ page: Page, _ columns: [TableColumnType<Row>]) -> some View {
        let shape = RoundedRectangle(cornerRadius: variant == .borderless ? 0 : TableMetrics.radius, style: .continuous)
        let content = content(page, columns: columns)
        let padding = size.padding
        return VStack(alignment: .leading, spacing: 0) {
            if !showsBar, let title = titleContent(page) {
                title.font(.app(size: 14)).foregroundStyle(.textPrimary)
                    .padding(.horizontal, padding.width).padding(.vertical, padding.height)
                if variant == .outlined { rule }
            }
            grid(content)
            if let footerView {
                footerView(page.page.map(\.row)).font(.app(size: 14)).foregroundStyle(.textPrimary)
                    .frame(maxWidth: .infinity, minHeight: TableMetrics.line, alignment: .leading)
                    .padding(.horizontal, padding.width).padding(.vertical, padding.height)
                    .background { if variant != .borderless { Color.themed { $0.content.controlBackground }.opacity(0.5) } }
            }
        }
        .overlay { if loading, !content.skeleton { cover } }
        .background { if variant == .filled { shape.fill(Color.themed { $0.content.controlBackground }) } }
        .background { if variant == .outlined { shape.fill(surface ?? Color.themed { $0.content.surface }) } }
        .clipShape(shape)
        .overlay {
            if variant == .outlined { shape.strokeBorder(Color.separatorLine, lineWidth: 1).allowsHitTesting(false) }
        }
        .overlay(alignment: .top) { if variant == .borderless, showsBar { rule } }
    }

    private var rule: some View { Rectangle().fill(Color.separatorLine).frame(height: 1).allowsHitTesting(false) }

    private var cover: some View {
        ZStack {
            (surface ?? Color.themed { $0.content.surface }).opacity(0.6)
            Block(variant: .outlined, padding: 12) {
                VStack(spacing: 8) {
                    Spin()
                    if let loadingTip { SwiftUI.Text(verbatim: loadingTip).font(.app(size: 13)).foregroundStyle(.textSecondary) }
                }
            }
            .fixedSize()
        }
    }

    @ViewBuilder private func grid(_ content: TableContent<Row, ID>) -> some View {
        let table = TableBody(content: content, actions: actions(content), geometry: geometry, states: states)
            .modifier(TableMenu(items: menu(content)))
        if scroll.x == nil, scroll.y == nil { table } else { scrolling(table, content) }
    }

    private func menu(_ content: TableContent<Row, ID>) -> (@MainActor () -> [DropdownMenuItem])? {
        guard let rowMenu else { return nil }
        return { [states] in content.rows.first { $0.id == states.hovered }.map { rowMenu($0.row) } ?? [] }
    }

    private func scrolling(_ table: some View, _ content: TableContent<Row, ID>) -> some View {
        let axes: Axis.Set = scroll.x == nil ? .vertical : scroll.y == nil ? .horizontal : [.horizontal, .vertical]
        let header = size.rowHeight * CGFloat(content.headerRows)
        let summary = size.rowHeight * CGFloat(content.summaryFixed == .none ? 0 : content.summary.count)
        let width = scroll.x.map { max($0, viewport ?? 0) }
        let height = scroll.y.map { $0 + header + summary }
        return ScrollView(axes) {
            table.frame(width: width).background {
                TableScroller(insets: NSEdgeInsets(top: scroll.y == nil ? 0 : header, left: 0, bottom: 0, right: 0)) { view in
                    scrollView.view = view
                    adoptProxy(content)
                }
            }
        }
        .frame(maxHeight: height)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewport = $0 }
    }

    @ViewBuilder private func pagers(_ page: Page, _ query: TableQuery, top: Bool) -> some View {
        if let pagination {
            if pagination.variant == .compact {
                if !top, page.total > query.pageSize {
                    TableCompactPager(page: page.number, size: query.pageSize, total: page.total) { number in
                        change(.paginate) { $0.page = number }
                    }
                }
            } else if let place = pagination.placement.first(where: { $0.isTop == top }), page.total > 0 {
                Pagination(
                    total: page.total,
                    current: Binding { page.number } set: { _ in },
                    pageSize: Binding { query.pageSize } set: { _ in },
                    onChange: { number, size in change(.paginate) { ($0.page, $0.pageSize) = (number, size) } },
                    pageSizeOptions: pagination.pageSizeOptions, showSizeChanger: pagination.showSizeChanger,
                    showQuickJumper: pagination.showQuickJumper, simple: pagination.simple, showTotal: pagination.showTotal,
                    size: pagination.size ?? (size == .large ? .middle : .small), align: place.align,
                    disabled: pagination.disabled, hideOnSinglePage: pagination.hideOnSinglePage
                )
                .padding(.top, top ? 0 : 16)
                .padding(.bottom, 16)
            }
        }
    }

    // MARK: Changing the query

    private func change(_ action: TableAction, _ update: (inout TableQuery) -> Void) {
        var next = current
        update(&next)
        if action == .filter || action == .search { next.page = 1 }
        guard next != current else { return }
        if let query { query.wrappedValue = next } else { localQuery = next }
        anchor = nil
        if scroll.toFirstRowOnChange, scroll.y != nil { scrollView.scroll(to: 0) }
        onChange?(next, action)
    }

    private func actions(_ content: TableContent<Row, ID>) -> TableActions<Row, ID> {
        let leaves = content.leaves.map(\.column)
        return TableActions(
            sort: { column in change(.sort) { $0.sorts = TableMath.sorts($0.sorts, clicking: column, columns: leaves) } },
            filter: { key, values in change(.filter) { $0.filters[key] = values.isEmpty ? nil : values } },
            toggleRow: toggle,
            select: select,
            selectPage: { selectPage() },
            runSelection: run,
            moveRow: { moved, target in
                let ids = rows.map { $0[keyPath: id] }
                guard let from = ids.firstIndex(of: moved), let to = ids.firstIndex(of: target) else { return }
                onReorder?(SortableMath.moved(rows, from: from, to: to))
            },
            moveColumn: { moved, target in
                let keys = columns.map(\.key)
                guard let from = keys.firstIndex(of: moved), let to = keys.firstIndex(of: target) else { return }
                onReorderColumns?(SortableMath.moved(keys, from: from, to: to))
            }
        )
    }

    private func toggle(_ row: TableRowModel<Row, ID>) {
        let isOpen = expanded.contains(row.id)
        let next = isOpen ? expanded.filter { $0 != row.id } : expanded + [row.id]
        if let keys = expandable?.keys { keys.wrappedValue = next } else { localExpanded = next }
        expandable?.onExpand?(!isOpen, row.row)
    }

    private var click: ((TableRowModel<Row, ID>, Bool) -> Void)? {
        let opens = expandable?.expandRowByClick == true
        guard opens || onRowClick != nil || onRowDoubleClick != nil else { return nil }
        return { row, isDouble in
            if isDouble, let onRowDoubleClick {
                onRowDoubleClick(row.row)
                return
            }
            if opens, expandable?.children == nil ? expandable?.isExpandable(row.row) == true : row.hasChildren { toggle(row) }
            onRowClick?(row.row)
        }
    }

    // MARK: Selecting

    private func isDisabled(_ node: TableNode<Row, ID>) -> Bool { selection?.isDisabled(node.row) ?? false }

    /// Every row of the page, those under others among them.
    private func pageRows(_ page: Page) -> [TableNode<Row, ID>] { selection == nil ? [] : page.page.flatMap(\.flat) }

    private var freeRows: [ID] {
        pageRows(page(current, columns: TableMath.leaves(TableMath.visible(columns)).map(\.column))).filter { !isDisabled($0) }.map(\.id)
    }

    /// The selected rows, and those half selected by the rows under them.
    private var marks: (checked: Set<ID>, half: Set<ID>) {
        guard let selection else { return ([], []) }
        if selection.type == .radio { return (Set(selected.prefix(1)), []) }
        guard !selection.checkStrictly, expandable?.children != nil else { return (Set(selected), []) }
        return CheckTree.conduct(nodes(rows).map { $0.check(selection.isDisabled) }, checked: selected)
    }

    private func set(_ keys: [ID], _ method: TableSelectMethod) {
        guard let selection else { return }
        let known = Dictionary(nodes(rows).flatMap(\.flat).map { ($0.id, $0.row) }) { first, _ in first }
        let kept = selection.preserveKeys ? keys : keys.filter { known[$0] != nil }
        if let binding = selection.keys { binding.wrappedValue = kept } else { localSelected = kept }
        selection.onChange?(kept, kept.compactMap { known[$0] }, method)
    }

    private func select(_ row: TableRowModel<Row, ID>) {
        guard let selection else { return }
        guard selection.type == .checkbox else {
            if selected.first != row.id { set([row.id], .single) }
            return
        }
        if !selection.checkStrictly, expandable?.children != nil {
            let all = nodes(rows)
            let checked = CheckTree.toggled(row.id, in: all.map { $0.check(selection.isDisabled) }, checked: selected)
            set(all.flatMap(\.flat).map(\.id).filter(checked.contains), .single)
            return
        }
        let free = freeRows
        let index = free.firstIndex(of: row.id)
        if NSEvent.modifierFlags.contains(.shift), let index, free.contains(where: selected.contains) {
            let range = TableSelectionMath.range(from: anchor, to: index, in: free, selected: selected)
            anchor = range.anchor
            set(range.keys, .multiple)
            return
        }
        let isOn = selected.contains(row.id)
        anchor = isOn ? nil : index
        set(isOn ? selected.filter { $0 != row.id } : selected + [row.id], .single)
    }

    private func selectPage() {
        anchor = nil
        set(TableSelectionMath.toggledPage(freeRows, selected: Array(marks.checked).sorted(like: selected)), .all)
    }

    private func run(_ item: TableSelectionItem<ID>) {
        anchor = nil
        switch item.kind {
        case .all: set(nodes(rows).flatMap(\.flat).filter { !isDisabled($0) || selected.contains($0.id) }.map(\.id), .all)
        case .invert: set(TableSelectionMath.inverted(freeRows, selected: selected), .invert)
        case .none:
            let locked = Set(nodes(rows).flatMap(\.flat).filter(isDisabled).map(\.id))
            set(selected.filter(locked.contains), .none)
        case let .custom(action): action(freeRows)
        }
    }

    // MARK: Scrolling

    private func adoptProxy(_ content: TableContent<Row, ID>) {
        guard let proxy, scroll.y != nil else { return }
        proxy.index = { key in content.rows.firstIndex { AnyHashable($0.id) == key } }
        proxy.scrollTop = { [scrollView] in scrollView.scroll(to: $0) }
        proxy.scroll = { [scrollView, geometry, summaryFixed] index, align, offset in
            let frames = geometry.frames
            let summary = summaryFixed == .none ? 0 : frames.summaryHeight
            let row = content.grid.row(index)
            guard frames.rows.indices.contains(row) else { return }
            scrollView.reveal(
                frames.rows[row], align: align, offset: offset,
                top: frames.headerHeight + (summaryFixed == .top ? summary : 0), bottom: summaryFixed == .bottom ? summary : 0
            )
        }
    }
}

// MARK: More of what it shows

public extension Table {
    /// Draws the title, given the rows of the page.
    func title(@ViewBuilder _ title: @escaping ([Row]) -> some View) -> Self {
        with { $0.titleView = { AnyView(title($0)) } }
    }

    /// What stands under the rows, given those of the page.
    func footer(@ViewBuilder _ footer: @escaping ([Row]) -> some View) -> Self {
        with { $0.footerView = { AnyView(footer($0)) } }
    }

    /// Rows that sum up those of the page, and where they stay while the rows scroll.
    func summary(fixed: TableSummaryFixed = .none, _ summary: @escaping ([Row]) -> [TableSummaryRow]) -> Self {
        with { ($0.summary, $0.summaryFixed) = (summary, fixed) }
    }

    /// What it shows without any rows.
    func empty(@ViewBuilder _ empty: @escaping () -> some View) -> Self {
        with { $0.emptyView = { AnyView(empty()) } }
    }

    /// A menu for a right-clicked row.
    func rowMenu(_ items: @escaping (Row) -> [DropdownMenuItem]) -> Self {
        with { $0.rowMenu = items }
    }

    /// Lets a ``TableDragHandle`` in a row move it, and is given the rows in their new order.
    func onReorder(_ action: @escaping ([Row]) -> Void) -> Self {
        with { $0.onReorder = action }
    }

    /// Lets a header be dragged to move its column, and is given the columns' keys in their new order.
    func onReorderColumns(_ action: @escaping ([String]) -> Void) -> Self {
        with { $0.onReorderColumns = action }
    }

    private func with(_ change: (inout Self) -> Void) -> Self {
        var table = self
        change(&table)
        return table
    }
}

public extension Table where Row: Identifiable, ID == Row.ID {
    init(
        _ rows: [Row],
        columns: [TableColumnType<Row>],
        variant: TableVariant = .borderless,
        size: TableSize = .middle,
        layout: TableLayoutMode? = nil,
        query: Binding<TableQuery>? = nil,
        pagination: TablePagination? = .init(),
        selection: TableRowSelection<Row, ID>? = nil,
        expandable: TableExpandable<Row, ID>? = nil,
        scroll: TableScroll = .init(),
        sticky: Bool = false,
        virtual: Bool = false,
        loading: Bool = false,
        loadingTip: String? = nil,
        title: String? = nil,
        titleBar: Bool = false,
        searchable: Bool = false,
        showHeader: Bool = true,
        sorterTooltip: TableSorterTooltip = .fullHeader,
        rowHoverable: Bool = true,
        emptyText: String = "No data",
        emptyIcon: Hugeicon? = .inbox,
        surface: Color? = nil,
        proxy: TableProxy? = nil,
        onChange: ((TableQuery, TableAction) -> Void)? = nil,
        onRowClick: ((Row) -> Void)? = nil,
        onRowDoubleClick: ((Row) -> Void)? = nil
    ) {
        self.init(
            rows, id: \.id, columns: columns, variant: variant, size: size, layout: layout, query: query,
            pagination: pagination, selection: selection, expandable: expandable, scroll: scroll, sticky: sticky,
            virtual: virtual, loading: loading, loadingTip: loadingTip, title: title, titleBar: titleBar,
            searchable: searchable, showHeader: showHeader, sorterTooltip: sorterTooltip, rowHoverable: rowHoverable,
            emptyText: emptyText, emptyIcon: emptyIcon, surface: surface, proxy: proxy,
            onChange: onChange, onRowClick: onRowClick, onRowDoubleClick: onRowDoubleClick
        )
    }
}

private extension Table {
    static func initialQuery(_ columns: [TableColumnType<Row>], pageSize: Int) -> TableQuery {
        let leaves = TableMath.leaves(columns).map(\.column)
        let sorts = leaves.compactMap { column in column.sorter?.initial.map { TableSort(column.key, $0) } }
        let filters = leaves.compactMap { column in column.filter.flatMap { $0.initial.isEmpty ? nil : (column.key, $0.initial) } }
        return TableQuery(sorts: sorts, filters: Dictionary(filters) { first, _ in first }, pageSize: pageSize)
    }

    static func initialExpanded(_ rows: [Row], id: KeyPath<Row, ID>, _ expandable: TableExpandable<Row, ID>?) -> [ID] {
        guard let expandable else { return [] }
        guard expandable.expandsAll else { return expandable.initial }
        return TableNode.nodes(rows, id: id, children: expandable.children).flatMap(\.flat).map(\.id)
    }
}

private extension Array where Element: Hashable {
    /// These in the order they have in `other`, then the rest.
    func sorted(like other: [Element]) -> [Element] {
        let own = Set(self)
        let known = other.filter(own.contains)
        return known + own.subtracting(known)
    }
}

/// Holds the scroll view a table is in.
@MainActor
final class TableScrollView {
    weak var view: NSScrollView?

    func scroll(to top: CGFloat) {
        guard let view, let document = view.documentView else { return }
        let clip = view.contentView
        let most = max(0, document.frame.height - clip.bounds.height)
        clip.scroll(to: CGPoint(x: clip.bounds.minX, y: min(max(top, 0), most)))
        view.reflectScrolledClipView(clip)
    }

    /// Brings `rows` into what shows between the header and the summary.
    func reveal(_ rows: Range<CGFloat>, align: TableProxy.Align, offset: CGFloat, top: CGFloat, bottom: CGFloat) {
        guard let clip = view?.contentView else { return }
        let start = rows.lowerBound - top + offset
        let end = rows.upperBound - clip.bounds.height + bottom + offset
        switch align {
        case .start: scroll(to: start)
        case .end: scroll(to: end)
        case .nearest:
            if clip.bounds.minY > start { scroll(to: start) } else if clip.bounds.minY < end { scroll(to: end) }
        }
    }
}

private struct TableMenu: ViewModifier {
    let items: (@MainActor () -> [DropdownMenuItem])?

    func body(content: Content) -> some View {
        if let items { ContextMenuTrigger(items: items) { content } } else { content }
    }
}
