import SwiftUI
import ThemeKit
import NoraUI

/// Slider, laid out as LobeHub UI documents it: the default demo, then Slider's and
/// SliderWithInput's parameters.
struct SliderExample: View {
    var body: some View {
        ExamplePage(title: "Slider", summary: "Slider and SliderWithInput components.") {
            ExampleBlock(title: "Default", code: SliderCode.basic) {
                SliderDemo()
            }
            SliderAPIs()
        }
    }
}

private struct SliderDemo: View {
    @State private var value = 0.7

    var body: some View {
        VStack(spacing: 24) {
            NoraUI.Slider(defaultValue: 30)
            NoraUI.Slider(defaultValue: 60, disabled: true)
            SliderWithInput(value: $value, min: 0, max: 1, step: 0.1)
            SliderWithInput(defaultValue: 20, min: 0, max: 100, size: .small)
        }
        .frame(maxWidth: 480)
        .padding(16)
    }
}

private struct SliderAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Slider")
            APITable(rows: [
                .init(property: "value", description: "The value (controlled)", type: "Binding<Double>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled)", type: "Double?", defaultValue: "min"),
                .init(property: "min / max", description: "The values at the track's ends", type: "Double", defaultValue: "0 / 100"),
                .init(property: "step", description: "What the value moves by; 0 for any value", type: "Double", defaultValue: "1"),
                .init(property: "largeStep", description: "What Shift with an arrow key, Page Up and Page Down move it by", type: "Double", defaultValue: "10"),
                .init(property: "label", description: "Label above the track, with the current value on the right", type: "String?", defaultValue: "-"),
                .init(property: "unit", description: "Unit after the current value, e.g. %; shows the value row even without a label", type: "String?", defaultValue: "-"),
                .init(property: "format", description: "Writes the current value in place of the number and unit; shows the value row even without a label", type: "((Double) -> String)?", defaultValue: "-"),
                .init(property: "disabled", description: "Greys the slider out", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with each new value", type: "(Double) -> Void", defaultValue: "-"),
                .init(property: "onChangeComplete", description: "Called once the thumb is let go or a key moved it", type: "(Double) -> Void", defaultValue: "-"),
            ])
            heading("SliderWithInput")
            SwiftUI.Text("Takes value, defaultValue, min, max, step, disabled, onChange and onChangeComplete as Slider does.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
            APITable(rows: [
                .init(property: "size", description: "The field's size; small is narrow and has no buttons", type: "InputSize", defaultValue: ".middle"),
                .init(property: "controls", description: "Shows the field's up and down buttons", type: "Bool", defaultValue: "true"),
                .init(property: "gap", description: "Between the slider and the field", type: "CGFloat", defaultValue: "16"),
                .init(property: "variant", description: "The field's look", type: "InputVariant?", defaultValue: "auto"),
                .init(property: "shadow", description: "Lifts the field with a shadow", type: "Bool", defaultValue: "false"),
                .init(property: "unlimitedInput", description: "Lets the field take values past max", type: "Bool", defaultValue: "false"),
                .init(property: "changeOnWheel", description: "Lets the scroll wheel step the focused field", type: "Bool", defaultValue: "false"),
            ])
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
