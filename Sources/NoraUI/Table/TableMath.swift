import SwiftUI

/// A row and the rows under it.
struct TableNode<Row, ID: Hashable & SendableMetatype> {
    let row: Row
    let id: ID
    var children: [TableNode]

    static func nodes(_ rows: [Row], id: KeyPath<Row, ID>, children: ((Row) -> [Row]?)?) -> [TableNode] {
        rows.map { row in
            TableNode(row: row, id: row[keyPath: id], children: nodes(children?(row) ?? [], id: id, children: children))
        }
    }

    /// The node and all under it.
    var flat: [TableNode] { [self] + children.flatMap(\.flat) }

    func check(_ isDisabled: (Row) -> Bool) -> CheckNode<ID> {
        CheckNode(id: id, takesCheck: !isDisabled(row), children: children.map { $0.check(isDisabled) })
    }
}

/// A row as the table shows it.
struct TableRowModel<Row, ID: Hashable & SendableMetatype>: Identifiable {
    let row: Row
    let id: ID
    let depth: Int
    /// Its place on the page.
    let index: Int
    let hasChildren: Bool
}

/// A column that has no others under it, as it is laid out.
struct TableLeaf<Row>: Identifiable {
    let column: TableColumnType<Row>
    let fixed: TableColumnFixed?
    var id: String { column.key }
}

/// A cell of the header, which a group stretches over its columns.
struct TableHeaderCell<Row>: Identifiable {
    let column: TableColumnType<Row>
    let row: Int
    let col: Int
    let rowSpan: Int
    let colSpan: Int
    let isGroup: Bool
    var id: String { column.key }
}

enum TableMath {
    // MARK: Rows

    static func sorted<Row, ID>(_ nodes: [TableNode<Row, ID>], columns: [TableColumnType<Row>], sorts: [TableSort]) -> [TableNode<Row, ID>] {
        let running = sorts.compactMap { sort -> (compare: (Row, Row) -> ComparisonResult, order: TableSortOrder, priority: Int)? in
            guard let sorter = columns.first(where: { $0.key == sort.key })?.sorter, let compare = sorter.compare else { return nil }
            return (compare, sort.order, sorter.priority ?? 0)
        }.sorted { $0.priority > $1.priority }
        guard !running.isEmpty else { return nodes }

        func precedes(_ a: Row, _ b: Row) -> Bool? {
            for (compare, order, _) in running {
                let result = compare(a, b)
                if result != .orderedSame { return (result == .orderedAscending) == (order == .ascend) }
            }
            return nil
        }
        func sort(_ nodes: [TableNode<Row, ID>]) -> [TableNode<Row, ID>] {
            // Rows that are equal stay in the order they came in.
            nodes.enumerated().sorted { precedes($0.element.row, $1.element.row) ?? ($0.offset < $1.offset) }.map { _, node in
                var node = node
                node.children = sort(node.children)
                return node
            }
        }
        return sort(nodes)
    }

    /// The rows that pass every filtered column. One with rows under it stays while any of them do.
    static func filtered<Row, ID>(_ nodes: [TableNode<Row, ID>], columns: [TableColumnType<Row>], filters: [String: [String]]) -> [TableNode<Row, ID>] {
        columns.reduce(nodes) { nodes, column in
            guard let matches = column.filter?.matches, let values = filters[column.key], !values.isEmpty else { return nodes }
            func filter(_ nodes: [TableNode<Row, ID>]) -> [TableNode<Row, ID>] {
                nodes.compactMap { node in
                    var node = node
                    node.children = filter(node.children)
                    return !node.children.isEmpty || values.contains { matches($0, node.row) } ? node : nil
                }
            }
            return filter(nodes)
        }
    }

