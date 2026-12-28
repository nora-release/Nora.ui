import SwiftUI

/// Where a table's columns and rows ended up, for what follows them: the pinned columns, the
/// pointer and the scrolling. The layout writes it, and render effects read it off the main thread.
final class TableGeometry: @unchecked Sendable {
    struct Frames: Equatable {
        var columns: [Range<CGFloat>] = []
        var rows: [Range<CGFloat>] = []
        /// How far from its edge each pinned column stays, past those pinned outside it.
        var insets: [CGFloat] = []
        var headerHeight: CGFloat = 0
        var summaryHeight: CGFloat = 0
        var size = CGSize.zero
    }

    private let lock = NSLock()
    private var stored = Frames()
    /// The heights opened rows were seen at, which a virtual table counts with once they are gone.
    private var expansions: [TableRowKey: CGFloat] = [:]

    var frames: Frames {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }

    /// The part of the table that shows, in its own coordinates; for the pointer alone.
    @MainActor var visible = CGRect.infinite

    func inset(of column: Int) -> CGFloat {
        lock.withLock { stored.insets.indices.contains(column) ? stored.insets[column] : 0 }
    }

    /// Where a row is in the grid, and how tall the grid is.
    func place(of row: Int) -> (rows: Range<CGFloat>, height: CGFloat) {
        lock.withLock { (stored.rows.indices.contains(row) ? stored.rows[row] : 0 ..< 0, stored.size.height) }
    }

    func expansion(_ id: TableRowKey) -> CGFloat? { lock.withLock { expansions[id] } }
    func keep(_ height: CGFloat, of id: TableRowKey) { lock.withLock { expansions[id] = height } }

    /// The row at `y`, by its place in the grid.
    func row(at y: CGFloat) -> Int? {
        let rows = frames.rows
        var low = 0, high = rows.count
        while low < high {
            let middle = (low + high) / 2
            if rows[middle].upperBound <= y { low = middle + 1 } else { high = middle }
        }
        return low < rows.count && rows[low].contains(y) ? low : nil
    }
}

/// A row's id, for the layout to keep what it measured by; ids don't change.
struct TableRowKey: Hashable, @unchecked Sendable {
    let id: AnyHashable
}

/// The rows of the grid: those of the header, then each row with room for what it opens onto,
/// then those of the summary.
struct TableGridRows: Equatable {
    var header: Int
    var body: Int
    var summary: Int
    /// The summary is under the header rather than under the rows.
    var summaryOnTop = false

    var count: Int { header + body * 2 + summary }
    private var top: Int { header + (summaryOnTop ? summary : 0) }

    func row(_ index: Int) -> Int { top + index * 2 }
    func expansion(_ index: Int) -> Int { top + index * 2 + 1 }
    func summary(_ index: Int) -> Int { summaryOnTop ? header + index : header + body * 2 + index }
    var firstExpansion: Int { top + 1 }

    /// The body row at a place in the grid, if it is one.
    func index(of row: Int) -> Int? {
        let index = row - top
        return index >= 0 && index < body * 2 && index.isMultiple(of: 2) ? index / 2 : nil
    }
}

/// What a view of the grid is.
struct TableSlot: LayoutValueKey, Equatable {
    enum Kind { case cell, full, pane, band }

    static let defaultValue: TableSlot? = nil

    var kind: Kind
    var row = 0
    var column = 0
    var rowSpan = 1
    var columnSpan = 1

    static func cell(_ row: Int, _ column: Int, rows: Int = 1, columns: Int = 1) -> Self {
        .init(kind: .cell, row: row, column: column, rowSpan: rows, columnSpan: columns)
    }

    /// Takes the whole row, as wide as what shows of the table.
    static func full(_ row: Int) -> Self { .init(kind: .full, row: row) }
    /// Lies under a pinned column, from a row on.
    static func pane(_ column: Int, rows: Range<Int>) -> Self {
        .init(kind: .pane, row: rows.lowerBound, column: column, rowSpan: rows.count)
    }

    /// Lies under rows, as wide as the table.
    static func band(_ rows: Range<Int>) -> Self { .init(kind: .band, row: rows.lowerBound, rowSpan: rows.count) }
}

/// Lays a table out as HTML does: one grid for its header, rows and summary, whose cells may take
/// several columns and rows.
struct TableGrid: Layout {
    var tracks: [TableMath.Track]
    var pins: [TableColumnFixed?]
    var mode: TableLayoutMode
    var rows: TableGridRows
    /// Wider than what shows of it, it scrolls sideways.
    var viewport: CGFloat?
    /// The height every row has, for a table that only draws those that show.
    var rowHeight: CGFloat?
    /// The rows a virtual table has open, by their place in the grid.
    var expansions: [Int: TableRowKey] = [:]
    let geometry: TableGeometry

