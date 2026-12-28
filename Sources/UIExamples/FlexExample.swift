import SwiftUI
import ThemeKit
import NoraUI

/// Flex, laid out as LobeHub UI documents it: Flexbox's direction, alignment, gap and wrapping,
/// then Center, then their parameters.
struct FlexExample: View {
    @State private var direction = FlexDirection.vertical
    @State private var align = FlexAlign.stretch
    @State private var justify = FlexJustify.start
    @State private var gap = FlexGapChoice.eight
    @State private var wrap = FlexWrap.noWrap

    var body: some View {
        ExamplePage(title: "Flex", summary: "Flexible layout components based on Flexbox.") {
            ExampleBlock(title: "Basic Usage", code: FlexCode.basic(direction: direction, align: align, justify: justify, gap: gap.value, wrap: wrap)) {
                ExampleControl(name: "direction", values: FlexDirection.allCases, value: $direction)
                ExampleControl(name: "align", values: FlexAlign.allCases, value: $align)
                ExampleControl(name: "justify", values: FlexJustify.allCases, value: $justify)
                ExampleControl(name: "gap", values: FlexGapChoice.allCases, label: { "\(Int($0.value))" }, value: $gap)
                ExampleControl(name: "wrap", values: FlexWrap.allCases, value: $wrap)
            } content: {
                Flexbox(direction: direction, align: align, justify: justify, gap: gap.value, wrap: wrap) {
                    FlexItem("Item 1", shade: 0)
                    FlexItem("Item 2", shade: 1)
                    FlexItem("Item 3", shade: 2)
                }
                .padding(16)
            }
            ExampleBlock(title: "Direction", note: "Control the flex direction with direction or horizontal.", code: FlexCode.direction) {
                Flexbox(gap: 24, padding: 16) {
                    FlexCase("Horizontal") {
                        Flexbox(horizontal: true, gap: 8) { FlexItems() }
                    }
                    FlexCase("Vertical (default)") {
                        Flexbox(gap: 8) { FlexItems() }
                    }
                    FlexCase("Horizontal Reverse") {
                        Flexbox(direction: .horizontalReverse, gap: 8) { FlexItems(from: 3) }
                    }
                }
            }
            ExampleBlock(title: "Alignment", note: "Control alignment with align and justify.", code: FlexCode.alignment) {
                Flexbox(gap: 24, padding: 16) {
                    FlexCase("Justify: flex-start (default)") {
                        FlexTray { Flexbox(horizontal: true, justify: .start, gap: 8) { FlexItems(count: 2, width: 100) } }
                    }
                    FlexCase("Justify: center") {
                        FlexTray { Flexbox(horizontal: true, justify: .center, gap: 8) { FlexItems(count: 2, width: 100) } }
                    }
                    FlexCase("Justify: space-between") {
                        FlexTray { Flexbox(horizontal: true, justify: .spaceBetween, gap: 8) { FlexItems(count: 3, width: 100) } }
                    }
                    FlexCase("Align: center") {
                        FlexTray {
                            Flexbox(horizontal: true, align: .center, gap: 8, height: 104) {
                                FlexItem("Short", shade: 0)
                                FlexItem("Tall", shade: 1, block: 40)
                                FlexItem("Short", shade: 2)
                            }
                        }
                    }
                }
            }
            ExampleBlock(title: "Gap", note: "Control spacing between items with gap.", code: FlexCode.gap) {
                Flexbox(gap: 24, padding: 16) {
                    ForEach([8, 16, 24], id: \.self) { gap in
                        FlexCase("Gap: \(gap)px") {
                            Flexbox(gap: CGFloat(gap)) { FlexItems() }
                        }
                    }
                }
            }
            ExampleBlock(title: "Wrap", note: "Control wrapping with wrap.", code: FlexCode.wrap) {
                Flexbox(gap: 24, padding: 16) {
                    FlexCase("No Wrap (default)") {
                        FlexTray(width: 400) { Flexbox(horizontal: true, gap: 8) { FlexItems(count: 4, minWidth: 120) } }
                    }
                    FlexCase("Wrap") {
                        FlexTray(width: 400) { Flexbox(horizontal: true, gap: 8, wrap: .wrap) { FlexItems(from: 3, count: 4, minWidth: 120) } }
                    }
                }
            }
            ExampleBlock(
                title: "Center",
                note: "A convenience component for centering content both horizontally and vertically.",
                code: FlexCode.center
            ) {
                Flexbox(gap: 24, padding: 16) {
                    FlexCase("Center Component") {
                        CenterTray { Center(height: 200) { FlexItem("Centered Content", shade: 0) } }
                    }
                    FlexCase("Center with Gap") {
                        CenterTray {
                            Center(gap: 16, height: 200) {
                                FlexItem("Item 1", shade: 0)
                                FlexItem("Item 2", shade: 1)
                            }
                        }
                    }
                }
            }
            FlexAPIs()
        }
    }
}

enum FlexGapChoice: CaseIterable, Hashable, Sendable {
    case zero, four, eight, sixteen, twentyFour

    var value: CGFloat {
        switch self {
        case .zero: 0
        case .four: 4
        case .eight: 8
        case .sixteen: 16
        case .twentyFour: 24
        }
    }
}

