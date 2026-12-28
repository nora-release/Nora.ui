import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Icon, laid out as LobeHub UI documents it: the basic demo, a size of its own, and an
/// IconProvider, then the parameters and the sizes.
struct IconExample: View {
    @State private var icon = Hugeicon.settings02
    @State private var size = IconSizeType.middle
    @State private var spin = false
    @State private var side: CGFloat = 28
    @State private var strokeWidth: CGFloat = 1.5

    var body: some View {
        ExamplePage(
            title: "Icon",
            summary: "Every Hugeicon, in sizes, colours and a spin, as LobeHub UI's Icon draws Lucide's."
        ) {
            SwiftUI.Text("Icon draws any of the \(Hugeicon.allCases.count) icons of the Hugeicons collection (`Hugeicon`, named as icones.js.org names them, in camel case) at a set size and stroke, in the foreground colour unless given one.")
                .font(.app(size: 13))
                .foregroundStyle(.textSecondary)
            ExampleBlock(title: "Basic Usage", code: IconCode.basic(icon: icon, size: size, spin: spin)) {
                ExampleControl(name: "size", values: IconSizeType.allCases, value: $size)
                ExampleControl(name: "spin", value: $spin)
            } content: {
                VStack(alignment: .leading, spacing: 16) {
                    Icon(icon, size: size.iconSize, spin: spin)
                        .foregroundStyle(.textPrimary)
                    ExampleCode(".\(icon)")
                }
            }
            HugeiconBrowser(selection: $icon)
            ExampleBlock(title: "Custom Size", code: IconCode.custom(side: side, strokeWidth: strokeWidth)) {
                ExampleControl(name: "size", values: Array(stride(from: CGFloat(8), through: 100, by: 4)), label: { "\(Int($0))" }, value: $side)
                ExampleControl(name: "strokeWidth", values: [1, 1.25, 1.5, 1.75, 2], label: { "\($0)" }, value: $strokeWidth)
            } content: {
                Icon(.settings02, size: .custom(size: side, strokeWidth: strokeWidth))
                    .foregroundStyle(.textPrimary)
            }
            ExampleBlock(title: "IconProvider", note: "Every Icon inside takes the provider's config unless it sets its own.", code: IconCode.provider) {
                IconProvider(config: IconConfig(size: .large, color: .hueRed)) {
                    HStack(spacing: 8) {
                        Icon(.add01)
                        Icon(.settings02)
                    }
                }
            }
            IconAPIs()
        }
    }
}

/// The predefined sizes, as the demo's control names them.
enum IconSizeType: String, CaseIterable {
    case large
    case middle
    case small

    var iconSize: IconSize {
        switch self {
        case .large: .large
        case .middle: .middle
        case .small: .small
        }
    }
}

/// Icon's parameters and sizes, as LobeHub UI's documentation lists them.
private struct IconAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Icon") { APITable(rows: Self.icon) }
            section("IconSize", note: "The predefined sizes; the stroke is Nora's 1.5 in the icon's 24-unit grid.") {
                SizeTable()
            }
            section("IconSize.custom", note: "For finer control, a side and a stroke of its own.") {
                APITable(rows: Self.custom)
            }
            section("IconProvider", note: "Wrap icons in an IconProvider to give all of them a default size, colour, fill or spin.") {
                APITable(rows: Self.provider)
            }
            section("AppKit", note: "For a view that is not SwiftUI's: an image its control tints, or the icon drawn straight into it.") {
                APITable(rows: Self.appKit)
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

    static let icon: [APITable.Row] = [
        .init(property: "icon", description: "The icon to draw", type: "Hugeicon", defaultValue: "-"),
        .init(property: "size", description: "A predefined size, a side in points, or a side and stroke", type: "IconSize", defaultValue: ".middle"),
        .init(property: "color", description: "The stroke, or a solid icon's fill", type: "Color?", defaultValue: "foreground"),
        .init(property: "fill", description: "A fill inside a line icon's outline", type: "Color?", defaultValue: "-"),
        .init(property: "spin", description: "Turn once a second", type: "Bool?", defaultValue: "false"),
    ]

    static let custom: [APITable.Row] = [
        .init(property: "size", description: "Side of the icon in points", type: "CGFloat", defaultValue: "24"),
        .init(property: "strokeWidth", description: "Width of the stroke, in the 24-unit grid", type: "CGFloat", defaultValue: "1.5"),
        .init(property: "absoluteStrokeWidth", description: "Whether the stroke width is in points at any size", type: "Bool", defaultValue: "false"),
    ]

    static let appKit: [APITable.Row] = [
        .init(property: "Icon.image", description: "The icon as a template image", type: "(Hugeicon, size: IconSize) -> NSImage", defaultValue: "-"),
        .init(property: "Icon.draw", description: "Draws the icon in the middle of a rectangle", type: "(Hugeicon, in: NSRect, color: NSColor)", defaultValue: "-"),
    ]

    static let provider: [APITable.Row] = [
        .init(property: "config", description: "Size, color, fill and spin for every Icon inside", type: "IconConfig", defaultValue: "IconConfig()"),
        .init(property: "content", description: "The views whose icons take the config", type: "@ViewBuilder () -> Content", defaultValue: "-"),
    ]
}

/// The predefined sizes beside the side and stroke each draws.
private struct SizeTable: View {
    var body: some View {
        SwiftUI.Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 10) {
            GridRow {
                ForEach(["Size", "Description", "Actual Size", "Stroke Width", ""], id: \.self) { title in
                    SwiftUI.Text(title).font(.app(size: 11.5, weight: .medium)).foregroundStyle(.textTertiary)
                }
            }
            ForEach(Self.rows, id: \.0) { name, description, size in
                GridRow {
                    SwiftUI.Text(name).font(.system(size: 12, design: .monospaced)).foregroundStyle(.textPrimary)
                    SwiftUI.Text(description).font(.app(size: 12.5)).foregroundStyle(.textSecondary)
                    SwiftUI.Text("\(Int(size.side)) pt").font(.system(size: 12, design: .monospaced)).foregroundStyle(.textSecondary)
                    SwiftUI.Text(String(format: "%.3g pt", size.lineWidth)).font(.system(size: 12, design: .monospaced)).foregroundStyle(.textSecondary)
                    Icon(.settings02, size: size).foregroundStyle(.textPrimary)
                }
            }
        }
    }

    static let rows: [(String, String, IconSize)] = [
        (".small", "Small icon", .small),
        (".middle", "Medium icon (default)", .middle),
        (".large", "Large icon", .large),
    ]
}
