import SwiftUI
import ThemeKit

/// How a cell looks beyond what it holds.
struct TableCellLook {
    enum Wash { case none, header, expansion, row(isSelected: Bool) }

    var alignment = HorizontalAlignment.leading
    var padding: EdgeInsets
    var wash = Wash.none
    var hasRule = true
    var topRule = false
    /// Rules at its sides, between grouped columns and beside merged cells.
    var leadingRule = false
    var trailingRule = false
}

/// A cell: its content in the room the grid gives it, on its row's colour, with its rules.
struct TableCell<Content: View>: View {
    let look: TableCellLook
    /// The rows it covers, any of which lights it up.
    var rows: [TableLineState] = []
    var column: TableLineState?
    var hoverable = true
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: 8) { content }
            .frame(minHeight: TableMetrics.line)
            .padding(look.padding)
            .padding(.bottom, 1)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: look.alignment, vertical: .center))
            .background { TableWash(wash: look.wash, rows: hoverable ? rows : []) }
            .overlay(alignment: .bottom) { if look.hasRule { rule.frame(height: 1) } }
            .overlay(alignment: .top) { if look.topRule { rule.frame(height: 1) } }
            .overlay(alignment: .leading) { if look.leadingRule { rule.frame(width: 1) } }
            .overlay(alignment: .trailing) { if look.trailingRule { rule.frame(width: 1) } }
            .contentShape(Rectangle())
            .modifier(TableLift(row: rows.first, column: column))
    }

    private var rule: some View { Rectangle().fill(Color.separatorLine).allowsHitTesting(false) }
}

private struct TableWash: View {
    let wash: TableCellLook.Wash
    let rows: [TableLineState]

    var body: some View {
        switch wash {
        case .none: Color.clear
        case .header, .expansion: Color.themed { $0.content.controlBackground }.opacity(0.5)
        case let .row(isSelected):
            let isHovered = rows.contains(where: \.isHovered)
            ZStack {
                Color.themed { $0.content.controlBackground }.opacity(isHovered && !isSelected ? 1 : 0)
                Color.themed { $0.content.primary }.opacity(isSelected ? isHovered ? 0.14 : 0.08 : 0)
            }
            .animation(.easeInOut(duration: 0.2), value: isHovered)
        }
    }
}

/// Moves a cell with its row or its column while one is dragged.
private struct TableLift: ViewModifier {
    let row: TableLineState?
    let column: TableLineState?

    func body(content: Content) -> some View {
        let isLifted = row?.isLifted == true || column?.isLifted == true
        content
            .background { if isLifted { Color.themed { $0.window.panel } } }
            .offset(x: column?.shift ?? 0, y: row?.shift ?? 0)
            .opacity(isLifted ? 0.9 : 1)
    }
}

/// Hides what scrolls under a pinned column, or under rows that stay in view, and shades it at
/// the edge. While nothing is under it, it isn't there.
struct TablePane: View {
    let pin: TablePin
    let geometry: TableGeometry
    let surface: Color
    /// What the table lays over its surface.
    let fill: Color

    var body: some View {
        surface.overlay { fill }
            .overlay(alignment: pin.side == .end ? .leading : .trailing) {
                if let side = pin.side { TableShade(side: side).offset(x: side == .start ? 10 : -10) }
            }
            .visualEffect { [pin, geometry] content, proxy in
                let shift = pin.shift(proxy, geometry)
                let isAway = pin.side == nil ? shift.height != 0 : shift.width != 0
                return content.offset(shift).opacity(isAway ? 1 : 0)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A shade ten points wide, from the edge that hides what goes on past it.
struct TableShade: View {
    let side: TableColumnFixed

    var body: some View {
        LinearGradient(
            colors: [Color.separatorLine.opacity(0.6), Color.separatorLine.opacity(0)],
            startPoint: side == .start ? .leading : .trailing, endPoint: side == .start ? .trailing : .leading
        )
        .frame(width: 10)
        .allowsHitTesting(false)
    }
}