    /// The rows any text or number of which has `query` in it.
    static func searched<Row, ID>(_ nodes: [TableNode<Row, ID>], query: String) -> [TableNode<Row, ID>] {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return nodes }
        return nodes.filter { matches($0.row, query) }
    }

    private static func matches(_ value: Any, _ query: String, depth: Int = 0) -> Bool {
        if let text = value as? String { return text.localizedCaseInsensitiveContains(query) }
        if value is any Numeric { return "\(value)".contains(query) }
        guard depth < 4 else { return false }
        return Mirror(reflecting: value).children.contains { matches($0.value, query, depth: depth + 1) }
    }

    static func page<Item>(_ items: [Item], page: Int, size: Int) -> [Item] {
        let start = (max(page, 1) - 1) * max(size, 1)
        return Array(items.dropFirst(start).prefix(max(size, 1)))
    }

    static func rows<Row, ID>(_ nodes: [TableNode<Row, ID>], expanded: Set<ID>) -> [TableRowModel<Row, ID>] {
        var rows: [TableRowModel<Row, ID>] = []
        func walk(_ nodes: [TableNode<Row, ID>], depth: Int) {
            for node in nodes {
                rows.append(TableRowModel(row: node.row, id: node.id, depth: depth, index: rows.count, hasChildren: !node.children.isEmpty))
                if expanded.contains(node.id) { walk(node.children, depth: depth + 1) }
            }
        }
        walk(nodes, depth: 0)
        return rows
    }

    /// The sorting after a click on a column: the next of its directions, or none after the last.
    static func nextOrder(_ order: TableSortOrder?, in directions: [TableSortOrder]) -> TableSortOrder? {
        guard let order else { return directions.first }
        guard let index = directions.firstIndex(of: order), index + 1 < directions.count else { return nil }
        return directions[index + 1]
    }

    static func sorts<Row>(_ sorts: [TableSort], clicking column: TableColumnType<Row>, columns: [TableColumnType<Row>]) -> [TableSort] {
        guard let sorter = column.sorter else { return sorts }
        // Columns sort together only while all of them say in which order they do.
        let others = sorter.priority == nil ? [] : sorts.filter { sort in
            sort.key != column.key && columns.first { $0.key == sort.key }?.sorter?.priority != nil
        }
        guard let next = nextOrder(sorts.first { $0.key == column.key }?.order, in: sorter.directions) else { return others }
        return others + [TableSort(column.key, next)]
    }

    // MARK: Columns

    static func leaves<Row>(_ columns: [TableColumnType<Row>], fixed: TableColumnFixed? = nil) -> [TableLeaf<Row>] {
        columns.flatMap { column in
            column.children.isEmpty
                ? [TableLeaf(column: column, fixed: column.fixed ?? fixed)]
                : leaves(column.children, fixed: column.fixed ?? fixed)
        }
    }

    static func visible<Row>(_ columns: [TableColumnType<Row>]) -> [TableColumnType<Row>] {
        columns.compactMap { column in
            guard !column.hidden else { return nil }
            guard !column.children.isEmpty else { return column }
            var column = column
            column.children = visible(column.children)
            return column.children.isEmpty ? nil : column
        }
    }

    static func depth<Row>(_ columns: [TableColumnType<Row>]) -> Int {
        1 + (columns.filter { !$0.children.isEmpty }.map { depth($0.children) }.max() ?? 0)
    }

    static func headerCells<Row>(_ columns: [TableColumnType<Row>]) -> [TableHeaderCell<Row>] {
        let rows = depth(columns)
        var cells: [TableHeaderCell<Row>] = []
        func walk(_ columns: [TableColumnType<Row>], row: Int, from start: Int) {
            var col = start
            for column in columns {
                let isGroup = !column.children.isEmpty
                let width = isGroup ? leaves(column.children).count : 1
                if isGroup {
                    cells.append(.init(column: column, row: row, col: col, rowSpan: 1, colSpan: width, isGroup: true))
                    walk(column.children, row: row + 1, from: col)
                } else if column.headerSpan > 0 {
                    cells.append(.init(column: column, row: row, col: col, rowSpan: rows - row, colSpan: column.headerSpan, isGroup: false))
                }
                col += width
            }
        }
        walk(columns, row: 0, from: 0)
        return cells
    }

    // MARK: Widths

    /// What a column asks for.
    struct Track: Equatable {
        var width: TableColumnWidth?
        var minWidth: CGFloat?
        /// How much narrower than on one line its header can be.
        var slack: CGFloat = 0
    }

    /// Columns as wide as they say, the others sharing what is left. With room left over by
    /// columns that all say, they grow alike; `canOverflow` says what happens with too little.
    static func fixedWidths(_ tracks: [Track], available: CGFloat, canOverflow: Bool) -> [CGFloat] {
        let said = tracks.map { $0.width?.resolved(in: available) }
        let sum = said.compactMap(\.self).reduce(0, +)
        let open = said.count { $0 == nil }
        if open > 0 {
            let share = max(48, (available - sum) / CGFloat(open))
            let widths = zip(said, tracks).map { $0 ?? max(share, $1.minWidth ?? 0) }
            return fit(widths, to: available, canOverflow: canOverflow)
        }
        guard sum > 0 else { return said.map { $0 ?? 0 } }
        let widths = said.map { $0 ?? 0 }
        return sum < available ? widths.map { $0 * available / sum } : fit(widths, to: available, canOverflow: canOverflow)
    }

    /// Columns by what they hold: the room left over goes to them by how wide they are. With too
    /// little, the widest of those that don't say a width give way first, then those that do, none
    /// below its header's width in `floors` until nothing else is left to give.
    static func autoWidths(_ tracks: [Track], ideals: [CGFloat], floors: [CGFloat]? = nil, available: CGFloat) -> [CGFloat] {
        let said = tracks.map { $0.width?.resolved(in: available) }
        // A header is never cut within a word, as in HTML.
        let headers = tracks.indices.map { max(tracks[$0].minWidth ?? 0, (floors?[$0] ?? 0) - tracks[$0].slack) }
        let widths = tracks.indices.map { max(said[$0] ?? ideals[$0], headers[$0]) }
        let sum = widths.reduce(0, +)
        let open = said.indices.filter { said[$0] == nil }
        if sum <= available {
            let grows = open.isEmpty ? Array(widths.indices) : open
            let base = grows.map { widths[$0] }.reduce(0, +)
            guard base > 0 else { return widths }
            return widths.enumerated().map { index, width in
                grows.contains(index) ? width + (available - sum) * width / base : width
            }
        }
        let least = widths.indices.map { min(widths[$0], max(headers[$0], 48)) }
        guard least.reduce(0, +) < available else { return fit(least, to: available, canOverflow: false) }
        var result = widths
        let closed = said.indices.filter { said[$0] != nil }
        for group in [open, closed] where !group.isEmpty {
            let others = result.indices.filter { !group.contains($0) }.map { result[$0] }.reduce(0, +)
            let shrunk = shrink(group.map { widths[$0] }, floors: group.map { least[$0] }, room: available - others)
            for (index, width) in zip(group, shrunk) { result[index] = width }
        }
        return result
    }

    /// `widths` with their edges on whole points, so that colours of neighbours don't overlap.
    static func snapped(_ widths: [CGFloat]) -> [CGFloat] {
        var (edge, snapped) = (CGFloat(0), CGFloat(0))
        return widths.map { width in
            edge += width
            defer { snapped = edge.rounded() }
            return edge.rounded() - snapped
        }
    }

    /// `widths` with the widest cut down alike to fill `room`, none below its floor.
    private static func shrink(_ widths: [CGFloat], floors: [CGFloat], room: CGFloat) -> [CGFloat] {
        var atFloor = Set<Int>()
        while atFloor.count < widths.count {
            let free = widths.indices.filter { !atFloor.contains($0) }
            let cap = cap(free.map { widths[$0] }, room: room - atFloor.map { floors[$0] }.reduce(0, +))
            let below = free.filter { min(widths[$0], cap) < floors[$0] }
            if below.isEmpty { return widths.indices.map { atFloor.contains($0) ? floors[$0] : min(widths[$0], cap) } }
            atFloor.formUnion(below)
        }
        return floors
    }

    private static func fit(_ widths: [CGFloat], to available: CGFloat, canOverflow: Bool) -> [CGFloat] {
        let sum = widths.reduce(0, +)
        guard !canOverflow, sum > available, sum > 0 else { return widths }
        return widths.map { $0 * available / sum }
    }

    /// The width that, as the most any of them takes, makes them fill `room`.
    private static func cap(_ widths: [CGFloat], room: CGFloat) -> CGFloat {
        var room = room
        let sorted = widths.sorted()
        for (index, width) in sorted.enumerated() {
            let share = room / CGFloat(sorted.count - index)
            if width >= share { return share }
            room -= width
        }
        return .infinity
    }
}
