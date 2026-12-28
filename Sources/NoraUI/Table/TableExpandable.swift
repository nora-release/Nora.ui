import SwiftUI

/// Rows that open: onto content of their own, or onto the rows under them.
public struct TableExpandable<Row, ID: Hashable> {
    var keys: Binding<[ID]>?
    var initial: [ID]
    var expandsAll: Bool
    var children: ((Row) -> [Row]?)?
    var content: ((Row, Int) -> AnyView)?
    var isTable: Bool
    var isExpandable: (Row) -> Bool
    var expandRowByClick: Bool
    var showColumn: Bool
    var columnWidth: CGFloat
    var columnTitle: String
    var fixed: TableColumnFixed?
    var indentSize: CGFloat
    var onExpand: ((Bool, Row) -> Void)?
    var icon: ((TableExpandIcon) -> AnyView)?

    /// Rows that open onto content of their own.
    ///
    /// - Parameters:
    ///   - keys: The open rows; without it the table keeps them, from `initial`.
    ///   - isTable: The content is a table, which fills the row after the arrow.
    ///   - expandRowByClick: A click anywhere on a row opens it.
    ///   - showColumn: Whether there is a column of arrows.
    public init(
        _ keys: Binding<[ID]>? = nil,
        initial: [ID] = [],
        expandsAll: Bool = false,
        isTable: Bool = false,
        expandRowByClick: Bool = false,
        showColumn: Bool = true,
        columnWidth: CGFloat = 48,
        columnTitle: String = "",
        fixed: TableColumnFixed? = nil,
        isExpandable: @escaping (Row) -> Bool = { _ in true },
        onExpand: ((Bool, Row) -> Void)? = nil,
        @ViewBuilder content: @escaping (Row) -> some View
    ) {
        self.keys = keys
        self.initial = initial
        self.expandsAll = expandsAll
        self.isTable = isTable
        self.expandRowByClick = expandRowByClick
        self.showColumn = showColumn
        self.columnWidth = columnWidth
        self.columnTitle = columnTitle
        self.fixed = fixed
        self.isExpandable = isExpandable
        indentSize = 15
        self.onExpand = onExpand
        self.content = { row, _ in AnyView(content(row)) }
    }

    /// Rows that open onto the rows under them.
    ///
    /// - Parameter indentSize: How far each level is set in.
    public init(
        children: @escaping (Row) -> [Row]?,
        keys: Binding<[ID]>? = nil,
        initial: [ID] = [],
        expandsAll: Bool = false,
        expandRowByClick: Bool = false,
        indentSize: CGFloat = 15,
        onExpand: ((Bool, Row) -> Void)? = nil
    ) {
        self.keys = keys
        self.initial = initial
        self.expandsAll = expandsAll
        self.children = children
        isTable = false
        isExpandable = { _ in true }
        self.expandRowByClick = expandRowByClick
        showColumn = false
        columnWidth = TableMetrics.expandWidth
        columnTitle = ""
        self.indentSize = indentSize
        self.onExpand = onExpand
    }

    /// Draws the arrow of each row.
    public func icon(@ViewBuilder _ icon: @escaping (TableExpandIcon) -> some View) -> Self {
        var expandable = self
        expandable.icon = { AnyView(icon($0)) }
        return expandable
    }
}

/// What a row's own arrow is given.
public struct TableExpandIcon {
    public let isExpanded: Bool
    /// Whether the row has anything to open.
    public let isExpandable: Bool
    public let toggle: () -> Void
}
