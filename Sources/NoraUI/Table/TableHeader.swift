import Hugeicons
import SwiftUI
import ThemeKit

/// A column's title with what sorts and filters it.
struct TableHeaderTitle<Row>: View {
    let column: TableColumnType<Row>
    let query: TableQuery
    let tooltip: TableSorterTooltip
    let ellipsis: TableEllipsis
    let sort: () -> Void
    let filter: ([String]) -> Void

    var body: some View {
        HStack(spacing: 6) {
            if let sorter = column.sorter { sorting(sorter) } else { title }
            if let filter = column.filter {
                TableFilterButton(column: column, filter: filter, applied: query.filters[column.key] ?? [], apply: self.filter)
                    .padding(.vertical, -4)
            }
        }
    }

    @ViewBuilder private var title: some View {
        if let view = column.titleView {
            view
        } else {
            SwiftUI.Text(verbatim: column.title)
                .lineLimit(ellipsis.isOn ? 1 : nil)
                .help(ellipsis.isOn && ellipsis.showTitle ? column.title : "")
        }
    }

    @ViewBuilder private func sorting(_ sorter: TableColumnType<Row>.Sorter) -> some View {
        let order = query.order(of: column.key)
        let hint = switch TableMath.nextOrder(order, in: sorter.directions) {
        case .ascend: "Click to sort ascending"
        case .descend: "Click to sort descending"
        case nil: "Click to cancel sorting"
        }
        let label = HStack(spacing: 4) {
            title
                .contentShape(Rectangle())
                .onTapGesture(perform: sort)
                .onHover { inside in if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() } }
            if let icon = sorter.icon {
                SwiftUI.Button(action: sort) { icon(order).frame(minWidth: 24, minHeight: 24).contentShape(Rectangle()) }
                    .buttonStyle(.plain)
                    .padding(.vertical, -4)
            } else {
                ActionIcon(
                    icon: order == .ascend ? .arrowUpToLine : order == .descend ? .arrowDownFromLine : .arrowUpDown,
                    title: tooltip == .sorterIcon ? hint : nil, size: .small,
                    color: order == nil ? nil : Color.themed { $0.content.primary }, action: sort
                )
                .accessibilityLabel("Sort \(column.title)")
                .accessibilityValue(order == nil ? "Unsorted" : order == .ascend ? "Ascending" : "Descending")
                .padding(.vertical, -4)
            }
        }
        if tooltip == .fullHeader { Tooltip(hint) { label } } else { label }
    }
}

/// The checkbox over a table's checkboxes, with its menu.
struct TableSelectionHeader<Row, ID: Hashable & SendableMetatype>: View {
    let selection: TableRowSelection<Row, ID>
    let summary: TableSelectionSummary
    let toggle: () -> Void
    let run: (TableSelectionItem<ID>) -> Void

    var body: some View {
        if let title = selection.title {
            SwiftUI.Text(verbatim: title).fixedSize()
        } else if selection.type == .checkbox, !selection.hideSelectAll {
            Checkbox(
                isOn: Binding { summary.isOn } set: { _ in toggle() },
                indeterminate: summary.isHalf, disabled: summary.isDisabled
            )
            .accessibilityLabel("Select current page")
            // Beside the checkbox, which stays in line with those of the rows.
            .overlay(alignment: .trailing) {
                if !selection.items.isEmpty { menu.fixedSize().offset(x: 26) }
            }
        }
    }

    private var menu: some View {
        DropdownMenu(items: selection.items.enumerated().map { index, item in
            DropdownMenuItem(key: "\(index)", label: item.title) { run(item) }
        }) {
            ActionIcon(icon: .arrowDown01, size: .small).accessibilityLabel("Selection options")
        }
    }
}
