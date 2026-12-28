import Hugeicons
import SwiftUI
import ThemeKit

/// Everything a table's grid shows, worked out from its rows and its query.
struct TableContent<Row, ID: Hashable & SendableMetatype> {
    var leaves: [TableLeaf<Row>]
    var header: [TableHeaderCell<Row>]
    var rows: [TableRowModel<Row, ID>]
    var selected: Set<ID>
    var half: Set<ID>
    var expanded: Set<ID>
    var selection: TableRowSelection<Row, ID>?
    var expandable: TableExpandable<Row, ID>?
    var selectionSummary: TableSelectionSummary
    var summary: [TableSummaryRow]
    var summaryFixed: TableSummaryFixed
    var query: TableQuery

    var variant: TableVariant
    var size: TableSize
    var layout: TableLayoutMode
    var grouped: Bool
    var hoverable: Bool
    var sorterTooltip: TableSorterTooltip
    var surface: Color
    /// The header stays in view while the rows, or the page, scroll.
    var pinsHeader: Bool
    var isVirtual: Bool
    /// Bars in place of the rows while the first of them load.
    var skeleton: Bool
    var empty: AnyView
    var viewport: CGFloat?
    /// How tall the scrolled part is, for a virtual table to know how many rows show.
    var height: CGFloat

    var click: ((TableRowModel<Row, ID>, _ isDouble: Bool) -> Void)?
    var reorders: Bool
    var reordersColumns: Bool

    var headerRows: Int { header.map { $0.row + $0.rowSpan }.max() ?? 0 }
    var grid: TableGridRows {
        TableGridRows(
            header: headerRows, body: skeleton ? 5 : max(rows.count, 1), summary: summary.count,
            summaryOnTop: summaryFixed == .top
        )
    }

    func opens(_ row: TableRowModel<Row, ID>) -> Bool {
        guard let expandable else { return false }
        return expandable.children != nil ? row.hasChildren : expandable.isExpandable(row.row)
    }
}

/// What a click in the grid does.
struct TableActions<Row, ID: Hashable & SendableMetatype> {
    let sort: (TableColumnType<Row>) -> Void
    let filter: (String, [String]) -> Void
    let toggleRow: (TableRowModel<Row, ID>) -> Void
    let select: (TableRowModel<Row, ID>) -> Void
    let selectPage: () -> Void
    let runSelection: (TableSelectionItem<ID>) -> Void
    let moveRow: (_ from: ID, _ to: ID) -> Void
    let moveColumn: (_ from: String, _ to: String) -> Void
}

struct TableBody<Row, ID: Hashable & SendableMetatype>: View {
    let content: TableContent<Row, ID>
    let actions: TableActions<Row, ID>
    let geometry: TableGeometry
    let states: TableLineStates<ID>

    @State private var columns = TableLineStates<String>()
    /// The first row that shows, a few at a time, for a table that only draws those.
    @State private var first = 0
    @State private var dropTarget: Int?

    private var grid: TableGridRows { content.grid }
    private var leaves: [TableLeaf<Row>] { content.leaves }
    private var padding: EdgeInsets {
        let padding = content.size.padding
        return EdgeInsets(top: padding.height, leading: padding.width, bottom: padding.height, trailing: padding.width)
    }

    /// How much narrower a header gets by breaking its title between words.
    private func slack(_ column: TableColumnType<Row>) -> CGFloat {
        guard column.titleView == nil, column.ellipsis?.isOn != true, column.title.contains(" ") else { return 0 }
        let font = NSFont.app(ofSize: 13, weight: .medium)
        func width(_ text: Substring) -> CGFloat { (String(text) as NSString).size(withAttributes: [.font: font]).width }
        let words = column.title.split(separator: " ").map(width)
        return max(0, (width(column.title[...]) - (words.max() ?? 0)).rounded(.down))
    }

    /// Around a checkbox or an arrow.
    private var boxPadding: EdgeInsets {
        EdgeInsets(top: padding.top, leading: 8, bottom: padding.bottom, trailing: 8)
    }

