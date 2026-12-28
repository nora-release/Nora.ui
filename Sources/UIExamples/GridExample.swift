import SwiftUI
import ThemeKit
import NoraUI

/// Grid, laid out as LobeHub UI documents it: six boxes with their controls, then its parameters.
struct GridExample: View {
    @State private var gap: CGFloat = 16
    @State private var maxItemWidth: CGFloat = 100
    @State private var rows = 3

    var body: some View {
        ExamplePage(
            title: "Grid",
            summary: "Grid is a responsive layout component that arranges child elements in a grid pattern. It automatically adjusts the number of columns based on available space."
        ) {
            ExampleBlock(
                title: "Default",
                note: "Columns are at least maxItemWidth wide, never more than rows across, and share out what is left. Narrow the window to watch them drop.",
                code: GridCode.default(gap: gap, maxItemWidth: maxItemWidth, rows: rows)
            ) {
                ExampleControl(name: "gap", values: [0, 8, 16, 24, 32], label: { "\(Int($0))" }, value: $gap)
                ExampleControl(name: "maxItemWidth", values: [60, 100, 160, 240, 320], label: { "\(Int($0))" }, value: $maxItemWidth)
                ExampleControl(name: "rows", values: Array(1 ... 6), label: { "\($0)" }, value: $rows)
            } content: {
                Grid(gap: gap, maxItemWidth: maxItemWidth, rows: rows) {
                    ForEach(0 ..< 6, id: \.self) { _ in
                        Rectangle()
                            .fill(Color.themed { $0.content.controlHover })
                            .frame(height: 100)
                    }
                }
                .padding(16)
            }
            GridAPIs()
        }
    }
}

/// Grid's parameters, as LobeHub UI's documentation lists them.
private struct GridAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Also takes Flexbox's width, height, padding and visible. Not SwiftUI's Grid: inside a module that imports UI, SwiftUI's is SwiftUI.Grid.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "gap", description: "Space between columns and between rows", type: "CGFloat", defaultValue: "14 (1em)"),
                .init(property: "maxItemWidth", description: "The least a column is wide, unless the grid is narrower", type: "CGFloat", defaultValue: "240"),
                .init(property: "rows", description: "The most columns across", type: "Int", defaultValue: "3"),
            ])
        }
    }
}
