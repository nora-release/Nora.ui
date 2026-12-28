import SwiftUI
import ThemeKit
import NoraUI

/// ScrollShadow, laid out as LobeHub UI documents it: twenty rows with its controls, then its
/// parameters.
struct ScrollShadowExample: View {
    @State private var hideScrollBar = false
    @State private var isEnabled = true
    @State private var offset: CGFloat = 0
    @State private var orientation = ScrollShadowOrientation.vertical
    @State private var size: CGFloat = 50
    @State private var visibility = ScrollShadowVisibility.auto
    @State private var edges = ScrollShadowEdges()

    var body: some View {
        ExamplePage(
            title: "ScrollShadow",
            summary: "ScrollShadow is a component that adds shadow indicators to scrollable content to show overflow in different directions. It automatically detects scroll status and shows or hides shadows accordingly."
        ) {
            ExampleBlock(
                title: "Default",
                note: "Scroll it: an edge fades while there is content beyond it.",
                code: ScrollShadowCode.default(hideScrollBar: hideScrollBar, isEnabled: isEnabled, offset: offset, orientation: orientation, size: size, visibility: visibility)
            ) {
                ExampleControl(name: "hideScrollBar", values: [false, true], label: { "\($0)" }, value: $hideScrollBar)
                ExampleControl(name: "isEnabled", values: [true, false], label: { "\($0)" }, value: $isEnabled)
                ExampleControl(name: "offset", values: [0, 8, 24, 48], label: { "\(Int($0))" }, value: $offset)
                ExampleControl(name: "orientation", values: ScrollShadowOrientation.allCases, label: { $0.rawValue }, value: $orientation)
                ExampleControl(name: "size", values: [8, 16, 30, 50], label: { "\(Int($0))" }, value: $size)
                ExampleControl(name: "visibility", values: ScrollShadowVisibility.allCases, label: { $0.rawValue }, value: $visibility)
            } content: {
                Flexbox(gap: 8) {
                    ScrollShadow(
                        orientation: orientation,
                        hideScrollBar: hideScrollBar,
                        size: size,
                        offset: offset,
                        visibility: visibility,
                        isEnabled: isEnabled,
                        padding: 16,
                        onVisibilityChange: { edges = $0 }
                    ) {
                        ForEach(1 ... 20, id: \.self) { index in
                            SwiftUI.Text("Scroll content example \(index)")
                                .font(.app(size: 14))
                                .foregroundStyle(.textPrimary)
                                .fixedSize()
                                .padding(.vertical, 8)
                                .padding(.horizontal, orientation == .horizontal ? 8 : 0)
                        }
                    }
                    .frame(height: 300)
                    SwiftUI.Text("onVisibilityChange: \(Self.describe(edges))")
                        .font(.app(size: 12).monospaced())
                        .foregroundStyle(.textTertiary)
                }
            }
            ScrollShadowAPIs()
        }
    }

    private static func describe(_ edges: ScrollShadowEdges) -> String {
        let shown = [("top", edges.top), ("bottom", edges.bottom), ("left", edges.left), ("right", edges.right)]
            .filter(\.1).map(\.0)
        return shown.isEmpty ? "none" : shown.joined(separator: ", ")
    }
}

/// ScrollShadow's parameters, as LobeHub UI's documentation lists them.
private struct ScrollShadowAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Its content is laid out as a Flexbox (gap, padding), across when horizontal; size it with frame.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "orientation", description: "The way it scrolls", type: "ScrollShadowOrientation", defaultValue: ".vertical"),
                .init(property: "hideScrollBar", description: "Hides the scroll bar", type: "Bool", defaultValue: "false"),
                .init(property: "size", description: "How deep a shadow is, in percent of the visible length", type: "CGFloat", defaultValue: "16"),
                .init(property: "offset", description: "How far content must lie beyond an edge before its shadow shows", type: "CGFloat", defaultValue: "8"),
                .init(property: "visibility", description: "auto: on the edges with content beyond them. always: both. never: neither", type: "ScrollShadowVisibility", defaultValue: ".auto"),
                .init(property: "isEnabled", description: "Whether auto watches the overflow; off, no shadow shows", type: "Bool", defaultValue: "true"),
                .init(property: "onVisibilityChange", description: "Called with the edges that show a shadow when they change", type: "((ScrollShadowEdges) -> Void)?", defaultValue: "-"),
            ])
        }
    }
}
