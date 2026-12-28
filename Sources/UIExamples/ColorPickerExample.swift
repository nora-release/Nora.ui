import SwiftUI
import ThemeKit
import NoraUI

/// ColorPicker, laid out as LobeHub UI documents it: its triggers, sizes, and alpha with formats
/// and empty values, then its parameters.
struct ColorPickerExample: View {
    @State private var color = "#0072f5"

    private let presets = ["#f4416c", "#f88c13", "#ee9e0b", "#379d4a", "#2ec5b6", "#0072f5", "#6c5ce7", "#bd54c6", "#080808"]

    var body: some View {
        ExamplePage(title: "ColorPicker", summary: "Hex colour picking with a saturation area, hue and alpha sliders, HEX / RGB / HSL inputs, presets, recent colours and a picker for the screen.") {
            ExampleBlock(
                title: "Triggers",
                note: "swatch (default) is a colour tile, field sits in forms next to inputs, chip is a rounded pill for toolbars.",
                code: ColorPickerCode.triggers
            ) {
                HStack(spacing: 24) {
                    ColorPicker(value: $color, presets: presets)
                    ColorPicker(value: $color, presets: presets, trigger: .field)
                    ColorPicker(value: $color, presets: presets, trigger: .chip)
                }
            }
            ExampleBlock(title: "Sizes", code: ColorPickerCode.sizes) {
                VStack(alignment: .leading, spacing: 16) {
                    ForEach(ColorPickerTrigger.allCases, id: \.self) { trigger in
                        HStack(spacing: 16) {
                            ForEach(InputSize.allCases, id: \.self) { size in
                                ColorPicker(defaultValue: "#379d4a", size: size, trigger: trigger)
                            }
                        }
                    }
                }
            }
            ExampleBlock(
                title: "Alpha, formats and empty values",
                note: "defaultFormat picks the inputs the panel opens with; the format select in the panel switches between HEX, RGB and HSL. An empty value reads as “No colour”.",
                code: ColorPickerCode.alpha
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 24) {
                        ColorPicker(defaultValue: "#0072f5cc", alpha: true, defaultFormat: .rgb, trigger: .field)
                        ColorPicker(defaultValue: "#f4416c80", alpha: true, defaultFormat: .hsl, trigger: .chip)
                    }
                    HStack(spacing: 24) {
                        ColorPicker(defaultValue: "", trigger: .field)
                        ColorPicker(defaultValue: "")
                        ColorPicker(defaultValue: "#ee9e0b", trigger: .field, disabled: true)
                    }
                }
            }
            ColorPickerAPIs()
        }
    }
}

private struct ColorPickerAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Values are lowercase hex strings; with alpha they are always 8 digits. onChange fires while dragging, onChangeComplete when the pointer is released or an input commits, so write to a store in onChangeComplete. The panel keeps the colour it opened with in the compare swatch: click its top half to restore it.")
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            APITable(rows: [
                .init(property: "value", description: "The colour as hex (controlled); empty is no colour", type: "Binding<String>?", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial colour (uncontrolled)", type: "String", defaultValue: "\"#000000\""),
                .init(property: "alpha", description: "Lets the colour be seen through", type: "Bool", defaultValue: "false"),
                .init(property: "defaultFormat", description: "The inputs the panel opens with", type: "ColorPickerFormat", defaultValue: ".hex"),
                .init(property: "presets", description: "Colours to pick from in the panel", type: "[String]", defaultValue: "[]"),
                .init(property: "recent", description: "Shows the colours committed since the app started, under a Recent tab", type: "Bool", defaultValue: "true"),
                .init(property: "size", description: "The trigger's size", type: "InputSize", defaultValue: ".middle"),
                .init(property: "trigger", description: "A colour tile, an input-like field, or a pill", type: "ColorPickerTrigger", defaultValue: ".swatch"),
                .init(property: "disabled", description: "Greys it out and stops it", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with each new colour, also while dragging", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onChangeComplete", description: "Called once the drag is over or an input commits", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "label", description: "A trigger of your own", type: "() -> View", defaultValue: "-"),
            ])
        }
    }
}
