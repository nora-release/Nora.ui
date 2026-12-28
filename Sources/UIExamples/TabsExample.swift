import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Tabs, laid out as LobeHub UI documents them: a demo with its controls, an implicit initial
/// selection, the variants, and the parameters.
struct TabsExample: View {
    @State private var orientation = TabsOrientation.horizontal
    @State private var size = TabsSize.middle
    @State private var variant = TabsVariant.rounded

    var body: some View {
        ExamplePage(
            title: "Tabs",
            summary: "Tabs with iOS-flavored interactions — no hover background, tap-scale feedback, and a sliding active indicator across rounded / square / point variants."
        ) {
            ExampleBlock(title: "Default", code: TabsCode.default(orientation: orientation, size: size, variant: variant)) {
                controls
            } content: {
                Tabs(items: Self.demoItems, defaultActiveKey: "components", orientation: orientation, size: size, variant: variant)
                    .id("\(orientation)-\(size)-\(variant)")
            }
            ExampleBlock(
                title: "Implicit Initial Selection",
                note: "No initial key is provided. Arguments is the first enabled item and its panel must be visible immediately.",
                code: TabsCode.implicit
            ) {
                Tabs(items: Self.implicitItems, orientation: .vertical)
            }
            ExampleBlock(title: "Variants", code: TabsCode.variants) {
                VStack(alignment: .leading, spacing: 24) {
                    ForEach(TabsVariant.allCases, id: \.self) { variant in
                        Tabs(items: Self.variantItems, defaultActiveKey: "overview", variant: variant)
                    }
                }
            }
            apis
        }
    }

    @ViewBuilder private var controls: some View {
        ExampleControl(name: "orientation", values: TabsOrientation.allCases, value: $orientation)
        ExampleControl(name: "size", values: TabsSize.allCases, value: $size)
        ExampleControl(name: "variant", values: TabsVariant.allCases, value: $variant)
    }

    private var apis: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Tabs") { APITable(rows: Self.tabsProps) }
            section("TabsItem") { APITable(rows: Self.itemProps) }
            section("Variants") {
                VStack(alignment: .leading, spacing: 8) {
                    variantLine("rounded", "(default) — pill-shaped filled background slides between tabs.")
                    variantLine("square", "— underline bar with square ends, anchored to the list bottom.")
                    variantLine("point", "— small dot indicator centered under the active tab.")
                }
            }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    private func variantLine(_ name: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            SwiftUI.Text("•").foregroundStyle(.textTertiary)
            SwiftUI.Text(name).font(.system(size: 11.5, design: .monospaced)).foregroundStyle(.textPrimary)
            SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textSecondary)
        }
    }
}

private extension TabsExample {
    static let demoItems: [TabsItem<String>] = [
        TabsItem(key: "home", label: "Home", icon: .home01) { panel("Home panel") },
        TabsItem(key: "components", label: "Components", icon: .plug01) { panel("Components panel") },
        TabsItem(key: "color", label: "Color", icon: .palette) { panel("Color panel") },
        TabsItem(key: "changelog", label: "Changelog", icon: .sparkles) { panel("Changelog panel") },
    ]

    static let implicitItems: [TabsItem<String>] = [
        TabsItem(key: "unavailable", label: "Unavailable", disabled: true) { panel("Unavailable panel") },
        TabsItem(key: "arguments", label: "Arguments") { panel("Arguments panel") },
        TabsItem(key: "response", label: "Response") { panel("Response panel") },
    ]

    static let variantItems: [TabsItem<String>] = [
        TabsItem(key: "overview", label: "Overview"),
        TabsItem(key: "usage", label: "Usage"),
        TabsItem(key: "api", label: "API"),
    ]

    static func panel(_ text: String) -> some View {
        SwiftUI.Text(text)
            .font(.app(size: 13))
            .foregroundStyle(.textSecondary)
            .padding(16)
    }

    static let tabsProps: [APITable.Row] = [
        .init(property: "items", description: "The tabs, in order", type: "[TabsItem<Key>]", defaultValue: "-"),
        .init(property: "activeKey", description: "The selected tab's key, when the caller keeps it", type: "Binding<Key>?", defaultValue: "-"),
        .init(property: "defaultActiveKey", description: "The tab selected first, when Tabs keeps its own selection", type: "Key?", defaultValue: "first enabled"),
        .init(property: "onChange", description: "Called with the key of a tab once it is selected", type: "((Key) -> Void)?", defaultValue: "-"),
        .init(property: "orientation", description: "Lay the tabs in a row or a column", type: ".horizontal | .vertical", defaultValue: ".horizontal"),
        .init(property: "size", description: "The tabs' height, padding and text size", type: ".small | .middle | .large", defaultValue: ".middle"),
        .init(property: "variant", description: "How the selected tab is shown", type: ".rounded | .square | .point", defaultValue: ".rounded"),
    ]

    static let itemProps: [APITable.Row] = [
        .init(property: "key", description: "Unique key", type: "Key", defaultValue: "-"),
        .init(property: "label", description: "Tab label", type: "String", defaultValue: "-"),
        .init(property: "icon", description: "Leading icon", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "children", description: "Panel content", type: "@ViewBuilder", defaultValue: "-"),
        .init(property: "disabled", description: "Whether the tab is disabled", type: "Bool", defaultValue: "false"),
    ]
}
