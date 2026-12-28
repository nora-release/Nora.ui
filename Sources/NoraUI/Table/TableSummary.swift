import SwiftUI

/// A cell of a table's summary, over one or more columns.
public struct TableSummaryCell {
    let columns: Int
    let align: HorizontalAlignment
    let content: AnyView

    public init(columns: Int = 1, align: HorizontalAlignment = .leading, @ViewBuilder content: () -> some View) {
        self.columns = columns
        self.align = align
        self.content = AnyView(content())
    }

    public init(_ text: String = "", columns: Int = 1, align: HorizontalAlignment = .leading) {
        self.init(columns: columns, align: align) { SwiftUI.Text(verbatim: text) }
    }
}

/// A row of a table's summary. Its cells follow one another from the first column, those of the
/// checkboxes and the arrows among them.
public struct TableSummaryRow {
    let cells: [TableSummaryCell]

    public init(_ cells: [TableSummaryCell]) {
        self.cells = cells
    }
}

/// Where a summary stays while the rows scroll.
public enum TableSummaryFixed: String, CaseIterable, Sendable {
    case none, top, bottom
}
