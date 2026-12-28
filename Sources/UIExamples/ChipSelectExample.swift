import SwiftUI
import ThemeKit
import NoraUI

/// ChipSelect, laid out as LobeHub UI documents it: usage, the demo, then its parameters.
struct ChipSelectExample: View {
    var body: some View {
        ExamplePage(title: "ChipSelect", summary: "A multi-select row of chips under a label with an \"N selected\" counter, for picking extras, interests or notification topics.") {
            SwiftUI.Text("Usage").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Each option is a toggle chip; value (or defaultValue) holds the picked values in the options' order, and onChange receives the next list. While something is picked, the label row shows \"N selected\" (showCount: false hides it). Picked chips carry a check mark.")
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            ExampleBlock(title: "Basic", code: ChipSelectCode.basic) {
                ChipSelectDemo()
            }
            ChipSelectAPIs()
        }
    }
}

private struct ChipSelectDemo: View {
    @State private var value = ["deploys", "incidents"]

    var body: some View {
        ChipSelect(
            options: [
                ChipSelectOption(value: "deploys", label: "Deploys"),
                ChipSelectOption(value: "incidents", label: "Incidents"),
                ChipSelectOption(value: "billing", label: "Billing"),
                ChipSelectOption(value: "security", label: "Security"),
                ChipSelectOption(value: "usage", label: "Usage spikes"),
            ],
            value: $value,
            label: "Notify me about"
        )
        .padding(24)
    }
}

private struct ChipSelectAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "options", description: "Chips. A string is both the value and the label.", type: "[ChipSelectOption]", defaultValue: "-"),
                .init(property: "value", description: "Picked values (controlled).", type: "Binding<[String]>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial picked values (uncontrolled).", type: "[String]", defaultValue: "[]"),
                .init(property: "label", description: "Field label above the chips.", type: "String?", defaultValue: "-"),
                .init(property: "disabled", description: "Stops every chip.", type: "Bool", defaultValue: "false"),
                .init(property: "showCount", description: "Show \"N selected\" on the right of the label row while something is picked.", type: "Bool", defaultValue: "true"),
                .init(property: "selectedText", description: "The counter next to the label; {count} is replaced by the number of picked chips.", type: "String", defaultValue: "\"{count} selected\""),
                .init(property: "onChange", description: "Called with the next picked values.", type: "([String]) -> Void", defaultValue: "-"),
            ])
        }
    }
}
