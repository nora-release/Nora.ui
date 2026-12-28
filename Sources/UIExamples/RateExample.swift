import SwiftUI
import ThemeKit
import NoraUI

/// Rate, laid out as LobeHub UI documents it: the basic demo, then the parameters.
struct RateExample: View {
    @State private var value = 3.5

    var body: some View {
        ExamplePage(title: "Rate", summary: "Star rating that displays any fractional score read-only, or lets users pick a value with pointer or keyboard.") {
            ExampleBlock(title: "Basic", code: RateCode.basic) {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 12) {
                        Rate(value: $value, allowHalf: true)
                        SwiftUI.Text(value.formatted()).font(.app(size: 14)).foregroundStyle(.textPrimary)
                    }
                    Rate(value: .constant(4.3), readOnly: true, size: 16)
                    Rate(defaultValue: 2, icon: .favourite, color: .hueRed)
                    Rate(defaultValue: 3, disabled: true)
                }
            }
            RateAPIs()
        }
    }
}

private struct RateAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Rate")
            APITable(rows: [
                .init(property: "value", description: "The rating (controlled)", type: "Binding<Double>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial rating (uncontrolled)", type: "Double", defaultValue: "0"),
                .init(property: "count", description: "Number of stars", type: "Int", defaultValue: "5"),
                .init(property: "allowHalf", description: "Lets half stars be picked", type: "Bool", defaultValue: "false"),
                .init(property: "readOnly", description: "Only shows the value, any fraction of a star", type: "Bool", defaultValue: "false"),
                .init(property: "disabled", description: "Dims the control and stops it", type: "Bool", defaultValue: "false"),
                .init(property: "icon", description: "The glyph of each star", type: "Hugeicon", defaultValue: ".star"),
                .init(property: "character", description: "Draws the empty and the filled glyph separately, in place of icon", type: "(RateCharacter) -> some View", defaultValue: "-"),
                .init(property: "color", description: "The filled stars' colour", type: "Color", defaultValue: ".hueGold"),
                .init(property: "size", description: "A star's side", type: "CGFloat", defaultValue: "20"),
                .init(property: "gap", description: "The space between stars; half of size when nil", type: "CGFloat?", defaultValue: "-"),
                .init(property: "label", description: "Caption above the stars", type: "String?", defaultValue: "-"),
                .init(property: "showValue", description: "Shows the value to one decimal after the stars", type: "Bool", defaultValue: "false"),
                .init(property: "reviewCount", description: "Number of reviews shown after the stars, as \"1,284 reviews\"", type: "Int?", defaultValue: "-"),
                .init(property: "onChange", description: "Called with a new rating", type: "(Double) -> Void", defaultValue: "-"),
            ])
            SwiftUI.Text("readOnly is read out like \"4.3 out of 5\". Otherwise the arrow keys step by 1 (or 0.5 with allowHalf), and Home and End jump to 0 and count.")
                .font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
