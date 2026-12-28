import SwiftUI
import ThemeKit
import NoraUI

/// Checkbox, laid out as LobeHub UI documents it: the default demo, then the parameters of
/// Checkbox and CheckboxGroup.
struct CheckboxExample: View {
    @State private var fruits = ["apple"]

    var body: some View {
        ExamplePage(title: "Checkbox", summary: "Checkbox and CheckboxGroup with the lobe visual style.") {
            ExampleBlock(title: "Default", code: CheckboxCode.basic) {
                VStack(alignment: .leading, spacing: 16) {
                    Checkbox("Default checked", defaultChecked: true)
                    Checkbox("Indeterminate", indeterminate: true)
                    Checkbox("Circle shape", shape: .circle)
                    Checkbox("Custom color", defaultChecked: true, backgroundColor: .hueOrange)
                    Checkbox("Disabled", defaultChecked: true, disabled: true)
                    Checkbox("Bigger box", size: 20)
                    Checkbox("A long label wraps onto several lines while the box stays centred on the first line")
                        .frame(maxWidth: 320, alignment: .leading)
                    CheckboxGroup(options: ["apple", "banana", "cherry"], value: $fruits)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            CheckboxAPIs()
        }
    }
}

/// Checkbox's and CheckboxGroup's parameters, as LobeHub UI's documentation lists them.
private struct CheckboxAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("Checkbox").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "isOn", description: "Controlled state", type: "Binding<Bool>", defaultValue: "-"),
                .init(property: "defaultChecked", description: "Initial state when the checkbox keeps its own", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "State change callback", type: "((Bool) -> Void)?", defaultValue: "-"),
                .init(property: "indeterminate", description: "Show minus indicator", type: "Bool", defaultValue: "false"),
                .init(property: "size", description: "Box size in points", type: "CGFloat", defaultValue: "16"),
                .init(property: "shape", description: "Box shape", type: "CheckboxShape", defaultValue: ".square"),
                .init(property: "backgroundColor", description: "Checked background colour", type: "Color?", defaultValue: "primary"),
                .init(property: "label", description: "Label content; a string or a view", type: "String / () -> some View", defaultValue: "-"),
                .init(property: "disabled", description: "Disable interaction", type: "Bool", defaultValue: "false"),
            ])
            SwiftUI.Text("CheckboxGroup").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary)
                .padding(.top, 8)
            APITable(rows: [
                .init(property: "options", description: "Checkbox list; a string, or a value with its label and a description", type: "[CheckboxGroupOption]", defaultValue: "-"),
                .init(property: "value", description: "Controlled selected values", type: "Binding<[String]>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial selected values", type: "[String]", defaultValue: "[]"),
                .init(property: "onChange", description: "Selection change callback", type: "(([String]) -> Void)?", defaultValue: "-"),
                .init(property: "horizontal", description: "Row layout", type: "Bool", defaultValue: "true"),
                .init(property: "gap", description: "Gap between items", type: "CGFloat", defaultValue: "12"),
            ])
        }
    }
}
