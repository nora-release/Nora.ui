import SwiftUI
import ThemeKit
import NoraUI

/// ColorSwatches, laid out as LobeHub UI documents it: the demo with its controls, the picker for
/// custom colours, then the parameters.
struct ColorSwatchesExample: View {
    @State private var enableColorPicker = false
    @State private var enableColorSwatches = true
    @State private var gap: Double? = 6
    @State private var shape = ColorSwatchesShape.circle
    @State private var size: Double? = 24
    @State private var color: String? = "#7c5cff"

    private let hues = [
        ColorSwatchesItem("#00000000", title: "Default"),
        ColorSwatchesItem("red", fill: .hueRed, title: "Red"),
        ColorSwatchesItem("orange", fill: .hueOrange, title: "Orange"),
        ColorSwatchesItem("gold", fill: .hueGold, title: "Gold"),
        ColorSwatchesItem("yellow", fill: .hueYellow, title: "Yellow"),
        ColorSwatchesItem("lime", fill: .hueLime, title: "Lime"),
        ColorSwatchesItem("green", fill: .hueGreen, title: "Green"),
        ColorSwatchesItem("cyan", fill: .hueCyan, title: "Cyan"),
        ColorSwatchesItem("blue", fill: .hueBlue, title: "Blue"),
        ColorSwatchesItem("geekblue", fill: .hueGeekblue, title: "Geekblue"),
        ColorSwatchesItem("purple", fill: .huePurple, title: "Purple"),
        ColorSwatchesItem("magenta", fill: .hueMagenta, title: "Magenta"),
        ColorSwatchesItem("volcano", fill: .hueVolcano, title: "Volcano"),
    ]

    private let colors = [
        ColorSwatchesItem("#f4416c", title: "Red"),
        ColorSwatchesItem("#ee9e0b", title: "Gold"),
        ColorSwatchesItem("#379d4a", title: "Green"),
        ColorSwatchesItem("#0072f5", title: "Blue"),
        ColorSwatchesItem("#bd54c6", title: "Purple"),
    ]

    var body: some View {
        ExamplePage(title: "ColorSwatches", summary: "Displays selectable color swatches with an optional picker for custom colors.") {
            ExampleBlock(
                title: "Default",
                code: ColorSwatchesCode.basic(
                    picker: enableColorPicker, swatches: enableColorSwatches, gap: gap ?? 6, shape: shape, size: size ?? 24
                )
            ) {
                ExampleControl(name: "enableColorPicker", value: $enableColorPicker)
                ExampleControl(name: "enableColorSwatches", value: $enableColorSwatches)
                ExampleNumberControl(name: "gap", value: $gap, min: 0)
                ExampleControl(name: "shape", values: ColorSwatchesShape.allCases, value: $shape)
                ExampleNumberControl(name: "size", value: $size, min: 12)
            } content: {
                ColorSwatches(
                    colors: hues, enableColorPicker: enableColorPicker, enableColorSwatches: enableColorSwatches,
                    shape: shape, size: size ?? 24, gap: gap ?? 6
                )
            }
            ExampleBlock(
                title: "Custom colour",
                note: "A picked colour that is none of the swatches shows as its own in front of the +; click it to edit that colour, or + to pick another. renderPicker wraps the built-in picker or replaces it.",
                code: ColorSwatchesCode.custom
            ) {
                VStack(alignment: .leading, spacing: 24) {
                    section("Built-in") {
                        ColorSwatches(colors: colors, value: $color, enableColorPicker: true)
                    }
                    section("Wrap the built-in picker") {
                        ColorSwatches(colors: colors, value: $color, enableColorPicker: true) { context, picker in
                            picker
                            NoraUI.Text(context.value ?? "preset", type: .secondary, fontSize: 12, code: true)
                        }
                    }
                    section("Replace it with an alpha picker") {
                        ColorSwatches(colors: colors, value: $color, enableColorPicker: true) { context, _ in
                            ColorPicker(value: .constant(context.value ?? ""), alpha: true, trigger: .field, onChangeComplete: context.onChange)
                        }
                    }
                }
            }
            ColorSwatchesAPIs()
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            NoraUI.Text(title, type: .secondary)
            content()
        }
    }
}

private struct ColorSwatchesAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("ColorSwatches")
            APITable(rows: [
                .init(property: "colors", description: "The swatches", type: "[ColorSwatchesItem]", defaultValue: "-"),
                .init(property: "value", description: "The colour chosen (controlled)", type: "Binding<String?>?", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial colour (uncontrolled)", type: "String?", defaultValue: "-"),
                .init(property: "enableColorPicker", description: "Shows a picker for custom colours", type: "Bool", defaultValue: "false"),
                .init(property: "enableColorSwatches", description: "Shows the swatches; without them the picker is one swatch that offers them", type: "Bool", defaultValue: "true"),
                .init(property: "shape", description: "Round or square", type: "ColorSwatchesShape", defaultValue: ".circle"),
                .init(property: "size", description: "A swatch's side", type: "CGFloat", defaultValue: "24"),
                .init(property: "gap", description: "The room between them", type: "CGFloat", defaultValue: "6"),
                .init(property: "customText", description: "The picker's tooltip", type: "String", defaultValue: "\"Custom\""),
                .init(property: "onChange", description: "Called with the colour chosen", type: "(String?) -> Void", defaultValue: "-"),
                .init(property: "renderPicker", description: "Wraps or replaces the built-in picker", type: "(Context, Picker) -> View", defaultValue: "-"),
            ])
            heading("ColorSwatchesItem")
            APITable(rows: [
                .init(property: "color", description: "The colour's value: hex, or a name with fill; empty is the theme's own colour", type: "String", defaultValue: "-"),
                .init(property: "fill", description: "What it is drawn in, for a colour of the theme", type: "Color?", defaultValue: "-"),
                .init(property: "title", description: "Tooltip text for the colour", type: "String?", defaultValue: "-"),
            ])
            heading("ColorSwatchesPickerContext")
            APITable(rows: [
                .init(property: "active", description: "Whether the current value is a custom colour (not one of colors)", type: "Bool", defaultValue: "-"),
                .init(property: "value", description: "The custom colour, nil while a swatch is chosen", type: "String?", defaultValue: "-"),
                .init(property: "onChange", description: "Chooses a colour", type: "(String?) -> Void", defaultValue: "-"),
                .init(property: "presets", description: "The color of every item in colors", type: "[String]", defaultValue: "-"),
                .init(property: "shape", description: "The swatches' shape", type: "ColorSwatchesShape", defaultValue: "-"),
                .init(property: "size", description: "The swatches' side", type: "CGFloat", defaultValue: "-"),
            ])
        }
    }

    private func heading(_ title: String) -> some View {
        SwiftUI.Text(title).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
