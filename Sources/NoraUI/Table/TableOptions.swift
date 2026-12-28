import SwiftUI

public enum TableVariant: String, CaseIterable, Sendable {
    case borderless, outlined, filled
}

public enum TableSize: String, CaseIterable, Sendable {
    case small, middle, large

    /// The room around a cell's content.
    var padding: CGSize {
        switch self {
        case .small: CGSize(width: 12, height: 8)
        case .middle: CGSize(width: 16, height: 12)
        case .large: CGSize(width: 16, height: 16)
        }
    }

    /// A row of one line, with the rule under it.
    var rowHeight: CGFloat { padding.height * 2 + TableMetrics.line + 1 }
}

enum TableMetrics {
    /// A line of a cell's text.
    static let line: CGFloat = 22
    static let radius: CGFloat = 12
    static let expandWidth: CGFloat = 48
}

public enum TableSortOrder: String, CaseIterable, Sendable {
    case ascend, descend
}

public struct TableSort: Hashable, Sendable {
    /// The column's key.
    public var key: String
    public var order: TableSortOrder

    public init(_ key: String, _ order: TableSortOrder) {
        self.key = key
        self.order = order
    }
}

/// What a table shows of its rows: how they are sorted and filtered, which page, and what is
/// searched for.
public struct TableQuery: Hashable, Sendable {
    /// The columns sorted by, in the order they were clicked.
    public var sorts: [TableSort]
    /// The picked values of each filtered column, by its key.
    public var filters: [String: [String]]
    public var page: Int
    public var pageSize: Int
    public var search: String

    public init(sorts: [TableSort] = [], filters: [String: [String]] = [:], page: Int = 1, pageSize: Int = 10, search: String = "") {
        self.sorts = sorts
        self.filters = filters
        self.page = page
        self.pageSize = pageSize
        self.search = search
    }

    func order(of key: String) -> TableSortOrder? { sorts.first { $0.key == key }?.order }
}

/// What the person did that changed the query.
public enum TableAction: String, Sendable {
    case paginate, sort, filter, search
}

public enum TablePaginationPlacement: String, CaseIterable, Sendable {
    case topStart, topCenter, topEnd, bottomStart, bottomCenter, bottomEnd

    var isTop: Bool { self == .topStart || self == .topCenter || self == .topEnd }
    var align: PaginationAlign {
        switch self {
        case .topStart, .bottomStart: .start
        case .topCenter, .bottomCenter: .center
        case .topEnd, .bottomEnd: .end
        }
    }
}

public enum TablePaginationVariant: String, CaseIterable, Sendable {
    /// The Pagination bar.
    case `default`
    /// A line under the table, "1-5 of 8 ‹ 1 / 2 ›", which is not there while every row fits.
    case compact
}

public struct TablePagination {
    public var pageSize: Int
    /// How many rows the server has: the rows given are then the page itself.
    public var total: Int?
    /// Up to one place over the table and one under it.
    public var placement: [TablePaginationPlacement]
    public var variant: TablePaginationVariant
    public var pageSizeOptions: [Int]
    /// Shown without it once there are more than 50 rows.
    public var showSizeChanger: Bool?
    public var showQuickJumper: PaginationQuickJumper
    public var simple: PaginationSimple
    public var showTotal: ((_ total: Int, _ range: (Int, Int)) -> String)?
    public var hideOnSinglePage: Bool
    public var disabled: Bool
    /// Small without it, middle for a large table.
    public var size: PaginationSize?

    public init(
        pageSize: Int = 10,
        total: Int? = nil,
        placement: [TablePaginationPlacement] = [.bottomEnd],
        variant: TablePaginationVariant = .default,
        pageSizeOptions: [Int] = [10, 20, 50, 100],
        showSizeChanger: Bool? = nil,
        showQuickJumper: PaginationQuickJumper = false,
        simple: PaginationSimple = false,
        hideOnSinglePage: Bool = false,
        disabled: Bool = false,
        size: PaginationSize? = nil,
        showTotal: ((_ total: Int, _ range: (Int, Int)) -> String)? = nil
    ) {
        self.pageSize = pageSize
        self.total = total
        self.placement = placement
        self.variant = variant
        self.pageSizeOptions = pageSizeOptions
        self.showSizeChanger = showSizeChanger
        self.showQuickJumper = showQuickJumper
        self.simple = simple
        self.hideOnSinglePage = hideOnSinglePage
        self.disabled = disabled
        self.size = size
        self.showTotal = showTotal
    }
}

public struct TableScroll: Equatable, Sendable {
    /// The table's own width: it scrolls sideways where there is less room.
    public var x: CGFloat?
    /// The most its rows take: they scroll under the header past it.
    public var y: CGFloat?
    /// Goes back to the first row when the page, the sorting or the filters change.
    public var toFirstRowOnChange: Bool

    public init(x: CGFloat? = nil, y: CGFloat? = nil, toFirstRowOnChange: Bool = true) {
        self.x = x
        self.y = y
        self.toFirstRowOnChange = toFirstRowOnChange
    }
}

public enum TableLayoutMode: String, CaseIterable, Sendable {
    /// Columns as wide as what they hold.
    case auto
    /// Columns as wide as they say, the others sharing what is left.
    case fixed
}

/// Where the hint of what the next click sorts by shows.
public enum TableSorterTooltip: String, CaseIterable, Sendable {
    case off
    case fullHeader = "full-header"
    case sorterIcon = "sorter-icon"
}

/// Scrolls a table that has a scroll of its own.
@MainActor
public final class TableProxy {
    public enum Align: String, CaseIterable, Sendable { case start, end, nearest }

    var scroll: ((Int, Align, CGFloat) -> Void)?
    var scrollTop: ((CGFloat) -> Void)?
    var index: ((AnyHashable) -> Int?)?

    public init() {}

    /// Brings a row of the page into view.
    public func scrollTo(index: Int, align: Align = .nearest, offset: CGFloat = 0) {
        scroll?(index, align, offset)
    }

    public func scrollTo(id: some Hashable, align: Align = .nearest, offset: CGFloat = 0) {
        guard let index = index?(AnyHashable(id)) else { return }
        scroll?(index, align, offset)
    }

    /// Scrolls to a distance from the top.
    public func scrollTo(top: CGFloat) {
        scrollTop?(top)
    }
}