    /// How wide each column's cells would be on one line, and its header.
    struct Ideals {
        var cells: [CGFloat]
        var headers: [CGFloat]
    }

    struct Cache {
        var ideals: Ideals?
        var frames: [CGFloat: TableGeometry.Frames] = [:]
    }

    func makeCache(subviews _: Subviews) -> Cache { Cache() }
    func updateCache(_ cache: inout Cache, subviews _: Subviews) { cache = Cache() }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        frames(width: proposal.width, subviews: subviews, cache: &cache).size
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        let frames = frames(width: bounds.width, subviews: subviews, cache: &cache)
        if geometry.frames != frames { geometry.frames = frames }
        for subview in subviews {
            guard let slot = subview[TableSlot.self], frames.rows.indices.contains(slot.row) else { continue }
            let top = frames.rows[slot.row].lowerBound
            let bottom = frames.rows[min(slot.row + slot.rowSpan, frames.rows.count) - 1].upperBound
            var (left, right) = (CGFloat(0), frames.size.width)
            switch slot.kind {
            case .cell, .pane:
                guard frames.columns.indices.contains(slot.column) else { continue }
                left = frames.columns[slot.column].lowerBound
                right = frames.columns[min(slot.column + slot.columnSpan, frames.columns.count) - 1].upperBound
            case .full: right = viewport.map { min($0, right) } ?? right
            case .band: break
            }
            subview.place(
                at: CGPoint(x: bounds.minX + left, y: bounds.minY + top), anchor: .topLeading,
                proposal: ProposedViewSize(width: right - left, height: bottom - top)
            )
        }
    }

    // The default asks every cell for its guides, on each step of a scroll.
    func explicitAlignment(of _: HorizontalAlignment, in _: CGRect, proposal _: ProposedViewSize, subviews _: Subviews, cache _: inout Cache) -> CGFloat? { nil }
    func explicitAlignment(of _: VerticalAlignment, in _: CGRect, proposal _: ProposedViewSize, subviews _: Subviews, cache _: inout Cache) -> CGFloat? { nil }

    // MARK: Measuring

    private func frames(width: CGFloat?, subviews: Subviews, cache: inout Cache) -> TableGeometry.Frames {
        let ideals = mode == .auto || width == nil ? ideals(subviews, cache: &cache) : Ideals(cells: [], headers: [])
        // Asked how small it can be, it says how wide it would be at its narrowest.
        let width = width.map { $0 == .infinity ? ideals.cells.reduce(0, +) : max($0, 0) } ?? ideals.cells.reduce(0, +)
        if let known = cache.frames[width] { return known }
        let widths = TableMath.snapped(
            mode == .auto
                ? TableMath.autoWidths(tracks, ideals: ideals.cells, floors: ideals.headers, available: width)
                : TableMath.fixedWidths(tracks, available: width, canOverflow: false)
        )
        var frames = TableGeometry.Frames(columns: ranges(widths), insets: insets(widths))
        let heights = heights(subviews, frames: frames, width: width)
        frames.rows = ranges(heights)
        frames.headerHeight = heights.prefix(rows.header).reduce(0, +)
        frames.summaryHeight = (0 ..< rows.summary).map { heights[rows.summary($0)] }.reduce(0, +)
        frames.size = CGSize(width: max(width, 0), height: heights.reduce(0, +))
        cache.frames[width] = frames
        return frames
    }

    private func ideals(_ subviews: Subviews, cache: inout Cache) -> Ideals {
        if let ideals = cache.ideals { return ideals }
        var ideals = Array(repeating: CGFloat(0), count: tracks.count)
        var headers = ideals
        var spans: [(slot: TableSlot, width: CGFloat)] = []
        for subview in subviews {
            guard let slot = subview[TableSlot.self], slot.kind == .cell, tracks.indices.contains(slot.column) else { continue }
            let width = subview.sizeThatFits(.unspecified).width.rounded(.up)
            guard slot.columnSpan == 1 else {
                spans.append((slot, width))
                continue
            }
            ideals[slot.column] = max(ideals[slot.column], width)
            if slot.row < rows.header { headers[slot.column] = max(headers[slot.column], width) }
        }
        // A cell over several columns widens them alike when they are too narrow for it.
        for (slot, width) in spans {
            let columns = slot.column ..< min(slot.column + slot.columnSpan, tracks.count)
            let short = width - columns.map { ideals[$0] }.reduce(0, +)
            guard short > 0 else { continue }
            for column in columns { ideals[column] += short / CGFloat(columns.count) }
        }
        let measured = Ideals(cells: ideals, headers: headers)
        cache.ideals = measured
        return measured
    }

    private func heights(_ subviews: Subviews, frames: TableGeometry.Frames, width: CGFloat) -> [CGFloat] {
        var heights = Array(repeating: CGFloat(0), count: rows.count)
        if let rowHeight { for index in 0 ..< rows.body { heights[rows.row(index)] = rowHeight } }
        for (row, id) in expansions { heights[row] = geometry.expansion(id) ?? 0 }
        var spans: [(slot: TableSlot, height: CGFloat)] = []
        for subview in subviews {
            guard let slot = subview[TableSlot.self], heights.indices.contains(slot.row) else { continue }
            switch slot.kind {
            case .pane, .band: continue
            case .full:
                let height = subview.sizeThatFits(ProposedViewSize(width: viewport.map { min($0, width) } ?? width, height: nil)).height
                heights[slot.row] = height
                if let id = expansions[slot.row] { geometry.keep(height, of: id) }
            case .cell:
                if rowHeight != nil, rows.index(of: slot.row) != nil { continue }
                guard frames.columns.indices.contains(slot.column) else { continue }
                let end = min(slot.column + slot.columnSpan, frames.columns.count) - 1
                let room = frames.columns[end].upperBound - frames.columns[slot.column].lowerBound
                let height = subview.sizeThatFits(ProposedViewSize(width: room, height: nil)).height.rounded(.up)
                if slot.rowSpan == 1 { heights[slot.row] = max(heights[slot.row], height) } else { spans.append((slot, height)) }
            }
        }
        for (slot, height) in spans {
            let covered = slot.row ..< min(slot.row + slot.rowSpan, rows.count)
            let short = height - covered.map { heights[$0] }.reduce(0, +)
            guard short > 0 else { continue }
            // Down in the last of them that is a row, rather than what one opens onto.
            let last = covered.last { rows.index(of: $0) != nil || heights[$0] > 0 } ?? covered.lowerBound
            heights[last] += short
        }
        return heights
    }

    private func insets(_ widths: [CGFloat]) -> [CGFloat] {
        var insets = Array(repeating: CGFloat(0), count: widths.count)
        var edge = CGFloat(0)
        for column in widths.indices where pins[column] == .start {
            insets[column] = edge
            edge += widths[column]
        }
        edge = 0
        for column in widths.indices.reversed() where pins[column] == .end {
            insets[column] = edge
            edge += widths[column]
        }
        return insets
    }

    private func ranges(_ lengths: [CGFloat]) -> [Range<CGFloat>] {
        var edge = CGFloat(0)
        return lengths.map { length in
            defer { edge += length }
            return edge ..< edge + length
        }
    }
}