/// One of the demos' boxes, darker the further along it is, as LobeHub UI's grey items.
private struct FlexItem: View {
    let title: String
    let shade: Int
    var width: CGFloat?
    var minWidth: CGFloat?
    var block: CGFloat = 20

    init(_ title: String, shade: Int, width: CGFloat? = nil, minWidth: CGFloat? = nil, block: CGFloat = 20) {
        self.title = title
        self.shade = shade
        self.width = width
        self.minWidth = minWidth
        self.block = block
    }

    var body: some View {
        SwiftUI.Text(title)
            .font(.app(size: 13))
            .foregroundStyle(.onAccent)
            .padding(.horizontal, 20)
            .padding(.vertical, block)
            .frame(width: width, alignment: .leading)
            .frame(minWidth: minWidth, maxWidth: .infinity, alignment: .leading)
            .background(Color.themed { $0.content.primary }.opacity(1 - Double(min(shade, 4)) * 0.15))
    }
}

/// `count` boxes named from `Item 1`, shaded from `from`.
private struct FlexItems: View {
    var from = 0
    var count = 3
    var width: CGFloat?
    var minWidth: CGFloat?

    var body: some View {
        ForEach(0 ..< count, id: \.self) { index in
            FlexItem("Item \(index + 1)", shade: from + index, width: width, minWidth: minWidth)
        }
    }
}

/// A demo's heading and what it shows, as LobeHub UI's `<h4>`.
private struct FlexCase<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        Flexbox(gap: 8) {
            SwiftUI.Text(title).font(.app(size: 13, weight: .semibold)).foregroundStyle(.textPrimary)
            content
        }
    }
}

/// The light tray LobeHub UI's demos sit their rows in.
private struct FlexTray<Content: View>: View {
    var width: CGFloat?
    @ViewBuilder let content: Content

    init(width: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.width = width
        self.content = content()
    }

    var body: some View {
        Flexbox(width: width, padding: 8) { content }
            .background(Color.themed { $0.content.controlBackground })
    }
}

/// The dashed tray Center's demos sit in.
private struct CenterTray<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .background(Color.themed { $0.content.controlBackground })
            .overlay(Rectangle().strokeBorder(Color.themed { $0.content.controlActive }, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
    }
}

/// Flexbox's and Center's parameters, as LobeHub UI's documentation lists them.
private struct FlexAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Flexbox") { APITable(rows: Self.flexbox) }
            section("Center", note: "Takes Flexbox's parameters except direction, align and justify, which put its views in its middle.") {
                APITable(rows: Self.center)
            }
            section("flex(_:)", note: "A view inside a Flexbox takes a share of the room left, as CSS's flex grow factor.") {
                APITable(rows: Self.flex)
            }
        }
    }

    private func section(_ title: String, note: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            if let note {
                SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
            }
            content()
        }
    }

    static let flexbox: [APITable.Row] = [
        .init(property: "direction", description: "Main axis direction", type: "FlexDirection", defaultValue: ".vertical"),
        .init(property: "horizontal", description: "Lay out in a row", type: "Bool", defaultValue: "false"),
        .init(property: "align", description: "Cross axis alignment", type: "FlexAlign", defaultValue: ".stretch"),
        .init(property: "justify", description: "Main axis distribution", type: "FlexJustify", defaultValue: ".start"),
        .init(property: "gap", description: "Spacing between items, and between wrapped lines", type: "CGFloat", defaultValue: "0"),
        .init(property: "wrap", description: "Wrapping behavior", type: "FlexWrap", defaultValue: ".noWrap"),
        .init(property: "width", description: "Width, .infinity for all that is offered; with none, all the width offered", type: "CGFloat?", defaultValue: "-"),
        .init(property: "height", description: "Height, .infinity for all that is offered; with none, its items' height", type: "CGFloat?", defaultValue: "-"),
        .init(property: "flex", description: "Grow factor inside a parent Flexbox", type: "CGFloat?", defaultValue: "-"),
        .init(property: "padding", description: "Padding on every side", type: "CGFloat", defaultValue: "0"),
        .init(property: "paddingInline", description: "Padding left and right", type: "CGFloat?", defaultValue: "-"),
        .init(property: "paddingBlock", description: "Padding top and bottom", type: "CGFloat?", defaultValue: "-"),
        .init(property: "visible", description: "Whether it is shown", type: "Bool", defaultValue: "true"),
        .init(property: "content", description: "Its items", type: "@ViewBuilder () -> Content", defaultValue: "-"),
    ]

    static let center: [APITable.Row] = [
        .init(property: "horizontal", description: "Lay out in a row", type: "Bool", defaultValue: "false"),
        .init(property: "gap", description: "Spacing between items", type: "CGFloat", defaultValue: "0"),
        .init(property: "wrap", description: "Wrapping behavior", type: "FlexWrap", defaultValue: ".noWrap"),
        .init(property: "width / height", description: "As Flexbox's", type: "CGFloat?", defaultValue: "-"),
        .init(property: "padding", description: "As Flexbox's, with paddingInline and paddingBlock", type: "CGFloat", defaultValue: "0"),
    ]

    static let flex: [APITable.Row] = [
        .init(property: "grow", description: "Its share of the room left", type: "CGFloat", defaultValue: "0"),
    ]
}