    var body: some View {
        let layout = TableGrid(
            tracks: leaves.map { .init(width: $0.column.width, minWidth: $0.column.minWidth, slack: slack($0.column)) }, pins: leaves.map(\.fixed),
            mode: content.skeleton ? .fixed : content.layout, rows: grid, viewport: content.viewport,
            rowHeight: content.isVirtual ? content.size.rowHeight : nil, expansions: virtualExpansions, geometry: geometry
        )
        layout {
            panes
            ForEach(content.header) { headerCell($0) }
            if content.skeleton {
                skeleton
            } else if content.rows.isEmpty {
                TableCell(look: .init(alignment: .center, padding: .init(), hasRule: content.variant == .borderless)) { content.empty }
                    .tablePin(TablePin(column: 0, side: .start), geometry)
                    .layoutValue(key: TableSlot.self, value: .full(grid.row(0)))
            } else {
                ForEach(window) { row in bodyRow(row) }
            }
            ForEach(Array(content.summary.enumerated()), id: \.offset) { summaryRow($0.offset, $0.element) }
        }
        .overlay(alignment: .topLeading) { edges }
        .onContinuousHover(coordinateSpace: .local) { phase in
            guard content.hoverable else { return }
            switch phase {
            case let .active(point): states.hover(row(at: point)?.id)
            case .ended: states.hover(nil)
            }
        }
        .modifier(TableClick(action: content.click.map { click in
            { point, isDouble in if let row = row(at: point) { click(row, isDouble) } }
        }))
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.bounds(of: .scrollView(axis: .vertical)) ?? .infinite
        } action: { geometry.visible = $0 }
        .modifier(TableWindow(step: content.isVirtual ? content.size.rowHeight * 4 : nil) { y in
            first = geometry.row(at: y).map { ($0 - grid.row(0)) / 2 } ?? (y > 0 ? content.rows.count : 0)
        })
    }

    // MARK: Rows

    private func row(at point: CGPoint) -> TableRowModel<Row, ID>? {
        let frames = geometry.frames
        let visible = geometry.visible
        if content.pinsHeader, visible != .infinite, point.y < visible.minY + frames.headerHeight { return nil }
        guard let index = geometry.row(at: point.y).flatMap(grid.index), content.rows.indices.contains(index) else { return nil }
        return content.rows[index]
    }

    /// The rows drawn: all of them, or those that show and a few around them.
    private var window: ArraySlice<TableRowModel<Row, ID>> {
        guard content.isVirtual else { return content.rows[...] }
        var start = min(max(0, first - 4), max(0, content.rows.count - 1))
        let end = min(content.rows.count, first + Int(content.height / content.size.rowHeight) + 9)
        // A merged cell is drawn by the first of its rows, however far up that is.
        for leaf in leaves {
            guard let span = leaf.column.span else { continue }
            while start > 0, span(content.rows[start].row, start).rows == 0 { start -= 1 }
        }
        return content.rows[start ..< max(start, end)]
    }

    private var virtualExpansions: [Int: TableRowKey] {
        guard content.isVirtual, content.expandable?.content != nil, !content.expanded.isEmpty else { return [:] }
        return Dictionary(uniqueKeysWithValues: content.rows.lazy.filter { content.expanded.contains($0.id) }.map {
            (grid.expansion($0.index), TableRowKey(id: $0.id))
        })
    }

    @ViewBuilder private func bodyRow(_ row: TableRowModel<Row, ID>) -> some View {
        ForEach(Array(leaves.enumerated()), id: \.element.id) { index, leaf in
            let span = leaf.column.span?(row.row, row.index) ?? TableCellSpan()
            if span.columns > 0, span.rows > 0 {
                cell(row, leaf, at: index, span: TableCellSpan(
                    columns: min(span.columns, leaves.count - index), rows: min(span.rows, content.rows.count - row.index)
                ))
            }
        }
        if let expandable = content.expandable, let render = expandable.content, expandable.isExpandable(row.row) {
            expansion(row, expandable, render)
        }
    }

    private func isOpen(_ row: TableRowModel<Row, ID>) -> Bool {
        content.expanded.contains(row.id) && content.expandable?.content != nil && content.opens(row)
    }

    private func isLast(_ index: Int) -> Bool { index >= content.rows.count - 1 }
    /// Whether the rows end in a rule: a frame, a fill or a summary closes them otherwise.
    private var closes: Bool { content.variant == .borderless && (content.summary.isEmpty || content.summaryFixed == .top) }

    private func cell(_ row: TableRowModel<Row, ID>, _ leaf: TableLeaf<Row>, at index: Int, span: TableCellSpan) -> some View {
        let last = row.index + span.rows - 1
        let isMerged = span.rows > 1
        let end = index + span.columns
        let look = TableCellLook(
            alignment: leaf.column.kind == .data ? leaf.column.align ?? .leading : .center,
            padding: leaf.column.kind == .data ? padding : boxPadding,
            wash: .row(isSelected: content.selected.contains(row.id)),
            hasRule: !isLast(last) || closes || isOpen(content.rows[last]),
            leadingRule: isMerged && index > 0 && !content.grouped,
            trailingRule: end < leaves.count && (isMerged || content.grouped)
        )
        return TableCell(
            look: look, rows: (row.index ... last).map { states.state(content.rows[$0].id) },
            column: content.reordersColumns ? columns.state(leaf.id) : nil, hoverable: content.hoverable
        ) { inside(row, leaf, at: index) }
            .font(.app(size: 14))
            .monospacedDigit()
            .lineSpacing(5)
            .foregroundStyle(.textPrimary)
            .environment(\.tableRowDrag, content.reorders ? drag(row) : nil)
            .tablePin(TablePin(column: index, side: leaf.fixed), geometry)
            .layoutValue(key: TableSlot.self, value: .cell(
                grid.row(row.index), index, rows: span.rows * 2 - 1, columns: span.columns
            ))
            .zIndex((leaf.fixed == nil ? 0 : 2) + (states.state(row.id).isLifted ? 1 : 0))
    }

    @ViewBuilder private func inside(_ row: TableRowModel<Row, ID>, _ leaf: TableLeaf<Row>, at index: Int) -> some View {
        switch leaf.column.kind {
        case .selection: selectionBox(row)
        case .expand: expandIcon(row)
        case .data:
            if content.expandable?.children != nil, index == leaves.firstIndex(where: { $0.column.kind == .data }) {
                HStack(spacing: 8) {
                    expandIcon(row).padding(.vertical, -4)
                    value(row, leaf)
                }
                .padding(.leading, CGFloat(row.depth) * (content.expandable?.indentSize ?? 0))
            } else {
                value(row, leaf)
            }
        }
    }

    @ViewBuilder private func value(_ row: TableRowModel<Row, ID>, _ leaf: TableLeaf<Row>) -> some View {
        let ellipsis = leaf.column.ellipsis ?? false
        if let cell = leaf.column.cell {
            if ellipsis.isOn { cell(row.row, row.index).lineLimit(1) } else { cell(row.row, row.index) }
        } else if let text = leaf.column.text?(row.row) {
            SwiftUI.Text(verbatim: text)
                .lineLimit(ellipsis.isOn ? 1 : nil)
                .multilineTextAlignment(leaf.column.align == .trailing ? .trailing : leaf.column.align == .center ? .center : .leading)
                .help(ellipsis.isOn && ellipsis.showTitle ? text : "")
        }
    }

    @ViewBuilder private func selectionBox(_ row: TableRowModel<Row, ID>) -> some View {
        if let selection = content.selection {
            let isOn = content.selected.contains(row.id)
            let isDisabled = selection.isDisabled(row.row)
            let box = Group {
                switch selection.type {
                case .radio: Radio(checked: isOn, disabled: isDisabled) { actions.select(row) }
                case .checkbox:
                    Checkbox(
                        isOn: Binding { isOn } set: { _ in actions.select(row) },
                        indeterminate: content.half.contains(row.id), disabled: isDisabled
                    )
                }
            }
            .accessibilityLabel("Select row \(row.index + 1)")
            if let cell = selection.cell { cell(isOn, row.row, row.index, AnyView(box)) } else { box }
        }
    }

    @ViewBuilder private func expandIcon(_ row: TableRowModel<Row, ID>) -> some View {
        let isExpanded = content.expanded.contains(row.id)
        let opens = content.opens(row)
        if let icon = content.expandable?.icon {
            icon(TableExpandIcon(isExpanded: isExpanded, isExpandable: opens) { actions.toggleRow(row) })
        } else if opens {
            ActionIcon(icon: isExpanded ? .arrowDown01 : .arrowRight01, size: .small) { actions.toggleRow(row) }
                .accessibilityLabel(isExpanded ? "Collapse row" : "Expand row")
        } else {
            Color.clear.frame(width: 24, height: 24)
        }
    }

    private func expansion(_ row: TableRowModel<Row, ID>, _ expandable: TableExpandable<Row, ID>, _ render: @escaping (Row, Int) -> AnyView) -> some View {
        Collapsible(open: content.expanded.contains(row.id)) {
            let insets = expandable.isTable ? EdgeInsets(top: 0, leading: TableMetrics.expandWidth, bottom: 0, trailing: 0) : padding
            let look = TableCellLook(padding: insets, wash: .expansion, hasRule: !isLast(row.index) || closes)
            TableCell(look: look) {
                render(row.row, row.index).frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.app(size: 14))
            .foregroundStyle(.textPrimary)
        }
        .modifier(TableShift(state: states.state(row.id)))
        .tablePin(TablePin(column: 0, side: .start), geometry)
        .layoutValue(key: TableSlot.self, value: .full(grid.expansion(row.index)))
    }

    // MARK: Header and summary

    private func headerCell(_ cell: TableHeaderCell<Row>) -> some View {
        let leaf = leaves[cell.col]
        let kind = cell.column.kind
        let end = cell.col + cell.colSpan
        let align = kind == .data ? cell.column.align ?? (cell.isGroup || cell.colSpan > 1 ? .center : .leading) : .center
        let look = TableCellLook(
            alignment: align,
            padding: kind == .data ? padding : boxPadding,
            wash: .header, trailingRule: content.grouped && end < leaves.count
        )
        let isMovable = content.reordersColumns && kind == .data && !cell.isGroup
        return TableCell(look: look, column: isMovable ? columns.state(cell.id) : nil) {
            switch kind {
            case .selection:
                if let selection = content.selection {
                    TableSelectionHeader(
                        selection: selection, summary: content.selectionSummary, toggle: actions.selectPage, run: actions.runSelection
                    )
                }
            case .expand: SwiftUI.Text(verbatim: content.expandable?.columnTitle ?? "").fixedSize()
            case .data:
                TableHeaderTitle(
                    column: cell.column, query: content.query, tooltip: content.sorterTooltip,
                    ellipsis: cell.column.ellipsis ?? false,
                    sort: { actions.sort(cell.column) }, filter: { actions.filter(cell.column.key, $0) }
                )
            }
        }
        .font(.app(size: 13, weight: .medium))
        .foregroundStyle(.textSecondary)
        .modifier(TableColumnDrag(isOn: isMovable, move: { dragColumn(cell.id, by: $0) }, end: { dropColumn(cell.id) }))
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isHeader)
        .tablePin(TablePin(column: cell.col, side: leaf.fixed, row: cell.row, vertical: content.pinsHeader ? .top : nil), geometry)
        .layoutValue(key: TableSlot.self, value: .cell(cell.row, cell.col, rows: cell.rowSpan, columns: cell.colSpan))
        .zIndex((content.pinsHeader ? 10 : 0) + (leaf.fixed == nil ? 0 : 2))
    }

    private func summaryRow(_ index: Int, _ row: TableSummaryRow) -> some View {
        var column = 0
        let cells = row.cells.map { cell -> (column: Int, cell: TableSummaryCell) in
            defer { column += max(cell.columns, 1) }
            return (column, cell)
        }.filter { $0.column < leaves.count && $0.cell.columns > 0 }
        let onTop = content.summaryFixed == .top
        let isLast = index == content.summary.count - 1
        return ForEach(Array(cells.enumerated()), id: \.offset) { _, item in
            let columns = min(item.cell.columns, leaves.count - item.column)
            let look = TableCellLook(
                alignment: item.cell.align, padding: padding,
                hasRule: onTop || (isLast && content.variant == .borderless), topRule: !onTop,
                trailingRule: content.grouped && item.column + columns < leaves.count
            )
            // Its cell stays with a pinned column only when it covers no other.
            let side = columns == 1 || leaves[item.column ..< item.column + columns].allSatisfy { $0.fixed != nil } ? leaves[item.column].fixed : nil
            TableCell(look: look) { item.cell.content }
                .font(.app(size: 14))
                .monospacedDigit()
                .foregroundStyle(.textPrimary)
                .tablePin(TablePin(
                    column: side == .end ? item.column + columns - 1 : item.column, side: side,
                    row: grid.summary(index), vertical: summaryPin
                ), geometry)
                .layoutValue(key: TableSlot.self, value: .cell(grid.summary(index), item.column, columns: columns))
                .zIndex((summaryPin == nil ? 0 : 10) + (side == nil ? 0 : 2))
        }
    }

    private var summaryPin: TablePin.Vertical? {
        guard content.pinsHeader else { return nil }
        return switch content.summaryFixed {
        case .none: nil
        case .top: .top
        case .bottom: .bottom
        }
    }

    // MARK: What hides the rows under it

    /// What the variant lays over the surface.
    private var fill: Color {
        content.variant == .filled ? Color.themed { $0.content.controlBackground } : .clear
    }

    @ViewBuilder private var panes: some View {
        let pinned = leaves.indices.filter { leaves[$0].fixed != nil }
        ForEach(pinned, id: \.self) { column in
            pane(TablePin(column: column, side: leaves[column].fixed), .pane(column, rows: 0 ..< grid.count), z: 1)
        }
        ForEach(Array(bands.enumerated()), id: \.offset) { _, band in
            pane(TablePin(row: band.rows.lowerBound, vertical: band.pin), .band(band.rows), z: 9)
            ForEach(pinned, id: \.self) { column in
                pane(
                    TablePin(column: column, side: leaves[column].fixed, row: band.rows.lowerBound, vertical: band.pin),
                    .pane(column, rows: band.rows), z: 11
                )
            }
        }
    }

    /// The rows that stay in view, and the edge they stay at.
    private var bands: [(rows: Range<Int>, pin: TablePin.Vertical)] {
        guard content.pinsHeader else { return [] }
        var bands: [(Range<Int>, TablePin.Vertical)] = grid.header > 0 ? [(0 ..< grid.header, .top)] : []
        if let summaryPin, !content.summary.isEmpty {
            bands.append((grid.summary(0) ..< grid.summary(0) + grid.summary, summaryPin))
        }
        return bands
    }

    private func pane(_ pin: TablePin, _ slot: TableSlot, z: Double) -> some View {
        TablePane(pin: pin, geometry: geometry, surface: content.surface, fill: fill)
            .layoutValue(key: TableSlot.self, value: slot)
            // Of the columns at an edge, the shade of one falls under the next.
            .zIndex(z + Double(slot.kind == .pane ? pin.side == .end ? leaves.count - slot.column : slot.column : 0) / 1000)
    }

    /// Shades at the edges a table without pinned columns scrolls past.
    @ViewBuilder private var edges: some View {
        if !leaves.contains(where: { $0.fixed == .start }) { edge(.start) }
        if !leaves.contains(where: { $0.fixed == .end }) { edge(.end) }
    }

    private func edge(_ side: TableColumnFixed) -> some View {
        TableShade(side: side).frame(maxHeight: .infinity).visualEffect { [geometry] content, proxy in
            guard let visible = proxy.bounds(of: .scrollView(axis: .horizontal)) else { return content.offset(x: 0).opacity(0) }
            let left = geometry.frames.size.width - visible.maxX
            return side == .start
                ? content.offset(x: visible.minX).opacity(visible.minX > 0.5 ? 1 : 0)
                : content.offset(x: visible.maxX - 10).opacity(left > 0.5 ? 1 : 0)
        }
    }

    // MARK: Loading

    private var skeleton: some View {
        ForEach(0 ..< 5, id: \.self) { row in
            ForEach(Array(leaves.enumerated()), id: \.element.id) { index, leaf in
                bar(row: row, column: index, leaf)
                    .tablePin(TablePin(column: index, side: leaf.fixed), geometry)
                    .layoutValue(key: TableSlot.self, value: .cell(grid.row(row), index))
                    .zIndex(leaf.fixed == nil ? 0 : 2)
            }
        }
    }

    private func bar(row: Int, column: Int, _ leaf: TableLeaf<Row>) -> some View {
        let widths: [CGFloat] = [72, 56, 64, 48, 80, 40, 60, 52]
        let isData = leaf.column.kind == .data
        let width: SkeletonLength = isData ? .fraction(widths[(row * 3 + column) % widths.count] / 100) : 14
        return TableCell(look: TableCellLook(padding: isData ? padding : boxPadding, hasRule: row < 4 || closes)) {
            Skeleton(width: width, height: 14, radius: 4).frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Moving rows and columns

    private var rowFrames: [CGRect] {
        let rows = geometry.frames.rows
        return content.rows.map { row in
            let (own, below) = (rows[grid.row(row.index)], rows[grid.expansion(row.index)])
            return CGRect(x: 0, y: own.lowerBound, width: 0, height: below.upperBound - own.lowerBound)
        }
    }

    private func drag(_ row: TableRowModel<Row, ID>) -> TableRowDrag {
        let ids = content.rows.map(\.id)
        return TableRowDrag { distance in
            dropTarget = states.drag(ids, frames: rowFrames, from: row.index, by: distance)
        } end: {
            guard let to = dropTarget else { return }
            dropTarget = nil
            states.drop(ids, frames: rowFrames, from: row.index, to: to) {
                if to != row.index { actions.moveRow(row.id, ids[to]) }
            }
        }
    }

    /// The columns that can change places, as frames that stand one under another.
    private var columnFrames: (ids: [String], frames: [CGRect]) {
        let ranges = geometry.frames.columns
        let movable = leaves.indices.filter { leaves[$0].column.kind == .data && ranges.indices.contains($0) }
        return (movable.map { leaves[$0].id }, movable.map {
            CGRect(x: 0, y: ranges[$0].lowerBound, width: 0, height: ranges[$0].upperBound - ranges[$0].lowerBound)
        })
    }

    private func dragColumn(_ key: String, by distance: CGFloat) {
        let (ids, frames) = columnFrames
        guard let from = ids.firstIndex(of: key) else { return }
        dropTarget = columns.drag(ids, frames: frames, from: from, by: distance)
    }

    private func dropColumn(_ key: String) {
        let (ids, frames) = columnFrames
        guard let from = ids.firstIndex(of: key), let to = dropTarget else { return }
        dropTarget = nil
        columns.drop(ids, frames: frames, from: from, to: to) { if to != from { actions.moveColumn(key, ids[to]) } }
    }
}

// MARK: Pieces of behaviour

private struct TableShift: ViewModifier {
    let state: TableLineState
    func body(content: Content) -> some View { content.offset(y: state.shift) }
}

private struct TableClick: ViewModifier {
    let action: ((CGPoint, Bool) -> Void)?

    func body(content: Content) -> some View {
        if let action {
            content.onTapGesture(coordinateSpace: .local) { action($0, NSApp.currentEvent?.clickCount == 2) }
        } else {
            content
        }
    }
}

/// Says how far a virtual table has scrolled, a few rows at a time.
private struct TableWindow: ViewModifier {
    let step: CGFloat?
    let action: (CGFloat) -> Void

    func body(content: Content) -> some View {
        if let step {
            content.onGeometryChange(for: Int.self) { proxy in
                Int(((proxy.bounds(of: .scrollView(axis: .vertical))?.minY ?? 0) / step).rounded(.down))
            } action: { action(CGFloat($0) * step) }
        } else {
            content
        }
    }
}

private struct TableColumnDrag: ViewModifier {
    let isOn: Bool
    let move: (CGFloat) -> Void
    let end: () -> Void

    func body(content: Content) -> some View {
        if isOn {
            content.simultaneousGesture(
                DragGesture(minimumDistance: 5, coordinateSpace: .global)
                    .onChanged { move($0.translation.width) }
                    .onEnded { _ in end() }
            )
        } else {
            content
        }
    }
}
