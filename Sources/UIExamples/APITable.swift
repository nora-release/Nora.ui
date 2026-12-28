import SwiftUI
import ThemeKit

/// A control's parameters as its documentation lists them: name, what it does, type, default.
struct APITable: View {
    struct Row: Identifiable {
        let property: String
        let description: String
        let type: String
        let defaultValue: String

        var id: String { property }
    }

    let rows: [Row]

    var body: some View {
        SwiftUI.Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 0) {
            GridRow {
                header("Property")
                header("Description")
                header("Type")
                header("Default")
            }
            .padding(.vertical, 8)
            ForEach(rows) { row in
                SwiftUI.Divider().overlay(Color.separatorLine).gridCellUnsizedAxes(.horizontal)
                GridRow {
                    code(row.property, ink: .textPrimary)
                    SwiftUI.Text(row.description)
                        .font(.app(size: 12))
                        .foregroundStyle(.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(minWidth: 200, alignment: .leading)
                    code(row.type, ink: .themed { $0.status.purple }, wraps: true)
                    code(row.defaultValue, ink: .textTertiary)
                }
                .padding(.vertical, 8)
            }
        }
    }

    private func header(_ title: String) -> some View {
        SwiftUI.Text(title).font(.app(size: 11, weight: .semibold)).foregroundStyle(.textTertiary)
    }

    /// A long type wraps within 280 points rather than squeezing the description.
    private func code(_ text: String, ink: Color, wraps: Bool = false) -> some View {
        SwiftUI.Text(text)
            .font(.system(size: 11.5, design: .monospaced))
            .foregroundStyle(ink)
            .fixedSize(horizontal: !wraps, vertical: true)
            .frame(maxWidth: wraps ? 280 : nil, alignment: .leading)
    }
}
