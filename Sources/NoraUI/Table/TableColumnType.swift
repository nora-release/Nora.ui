import Hugeicons
import SwiftUI

public enum TableColumnWidth: Hashable, Sendable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case points(CGFloat)
    /// A share of the table's width, from 0 to 100.
    case percent(CGFloat)

    public init(integerLiteral value: Int) { self = .points(CGFloat(value)) }
    public init(floatLiteral value: Double) { self = .points(CGFloat(value)) }

    func resolved(in width: CGFloat) -> CGFloat {
        switch self {
        case let .points(points): points
        case let .percent(percent): width * percent / 100
        }
    }
}

/// The edge a column stays at while the others scroll under it.
public enum TableColumnFixed: String, CaseIterable, Sendable {
    case start, end
}

/// Whether a column keeps to one line. The whole text shows as a tooltip unless `showTitle` is off.
public struct TableEllipsis: Hashable, Sendable, ExpressibleByBooleanLiteral {
    public var isOn: Bool
    public var showTitle: Bool

    public init(_ isOn: Bool = true, showTitle: Bool = true) {
        self.isOn = isOn
        self.showTitle = showTitle
    }

    public init(booleanLiteral value: Bool) { self.init(value) }
}

/// How many columns and rows a cell takes. Zero leaves it out, covered by the one before it.
public struct TableCellSpan: Hashable, Sendable {
    public var columns: Int
    public var rows: Int

    public init(columns: Int = 1, rows: Int = 1) {
        self.columns = columns
        self.rows = rows
    }
}

public struct TableFilterOption: Hashable, Sendable {
    public var text: String
    public var value: String
    /// Makes it a group of options.
    public var children: [TableFilterOption]

    public init(_ text: String, value: String? = nil, children: [TableFilterOption] = []) {
        self.text = text
        self.value = value ?? text
        self.children = children
    }

    /// Its value and those under it.
    static func values(_ options: [TableFilterOption]) -> [String] {
        options.flatMap { [$0.value] + values($0.children) }
    }
}

public enum TableFilterMode: String, CaseIterable, Sendable {
    case menu, tree
}

/// Whether a filter panel has a search box, and what its text matches.
public struct TableFilterSearch: ExpressibleByBooleanLiteral {
    var matches: ((String, TableFilterOption) -> Bool)?

    public init(booleanLiteral value: Bool) {
        matches = value ? { $1.text.localizedCaseInsensitiveContains($0) } : nil
    }

    /// Decides for itself which options the text matches.
    public static func matching(_ matches: @escaping (String, TableFilterOption) -> Bool) -> Self {
        var search: Self = true
        search.matches = matches
        return search
    }
}

/// A column of a ``Table``, or a group of them under one header.
public struct TableColumnType<Row>: Identifiable {
    enum Kind { case data, expand, selection }

    struct Sorter {
        /// Without it the rows are left as they are, for a server to sort.
        var compare: ((Row, Row) -> ComparisonResult)?
        /// Sorts together with other columns that have one, the highest first.
        var priority: Int?
        var initial: TableSortOrder?
        var directions: [TableSortOrder]
        var icon: ((TableSortOrder?) -> AnyView)?
    }

    struct Filter {
        var options: [TableFilterOption]
        var mode: TableFilterMode
        var multiple: Bool
        var search: TableFilterSearch
        var initial: [String]
        var resetsToInitial: Bool
        var appliesOnClose: Bool
        /// Without it the rows are left as they are, for a server to filter.
        var matches: ((String, Row) -> Bool)?
        var icon: Hugeicon
        var panel: ((TableFilterDraft) -> AnyView)?
    }

    public var title: String
    public var key: String
    public var width: TableColumnWidth?
    /// The least it is while its width goes by what it holds.
    public var minWidth: CGFloat?
    public var align: HorizontalAlignment?
    public var fixed: TableColumnFixed?
    public var ellipsis: TableEllipsis?
    public var hidden: Bool
    /// How many columns its header takes. Zero leaves it out.
    public var headerSpan: Int
    public var children: [TableColumnType]

    var kind = Kind.data
    var text: ((Row) -> String)?
    var cell: ((Row, Int) -> AnyView)?
    var titleView: AnyView?
    var span: ((Row, Int) -> TableCellSpan)?
    var sorter: Sorter?
    var filter: Filter?

    public var id: String { key }

    /// A column that says `value` of each row.
    public init(
        _ title: String,
        key: String? = nil,
        value: @escaping (Row) -> some CustomStringConvertible,
        width: TableColumnWidth? = nil,
        minWidth: CGFloat? = nil,
        align: HorizontalAlignment? = nil,
        fixed: TableColumnFixed? = nil,
        ellipsis: TableEllipsis? = nil,
        hidden: Bool = false,
        headerSpan: Int = 1
    ) {
        self.init(
            title: title, key: key, width: width, minWidth: minWidth, align: align, fixed: fixed,
            ellipsis: ellipsis, hidden: hidden, headerSpan: headerSpan, children: []
        )
        text = { value($0).description }
    }

    /// A column that draws each row's cell, which is given its place on the page.
    public init(
        _ title: String,
        key: String? = nil,
        width: TableColumnWidth? = nil,
        minWidth: CGFloat? = nil,
        align: HorizontalAlignment? = nil,
        fixed: TableColumnFixed? = nil,
        ellipsis: TableEllipsis? = nil,
        hidden: Bool = false,
        headerSpan: Int = 1,
        @ViewBuilder cell: @escaping (Row, Int) -> some View
    ) {
        self.init(
            title: title, key: key, width: width, minWidth: minWidth, align: align, fixed: fixed,
            ellipsis: ellipsis, hidden: hidden, headerSpan: headerSpan, children: []
        )
        self.cell = { AnyView(cell($0, $1)) }
    }

