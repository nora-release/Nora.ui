import SwiftUI
import ThemeKit
import NoraUI

/// Segmented, laid out as LobeHub UI documents it: the demo with its controls, measures of your
/// own, the parts to compose one by hand, then the parameters.
struct SegmentedExample: View {
    @State private var block = false
    @State private var glass = false
    @State private var shadow = false
    @State private var size = SegmentedSize.middle
    @State private var variant = SegmentedVariant.filled
    @State private var vertical = false
    @State private var time = "daytime"

    private static let animals: [SegmentedOption<String>] = [
        SegmentedOption(value: "cat", label: "Cat", icon: .cat),
        SegmentedOption(value: "dog", label: "Dog", icon: .pawPrint),
        SegmentedOption(value: "rabbit", label: "Rabbit", icon: .rabbit),
    ]
    private static let periods: [SegmentedOption<String>] = ["Daily", "Weekly", "Monthly"]

    var body: some View {
        ExamplePage(title: "Segmented", summary: "Segmented control: one choice of several, with a sliding active indicator.") {
            ExampleBlock(
                title: "Default",
                code: SegmentedCode.basic(block: block, glass: glass, shadow: shadow, size: size, variant: variant, vertical: vertical)
            ) {
                ExampleControl(name: "block", value: $block)
                ExampleControl(name: "glass", value: $glass)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "size", values: SegmentedSize.allCases, value: $size)
                ExampleControl(name: "variant", values: SegmentedVariant.allCases, value: $variant)
                ExampleControl(name: "vertical", value: $vertical)
            } content: {
                Segmented(
                    options: Self.animals, defaultValue: "cat", size: size, variant: variant,
                    block: block, glass: glass, shadow: shadow, vertical: vertical
                )
                .frame(maxWidth: .infinity)
            }
            ExampleBlock(
                title: "Custom semantic styling",
                note: "styles sets each part's measures: the track's padding and corners, and the options' height, padding, font and corners. For a compact control set itemHeight and itemPaddingInline; the indicator follows the option's measured size.",
                code: SegmentedCode.semantic
            ) {
                VStack(spacing: 16) {
                    Segmented(
                        options: Self.periods, block: true,
                        styles: SegmentedStyles(rootPadding: 3, itemHeight: 28, itemPaddingInline: 8, itemFontSize: 12)
                    )
                    Segmented(
                        options: Self.periods, size: .large, block: true,
                        styles: SegmentedStyles(rootRadius: 999, itemRadius: 999)
                    )
                }
                .frame(maxWidth: 360)
            }
            ExampleBlock(title: "Atom Components", code: SegmentedCode.atoms) {
                SegmentedRoot(value: $time, variant: .filled) {
                    SegmentedItem(value: "daytime") { SwiftUI.Text("Daytime") }
                    SegmentedItem(value: "light") { SwiftUI.Text("Light") }
                    SegmentedItem(value: "dark") { SwiftUI.Text("Dark") }
                }
            }
            SegmentedAPIs()
        }
    }
}

private struct SegmentedAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Segmented")
            APITable(rows: [
                .init(property: "options", description: "The choices", type: "[SegmentedOption<Value>]", defaultValue: "-"),
                .init(property: "value", description: "The chosen value (controlled)", type: "Binding<Value>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled); none is chosen without it", type: "Value?", defaultValue: "-"),
                .init(property: "label", description: "Field label above the control; it names the group for assistive apps", type: "String?", defaultValue: "-"),
                .init(property: "size", description: "Small, middle or large", type: "SegmentedSize", defaultValue: ".middle"),
                .init(property: "variant", description: "Filled or outlined track with a sliding indicator", type: "SegmentedVariant", defaultValue: ".filled"),
                .init(property: "block", description: "Fills the width, the options sharing it evenly", type: "Bool", defaultValue: "false"),
                .init(property: "glass", description: "Blurs what is behind the track", type: "Bool", defaultValue: "false"),
                .init(property: "shadow", description: "A shadow under the track", type: "Bool", defaultValue: "false"),
                .init(property: "vertical", description: "Stacks the options", type: "Bool", defaultValue: "false"),
                .init(property: "disabled", description: "Stops every option", type: "Bool", defaultValue: "false"),
                .init(property: "styles", description: "Measures of your own for the parts", type: "SegmentedStyles", defaultValue: "-"),
                .init(property: "onChange", description: "Called with a new choice", type: "(Value) -> Void", defaultValue: "-"),
            ])
            heading("SegmentedOption")
            APITable(rows: [
                .init(property: "value", description: "Unique value", type: "Value", defaultValue: "-"),
                .init(property: "label", description: "Option label", type: "String?", defaultValue: "-"),
                .init(property: "icon", description: "Leading icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "disabled", description: "Whether the item is disabled", type: "Bool", defaultValue: "false"),
                .init(property: "title", description: "Tooltip", type: "String?", defaultValue: "-"),
            ])
            SwiftUI.Text("options also accepts plain strings as shorthand: [\"Light\", \"Dark\"] is the same as [SegmentedOption(value: \"Light\", label: \"Light\"), …].")
                .font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