// MARK: Staying in view

/// The edges a cell stays at while the table scrolls under it.
struct TablePin: Equatable {
    enum Vertical { case top, bottom }

    var column: Int?
    var side: TableColumnFixed?
    var row = 0
    var vertical: Vertical?

    var isOn: Bool { side != nil || vertical != nil }

    /// How far to move something from its place, and whether it is away from it.
    func shift(_ proxy: GeometryProxy, _ geometry: TableGeometry) -> CGSize {
        var shift = CGSize.zero
        if let side, let column, let visible = proxy.bounds(of: .scrollView(axis: .horizontal)) {
            let inset = geometry.inset(of: column)
            shift.width = switch side {
            case .start: max(0, visible.minX + inset)
            case .end: min(0, visible.maxX - inset - proxy.size.width)
            }
        }
        if let vertical, let visible = proxy.bounds(of: .scrollView(axis: .vertical)) {
            let place = geometry.place(of: row)
            shift.height = switch vertical {
            case .top: max(0, visible.minY + place.rows.lowerBound)
            case .bottom: min(0, visible.maxY - proxy.size.height - (place.height - place.rows.upperBound))
            }
        }
        return shift
    }
}

extension View {
    /// Keeps a cell at its edges.
    @ViewBuilder func tablePin(_ pin: TablePin, _ geometry: TableGeometry) -> some View {
        if pin.isOn {
            visualEffect { content, proxy in content.offset(pin.shift(proxy, geometry)) }
        } else {
            self
        }
    }
}