    public init(
        _ title: String,
        key: String? = nil,
        width: TableColumnWidth? = nil,
        minWidth: CGFloat? = nil,
        align: HorizontalAlignment? = nil,
        fixed: TableColumnFixed? = nil,
        ellipsis: TableEllipsis? = nil,
        hidden: Bool = false,
        headerSpan: Int = 1,
        @ViewBuilder cell: @escaping (Row) -> some View
    ) {
        self.init(
            title, key: key, width: width, minWidth: minWidth, align: align, fixed: fixed,
            ellipsis: ellipsis, hidden: hidden, headerSpan: headerSpan
        ) { row, _ in cell(row) }
    }

    /// Columns under one header.
    public init(
        _ title: String, key: String? = nil, align: HorizontalAlignment? = nil, fixed: TableColumnFixed? = nil,
        hidden: Bool = false, children: [TableColumnType]
    ) {
        self.init(
            title: title, key: key, width: nil, minWidth: nil, align: align, fixed: fixed,
            ellipsis: nil, hidden: hidden, headerSpan: 1, children: children
        )
    }

    private init(
        title: String, key: String?, width: TableColumnWidth?, minWidth: CGFloat?, align: HorizontalAlignment?,
        fixed: TableColumnFixed?, ellipsis: TableEllipsis?, hidden: Bool, headerSpan: Int, children: [TableColumnType]
    ) {
        self.title = title
        self.key = key ?? title
        self.width = width
        self.minWidth = minWidth
        self.align = align
        self.fixed = fixed
        self.ellipsis = ellipsis
        self.hidden = hidden
        self.headerSpan = headerSpan
        self.children = children
    }

    /// Where the expand arrows go, in place of before the other columns.
    public static var expand: Self { placeholder(.expand, key: "nora.table.expand") }
    /// Where the checkboxes go, in place of before the other columns.
    public static var selection: Self { placeholder(.selection, key: "nora.table.selection") }

    private static func placeholder(_ kind: Kind, key: String) -> Self {
        var column = Self(
            title: "", key: key, width: nil, minWidth: nil, align: nil, fixed: nil,
            ellipsis: nil, hidden: false, headerSpan: 1, children: []
        )
        column.kind = kind
        return column
    }
}

// MARK: Sorting, filtering and merging

public extension TableColumnType {
    /// Sorts by a value of the rows.
    ///
    /// - Parameters:
    ///   - multiple: Sorts together with other columns that have one, the highest first.
    ///   - initial: How it is sorted at first.
    ///   - directions: What clicks go through, before the sorting is taken off.
    func sorter(
        by value: @escaping (Row) -> some Comparable,
        multiple: Int? = nil,
        initial: TableSortOrder? = nil,
        directions: [TableSortOrder] = [.ascend, .descend]
    ) -> Self {
        sorter(multiple: multiple, initial: initial, directions: directions) { a, b in
            let (a, b) = (value(a), value(b))
            return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
        }
    }

    /// Sorts by a comparison of the rows; without one the rows are left for a server to sort.
    func sorter(
        multiple: Int? = nil,
        initial: TableSortOrder? = nil,
        directions: [TableSortOrder] = [.ascend, .descend],
        compare: ((Row, Row) -> ComparisonResult)? = nil
    ) -> Self {
        var column = self
        column.sorter = Sorter(compare: compare, priority: multiple, initial: initial, directions: directions)
        return column
    }

    /// Draws the sorting in place of the arrows. Put it after `sorter`.
    func sortIcon(@ViewBuilder _ icon: @escaping (TableSortOrder?) -> some View) -> Self {
        var column = self
        column.sorter?.icon = { AnyView(icon($0)) }
        return column
    }

    /// Filters by picking among options.
    ///
    /// - Parameters:
    ///   - multiple: Whether more than one can be picked.
    ///   - initial: The values picked at first.
    ///   - resetsToInitial: Reset goes back to `initial`, rather than to nothing.
    ///   - appliesOnClose: Closing the panel applies what was picked, as OK does.
    ///   - matches: Whether a row passes a value; without it the rows are left for a server to filter.
    func filters(
        _ options: [TableFilterOption],
        mode: TableFilterMode = .menu,
        multiple: Bool = true,
        search: TableFilterSearch = false,
        initial: [String] = [],
        resetsToInitial: Bool = false,
        appliesOnClose: Bool = true,
        icon: Hugeicon = .filterHorizontal,
        matches: ((String, Row) -> Bool)? = nil
    ) -> Self {
        var column = self
        column.filter = Filter(
            options: options, mode: mode, multiple: multiple, search: search, initial: initial,
            resetsToInitial: resetsToInitial, appliesOnClose: appliesOnClose, matches: matches, icon: icon
        )
        return column
    }

    /// Filters with a panel of your own, which works on a draft and confirms it.
    func filterPanel(
        initial: [String] = [],
        icon: Hugeicon = .filterHorizontal,
        matches: ((String, Row) -> Bool)? = nil,
        @ViewBuilder panel: @escaping (TableFilterDraft) -> some View
    ) -> Self {
        var column = filters([], initial: initial, icon: icon, matches: matches)
        column.filter?.appliesOnClose = false
        column.filter?.panel = { AnyView(panel($0)) }
        return column
    }

    /// Merges cells: each says how many columns and rows it takes, and zero leaves it out.
    func span(_ span: @escaping (Row, Int) -> TableCellSpan) -> Self {
        var column = self
        column.span = span
        return column
    }

    /// Draws the header in place of the title.
    func header(@ViewBuilder _ title: () -> some View) -> Self {
        var column = self
        column.titleView = AnyView(title())
        return column
    }
}
