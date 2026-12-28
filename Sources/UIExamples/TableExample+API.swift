import SwiftUI
import ThemeKit

/// The parameters of Table and what it is built from.
struct TableAPI: View {
    private typealias Row = APITable.Row

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Table", Self.table)
            section("Added to a table", Self.modifiers)
            section("TableColumnType", Self.column)
            section("Added to a column", Self.columnModifiers)
            section("TablePagination", Self.pagination)
            section("TableRowSelection", Self.selection)
            section("TableExpandable", Self.expandable)
            section("TableQuery", Self.query)
            section("TableScroll and TableProxy", Self.scroll)
        }
    }

    @ViewBuilder private func section(_ title: String, _ rows: [Row]) -> some View {
        SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
        APITable(rows: rows)
    }

    private static let table: [Row] = [
        .init(property: "rows", description: "The rows", type: "[Row]", defaultValue: "-"),
        .init(property: "id", description: "Tells a row from the others; not needed for Identifiable rows", type: "KeyPath<Row, ID>", defaultValue: "\\.id"),
        .init(property: "columns", description: "The columns, below", type: "[TableColumnType<Row>]", defaultValue: "-"),
        .init(property: "variant", description: "Bare, in a frame, or on a fill", type: "TableVariant", defaultValue: ".borderless"),
        .init(property: "size", description: "How much room the cells have", type: "TableSize", defaultValue: ".middle"),
        .init(property: "layout", description: "Columns as wide as what they hold, or as they say. By what they hold unless one is pinned, keeps to one line, or the rows scroll", type: "TableLayoutMode?", defaultValue: "-"),
        .init(property: "query", description: "The sorting, filters, page and search; without it the table keeps them", type: "Binding<TableQuery>?", defaultValue: "-"),
        .init(property: "pagination", description: "The pager, below; nil shows every row", type: "TablePagination?", defaultValue: ".init()"),
        .init(property: "selection", description: "A column of checkboxes or radios, below", type: "TableRowSelection?", defaultValue: "-"),
        .init(property: "expandable", description: "Rows that open, below", type: "TableExpandable?", defaultValue: "-"),
        .init(property: "scroll", description: "How wide the table is, and how tall its rows may get before they scroll", type: "TableScroll", defaultValue: ".init()"),
        .init(property: "sticky", description: "Keeps the header in view while the page scrolls", type: "Bool", defaultValue: "false"),
        .init(property: "virtual", description: "Draws only the rows in sight, each one line tall; needs scroll.y", type: "Bool", defaultValue: "false"),
        .init(property: "loading", description: "Placeholder rows, or a spinner over those there are", type: "Bool", defaultValue: "false"),
        .init(property: "loadingTip", description: "Under the spinner", type: "String?", defaultValue: "-"),
        .init(property: "title", description: "Over the table", type: "String?", defaultValue: "-"),
        .init(property: "titleBar", description: "Puts the title in a bar with how many rows there are", type: "Bool", defaultValue: "false"),
        .init(property: "searchable", description: "A box in that bar that searches the rows' texts and numbers", type: "Bool", defaultValue: "false"),
        .init(property: "showHeader", description: "Whether the header shows", type: "Bool", defaultValue: "true"),
        .init(property: "sorterTooltip", description: "What says how a click will sort: the header, its icon or nothing", type: "TableSorterTooltip", defaultValue: ".fullHeader"),
        .init(property: "rowHoverable", description: "Rows light up under the pointer", type: "Bool", defaultValue: "true"),
        .init(property: "emptyText", description: "Shown without rows", type: "String", defaultValue: "\"No data\""),
        .init(property: "emptyIcon", description: "Over that text", type: "Hugeicon?", defaultValue: ".inbox"),
        .init(property: "surface", description: "What the table lies on, which hides what scrolls under pinned columns", type: "Color?", defaultValue: "-"),
        .init(property: "proxy", description: "Scrolls the table, below", type: "TableProxy?", defaultValue: "-"),
        .init(property: "onRowClick", description: "A row was clicked", type: "((Row) -> Void)?", defaultValue: "-"),
        .init(property: "onRowDoubleClick", description: "A row was double-clicked", type: "((Row) -> Void)?", defaultValue: "-"),
        .init(property: "onChange", description: "The person sorted, filtered, searched or turned the page", type: "((TableQuery, TableAction) -> Void)?", defaultValue: "-"),
    ]

    private static let modifiers: [Row] = [
        .init(property: "title", description: "Draws the title, given the rows of the page", type: "([Row]) -> View", defaultValue: "-"),
        .init(property: "footer", description: "What stands under the rows", type: "([Row]) -> View", defaultValue: "-"),
        .init(property: "summary", description: "Rows that sum up those of the page; fixed keeps them at the top or the bottom", type: "(fixed:, ([Row]) -> [TableSummaryRow])", defaultValue: "-"),
        .init(property: "empty", description: "What it shows without rows", type: "() -> View", defaultValue: "-"),
        .init(property: "rowMenu", description: "A menu for a right-clicked row", type: "(Row) -> [DropdownMenuItem]", defaultValue: "-"),
        .init(property: "onReorder", description: "Lets a TableDragHandle move its row", type: "([Row]) -> Void", defaultValue: "-"),
        .init(property: "onReorderColumns", description: "Lets a header be dragged; given the columns' keys", type: "([String]) -> Void", defaultValue: "-"),
    ]

    private static let column: [Row] = [
        .init(property: "title", description: "The header", type: "String", defaultValue: "-"),
        .init(property: "key", description: "Tells it from the other columns", type: "String", defaultValue: "title"),
        .init(property: "value", description: "What a cell says", type: "(Row) -> CustomStringConvertible", defaultValue: "-"),
        .init(property: "cell", description: "Draws a cell, given its row and its place on the page", type: "(Row, Int) -> View", defaultValue: "-"),
        .init(property: "children", description: "Columns under this one, in place of a value", type: "[TableColumnType<Row>]", defaultValue: "[]"),
        .init(property: "width", description: "Points, or a percent of the table", type: "TableColumnWidth?", defaultValue: "-"),
        .init(property: "minWidth", description: "The least it takes", type: "CGFloat?", defaultValue: "-"),
        .init(property: "align", description: "Where cells and the header stand", type: "HorizontalAlignment?", defaultValue: ".leading"),
        .init(property: "fixed", description: "Stays at the start or the end while the table scrolls sideways", type: "TableColumnFixed?", defaultValue: "-"),
        .init(property: "ellipsis", description: "Keeps to one line, and says the whole on hover unless showTitle is off", type: "TableEllipsis?", defaultValue: "-"),
        .init(property: "hidden", description: "Leaves the column out", type: "Bool", defaultValue: "false"),
        .init(property: "headerSpan", description: "How many columns the header takes; zero leaves it out", type: "Int", defaultValue: "1"),
        .init(property: ".expand / .selection", description: "Where the arrows and the checkboxes go", type: "TableColumnType", defaultValue: "-"),
    ]

    private static let columnModifiers: [Row] = [
        .init(property: "sorter", description: "Sorts by a value or a comparison; without either a server sorts. multiple sorts with others, the highest first", type: "(by:multiple:initial:directions:)", defaultValue: "-"),
        .init(property: "sortIcon", description: "Draws the sorting in place of the arrows", type: "(TableSortOrder?) -> View", defaultValue: "-"),
        .init(property: "filters", description: "Filters by picking among options, in a menu or a tree", type: "(_:mode:multiple:search:initial:…)", defaultValue: "-"),
        .init(property: "filterPanel", description: "A panel of your own over a TableFilterDraft: keys, confirm, clear, close", type: "(TableFilterDraft) -> View", defaultValue: "-"),
        .init(property: "span", description: "How many columns and rows a cell takes; zero leaves it out", type: "(Row, Int) -> TableCellSpan", defaultValue: "-"),
        .init(property: "header", description: "Draws the header in place of the title", type: "() -> View", defaultValue: "-"),
    ]

    private static let pagination: [Row] = [
        .init(property: "pageSize", description: "Rows on a page at first", type: "Int", defaultValue: "10"),
        .init(property: "total", description: "How many rows a server has, whose page the rows are", type: "Int?", defaultValue: "-"),
        .init(property: "placement", description: "One place over the table and one under it", type: "[TablePaginationPlacement]", defaultValue: "[.bottomEnd]"),
        .init(property: "variant", description: "The whole pager, or one line in the table's frame", type: "TablePaginationVariant", defaultValue: ".default"),
        .init(property: "pageSizeOptions", description: "The page sizes offered", type: "[Int]", defaultValue: "[10, 20, 50, 100]"),
        .init(property: "showSizeChanger", description: "Offers page sizes; past fifty rows if left out", type: "Bool?", defaultValue: "-"),
        .init(property: "showQuickJumper", description: "A field that goes to a page", type: "PaginationQuickJumper", defaultValue: "false"),
        .init(property: "simple", description: "The page's number between two arrows", type: "PaginationSimple", defaultValue: "false"),
        .init(property: "showTotal", description: "Says how many there are, given the total and the page's range", type: "((Int, (Int, Int)) -> String)?", defaultValue: "-"),
        .init(property: "hideOnSinglePage", description: "Goes when there is one page", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Can't be used", type: "Bool", defaultValue: "false"),
        .init(property: "size", description: "Small, but for a large table", type: "PaginationSize?", defaultValue: "-"),
    ]

    private static let selection: [Row] = [
        .init(property: "keys", description: "The selected rows; without it the table keeps them", type: "Binding<[ID]>?", defaultValue: "-"),
        .init(property: "initial", description: "The rows selected at first", type: "[ID]", defaultValue: "[]"),
        .init(property: "type", description: "Checkboxes or radios", type: "TableSelectionType", defaultValue: ".checkbox"),
        .init(property: "items", description: "A menu beside the page's checkbox: .all, .invert, .none or .custom", type: "[TableSelectionItem<ID>]", defaultValue: "[]"),
        .init(property: "checkStrictly", description: "Off, a tree's parents and children agree", type: "Bool", defaultValue: "true"),
        .init(property: "hideSelectAll", description: "Leaves out the page's checkbox", type: "Bool", defaultValue: "false"),
        .init(property: "preserveKeys", description: "Keeps rows the table is no longer given, as on a server's other pages", type: "Bool", defaultValue: "false"),
        .init(property: "columnWidth", description: "How wide the column is", type: "CGFloat?", defaultValue: "-"),
        .init(property: "fixed", description: "Stays at the start", type: "Bool", defaultValue: "false"),
        .init(property: "title", description: "In place of the page's checkbox", type: "String?", defaultValue: "-"),
        .init(property: "isDisabled", description: "Rows that can't be selected", type: "(Row) -> Bool", defaultValue: "none"),
        .init(property: "onChange", description: "The ids, their rows and how they were selected", type: "(([ID], [Row], TableSelectMethod) -> Void)?", defaultValue: "-"),
        .init(property: "cell", description: "Draws a row's cell around its box", type: "(Bool, Row, Int, AnyView) -> View", defaultValue: "-"),
    ]

    private static let expandable: [Row] = [
        .init(property: "content", description: "What a row opens onto", type: "(Row) -> View", defaultValue: "-"),
        .init(property: "children", description: "Or the rows under it", type: "(Row) -> [Row]?", defaultValue: "-"),
        .init(property: "keys", description: "The open rows; without it the table keeps them", type: "Binding<[ID]>?", defaultValue: "-"),
        .init(property: "initial", description: "The rows open at first", type: "[ID]", defaultValue: "[]"),
        .init(property: "expandsAll", description: "Starts with every row open", type: "Bool", defaultValue: "false"),
        .init(property: "isTable", description: "The content is a table, which fills the row after the arrow", type: "Bool", defaultValue: "false"),
        .init(property: "expandRowByClick", description: "A click anywhere on a row opens it", type: "Bool", defaultValue: "false"),
        .init(property: "showColumn", description: "Whether there is a column of arrows", type: "Bool", defaultValue: "true"),
        .init(property: "columnWidth", description: "How wide that column is", type: "CGFloat", defaultValue: "48"),
        .init(property: "columnTitle", description: "Its header", type: "String", defaultValue: "\"\""),
        .init(property: "fixed", description: "Where that column stays", type: "TableColumnFixed?", defaultValue: "-"),
        .init(property: "indentSize", description: "How far each level of rows is set in", type: "CGFloat", defaultValue: "15"),
        .init(property: "isExpandable", description: "Rows that open", type: "(Row) -> Bool", defaultValue: "all"),
        .init(property: "onExpand", description: "A row was opened or closed", type: "((Bool, Row) -> Void)?", defaultValue: "-"),
        .init(property: "icon", description: "Draws the arrow", type: "(TableExpandIcon) -> View", defaultValue: "-"),
    ]

    private static let query: [Row] = [
        .init(property: "sorts", description: "Which columns sort, and how", type: "[TableSort]", defaultValue: "[]"),
        .init(property: "filters", description: "The values picked for each column's key", type: "[String: [String]]", defaultValue: "[:]"),
        .init(property: "page", description: "From one", type: "Int", defaultValue: "1"),
        .init(property: "pageSize", description: "Rows on a page", type: "Int", defaultValue: "10"),
        .init(property: "search", description: "What the title bar's box says", type: "String", defaultValue: "\"\""),
    ]

    private static let scroll: [Row] = [
        .init(property: "x", description: "How wide the table is inside its frame", type: "CGFloat?", defaultValue: "-"),
        .init(property: "y", description: "How tall the rows get before they scroll under the header", type: "CGFloat?", defaultValue: "-"),
        .init(property: "toFirstRowOnChange", description: "Goes back to the first row when the query changes", type: "Bool", defaultValue: "true"),
        .init(property: "scrollTo(top:)", description: "Scrolls to a height", type: "CGFloat", defaultValue: "-"),
        .init(property: "scrollTo(index:)", description: "Scrolls a row into sight, at the start, the end or the nearest", type: "(Int, align:, offset:)", defaultValue: ".nearest"),
        .init(property: "scrollTo(id:)", description: "The same by its id", type: "(ID, align:, offset:)", defaultValue: ".nearest"),
    ]
}
