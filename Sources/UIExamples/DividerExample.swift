import SwiftUI
import ThemeKit
import NoraUI

/// Divider, laid out as LobeHub UI documents it: lines between rows, between words in a row, and
/// one with a label, then its parameters.
struct DividerExample: View {
    @State private var orientation = DividerOrientation.horizontal
    @State private var dashed = false
    @State private var label = false

    var body: some View {
        ExamplePage(
            title: "Divider",
            summary: "A thin separator line between content, horizontal or vertical, with an optional centered label."
        ) {
            ExampleBlock(title: "Default", code: DividerCode.default(orientation: orientation, dashed: dashed, label: label)) {
                ExampleControl(name: "orientation", values: DividerOrientation.allCases, value: $orientation)
                ExampleControl(name: "dashed", value: $dashed)
                ExampleControl(name: "label", value: $label)
            } content: {
                Group {
                    if orientation == .vertical {
                        Flexbox(horizontal: true, align: .center, justify: .center, gap: 12) {
                            NoraUI.Text("Copy")
                            NoraUI.Divider(orientation: .vertical, dashed: dashed)
                            NoraUI.Text("Edit")
                        }
                    } else if label {
                        NoraUI.Divider(dashed: dashed) { SwiftUI.Text("OR") }
                    } else {
                        NoraUI.Divider(dashed: dashed)
                    }
                }
                .padding(.horizontal, 32)
                .frame(maxWidth: .infinity, minHeight: 100)
            }
            ExampleBlock(
                title: "Basic",
                note: "It has no margin of its own: pad it where room is wanted.",
                code: DividerCode.basic
            ) {
                Flexbox(gap: 24, padding: 16) {
                    Flexbox {
                        NoraUI.Text("Model provider").padding(.vertical, 10)
                        NoraUI.Divider()
                        NoraUI.Text("Default model").padding(.vertical, 10)
                        NoraUI.Divider(dashed: true)
                        NoraUI.Text("Context window").padding(.vertical, 10)
                    }
                    Flexbox(horizontal: true, align: .center, gap: 12) {
                        NoraUI.Text("Copy")
                        NoraUI.Divider(orientation: .vertical)
                        NoraUI.Text("Edit")
                        NoraUI.Divider(orientation: .vertical)
                        NoraUI.Text("Delete")
                    }
                    NoraUI.Divider { SwiftUI.Text("OR") }
                }
            }
            DividerAPIs()
        }
    }
}

/// Divider's parameters, as LobeHub UI's documentation lists them.
private struct DividerAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("Divider").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                APITable(rows: Self.rows)
            }
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "orientation", description: "Which way the line runs; a vertical one is as tall as a line of text", type: "DividerOrientation", defaultValue: ".horizontal"),
        .init(property: "dashed", description: "A dashed line", type: "Bool", defaultValue: "false"),
        .init(property: "label", description: "Text in the middle of a horizontal line", type: "@ViewBuilder () -> Label", defaultValue: "-"),
    ]
}
