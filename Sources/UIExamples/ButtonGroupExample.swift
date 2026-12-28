import SwiftUI
import ThemeKit
import NoraUI

/// ButtonGroup, laid out as LobeHub UI documents it: usage, the demo, then its parameters.
struct ButtonGroupExample: View {
    var body: some View {
        ExamplePage(title: "ButtonGroup", summary: "A single choice shown as a row of joined buttons under a label, such as a billing period or a view mode.") {
            SwiftUI.Text("Usage").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("A radio group drawn as joined buttons: value (or defaultValue) is the picked option, onChange receives a new pick, and picking the current one again does nothing. Arrow keys move the pick. It draws lobe buttons in a filled track.")
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
                .fixedSize(horizontal: false, vertical: true)
            ExampleBlock(title: "Basic", code: ButtonGroupCode.basic) {
                ButtonGroupDemo()
            }
            ButtonGroupAPIs()
        }
    }
}

private struct ButtonGroupDemo: View {
    @State private var value: String? = "yearly"

    var body: some View {
        ButtonGroup(
            options: [
                ButtonGroupOption(value: "monthly", label: "Monthly"),
                ButtonGroupOption(value: "quarterly", label: "Quarterly"),
                ButtonGroupOption(value: "yearly", label: "Yearly"),
            ],
            value: $value,
            label: "Billing period"
        )
        .padding(24)
    }
}

private struct ButtonGroupAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "options", description: "The choices. A string is both the value and the label.", type: "[ButtonGroupOption]", defaultValue: "-"),
                .init(property: "value", description: "Picked value (controlled).", type: "Binding<String?>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled).", type: "String?", defaultValue: "-"),
                .init(property: "label", description: "Field label above the buttons.", type: "String?", defaultValue: "-"),
                .init(property: "disabled", description: "Stops every button.", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with the picked value. Picking the current value again does nothing.", type: "(String) -> Void", defaultValue: "-"),
            ])
        }
    }
}
