import SwiftUI
import ThemeKit
import NoraUI

/// Block, laid out as LobeHub UI documents it: what it is, the demo with its controls, then the
/// parameters.
struct BlockExample: View {
    @State private var clickable = false
    @State private var glass = false
    @State private var shadow = false
    @State private var variant = BlockVariant.filled
    @State private var clicks = 0

    var body: some View {
        ExamplePage(title: "Block", summary: "A flexible container with variants, shadows, and glass effects.") {
            SwiftUI.Text("Block is a container that lays out its content as a stack and adds styling options: a variant, a shadow, and glass.")
                .font(.app(size: 13))
                .foregroundStyle(.textSecondary)
            ExampleBlock(title: "Default", code: BlockCode.default(clickable: clickable, glass: glass, shadow: shadow, variant: variant)) {
                ExampleControl(name: "clickable", value: $clickable)
                ExampleControl(name: "glass", value: $glass)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "variant", values: BlockVariant.allCases, value: $variant)
            } content: {
                VStack(alignment: .leading, spacing: 16) {
                    Block(variant: variant, clickable: clickable, glass: glass, shadow: shadow, padding: 16, onClick: { clicks += 1 }) {
                        SwiftUI.Text("Block").font(.app(size: 13)).foregroundStyle(.textPrimary)
                    }
                    ExampleCode("onClick count: \(clicks)")
                }
            }
            BlockAPIs()
        }
    }
}

/// Block's parameters, as LobeHub UI's documentation lists them.
private struct BlockAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            VStack(alignment: .leading, spacing: 10) {
                SwiftUI.Text("Block").font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
                APITable(rows: Self.rows)
            }
            SwiftUI.Text("Block lays out its content as LobeHub UI's Flexbox does: a column, or a row, with a gap, padding and alignment.")
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
        }
    }

    static let rows: [APITable.Row] = [
        .init(property: "variant", description: "The container's look", type: ".filled | .outlined | .borderless", defaultValue: ".filled"),
        .init(property: "clickable", description: "Answer the pointer: a stronger fill or border under it", type: "Bool", defaultValue: "false"),
        .init(property: "glass", description: "Blur what is behind it", type: "Bool", defaultValue: "false"),
        .init(property: "shadow", description: "A shadow under it", type: "Bool", defaultValue: "false"),
        .init(property: "horizontal", description: "Lay the content in a row rather than a column", type: "Bool", defaultValue: "false"),
        .init(property: "align", description: "Where the content sits", type: "Alignment", defaultValue: ".topLeading"),
        .init(property: "gap", description: "Space between the content's views", type: "CGFloat", defaultValue: "0"),
        .init(property: "padding", description: "Space around the content", type: "CGFloat", defaultValue: "0"),
        .init(property: "onClick", description: "Called when clicked", type: "() -> Void", defaultValue: "-"),
    ]
}
