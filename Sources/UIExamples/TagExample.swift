import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Tag, laid out as LobeHub UI documents it: presets, any colour, variants, shapes and sizes,
/// closing, then its parameters.
struct TagExample: View {
    var body: some View {
        ExamplePage(
            title: "Tag",
            summary: "Standalone colored tag for statuses and categorization, with preset and hex colors, sizes, shapes, variants, and a closable affordance."
        ) {
            ExampleBlock(title: "Presets", code: TagCode.presets) {
                Flexbox(gap: 16, padding: 16) {
                    Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                        ForEach([TagColor.success, .warning, .error, .info], id: \.self) { color in
                            Tag(color.name, color: color)
                        }
                    }
                    Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                        ForEach(TagColor.presets, id: \.self) { color in
                            Tag(color.name, color: color)
                        }
                    }
                }
            }
            ExampleBlock(
                title: "Any color",
                note: "LobeHub UI's hex strings: .custom takes any colour and draws it as it is, not as a tint.",
                code: TagCode.custom
            ) {
                Flexbox(horizontal: true, gap: 8, wrap: .wrap, padding: 16) {
                    Tag("outlined", variant: .outlined, icon: .checkmarkBadge01)
                    Tag("custom outlined", color: .custom(.hueBlue), variant: .outlined, icon: .checkmarkBadge01)
                    Tag("custom filled", color: .custom(.hueBlue), variant: .filled, icon: .checkmarkBadge01)
                    Tag("custom solid", color: .custom(.hueBlue), variant: .solid, icon: .checkmarkBadge01)
                    Tag("custom borderless", color: .custom(.hueBlue), variant: .borderless, icon: .checkmarkBadge01)
                }
            }
            ExampleBlock(title: "Variants", code: TagCode.variants) {
                Flexbox(gap: 8, padding: 16) {
                    ForEach(TagVariant.allCases, id: \.self) { variant in
                        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                            ForEach([TagColor.gold, .purple, .success, .error], id: \.self) { color in
                                Tag("\(color.name) \(variant.rawValue)", color: color, variant: variant)
                            }
                        }
                    }
                }
            }
            ExampleBlock(title: "Shapes & sizes", code: TagCode.sizes) {
                Flexbox(gap: 8, padding: 16) {
                    ForEach(TagSize.allCases, id: \.self) { size in
                        Flexbox(horizontal: true, gap: 8, wrap: .wrap) {
                            Tag("\(size.rawValue) normal", color: .blue, size: size)
                            Tag("\(size.rawValue) round", color: .volcano, size: size, shape: .round)
                            Tag("\(size.rawValue) round solid", color: .custom(.hueBlue), variant: .solid, size: size, shape: .round)
                        }
                    }
                }
            }
            ExampleBlock(
                title: "Closable",
                note: "The close button calls onClose and takes the tag away. Open the page again to bring them back.",
                code: TagCode.closable
            ) {
                Flexbox(horizontal: true, gap: 8, wrap: .wrap, padding: 16) {
                    Tag("closable", color: .blue, closable: true)
                    Tag("custom close icon", color: .green, closable: true, closeIcon: .multiplicationSign)
                    Tag("custom closable", color: .custom(.hueMagenta), closable: true)
                }
            }
            TagAPIs()
        }
    }
}

/// Tag's parameters, as LobeHub UI's documentation lists them.
private struct TagAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Takes a string, or any view as its label. Preset and status colours come from the theme, so they follow light and dark.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary)
            APITable(rows: [
                .init(property: "color", description: "A preset (red, volcano, orange, gold, yellow, lime, green, cyan, blue, geekblue, purple, magenta, gray), a status (success, warning, error, info, processing), or .custom(Color)", type: "TagColor?", defaultValue: "-"),
                .init(property: "variant", description: "filled: a tinted background. outlined: a coloured border. borderless: the text alone. solid: the colour, under text that reads on it", type: "TagVariant", defaultValue: ".filled"),
                .init(property: "size", description: "Height 20, 22 or 28", type: "TagSize", defaultValue: ".middle"),
                .init(property: "shape", description: "round makes a pill", type: "TagShape", defaultValue: ".normal"),
                .init(property: "icon", description: "An icon before the label", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "closable", description: "Shows a close button", type: "Bool", defaultValue: "false"),
                .init(property: "closeIcon", description: "The close button's icon", type: "Hugeicon?", defaultValue: ".cancel01"),
                .init(property: "onClick", description: "Called when the tag is clicked", type: "(() -> Void)?", defaultValue: "-"),
                .init(property: "onClose", description: "Called when the close button is clicked, before the tag goes", type: "(() -> Void)?", defaultValue: "-"),
            ])
        }
    }
}
