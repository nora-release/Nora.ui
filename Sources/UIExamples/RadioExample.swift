import SwiftUI
import ThemeKit
import NoraUI

/// Radio, laid out as LobeHub UI documents it: the default demo, then Radio's and RadioGroup's
/// parameters.
struct RadioExample: View {
    var body: some View {
        ExamplePage(title: "Radio", summary: "Radio and RadioGroup with lobe visual style.") {
            ExampleBlock(title: "Default", code: RadioCode.basic) {
                RadioDemo()
            }
            RadioAPIs()
        }
    }
}

private struct RadioDemo: View {
    @State private var fruit: String? = "apple"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            RadioGroup(options: ["apple", "banana", "cherry"], value: $fruit)
            RadioGroup(
                options: [
                    RadioGroupOption(value: "small", label: "Small"),
                    RadioGroupOption(value: "medium", label: "Medium"),
                    RadioGroupOption(value: "large", label: "Large (disabled)", disabled: true),
                ],
                defaultValue: "medium",
                horizontal: false
            )
            RadioGroup(options: ["20px"], defaultValue: "20px", size: 20)
            RadioGroup(options: ["all", "disabled"], defaultValue: "all", disabled: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct RadioAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Radio")
            note("Radio draws a dot and its label; RadioGroup owns which one is chosen.")
            APITable(rows: [
                .init(property: "checked", description: "Whether the dot is filled", type: "Bool", defaultValue: "-"),
                .init(property: "size", description: "Dot size in points", type: "CGFloat", defaultValue: "16"),
                .init(property: "backgroundColor", description: "The chosen dot's colour", type: "Color?", defaultValue: "primary"),
                .init(property: "disabled", description: "Greys the radio out", type: "Bool", defaultValue: "false"),
                .init(property: "action", description: "Called when it is clicked", type: "() -> Void", defaultValue: "-"),
                .init(property: "label", description: "What sits beside the dot", type: "() -> some View", defaultValue: "-"),
            ])
            heading("RadioGroup")
            APITable(rows: [
                .init(property: "options", description: "The choices", type: "[RadioGroupOption]", defaultValue: "-"),
                .init(property: "value", description: "The chosen value", type: "Binding<String?>", defaultValue: "-"),
                .init(property: "defaultValue", description: "The first choice of a group that keeps its own", type: "String?", defaultValue: "-"),
                .init(property: "horizontal", description: "Row layout", type: "Bool", defaultValue: "true"),
                .init(property: "gap", description: "Gap between items", type: "CGFloat?", defaultValue: "12"),
                .init(property: "label", description: "Group label above the options; it names the group for assistive apps", type: "String?", defaultValue: "-"),
                .init(property: "optionVariant", description: "How each option is drawn: .list a plain radio and label, .pills a bordered pill and .cards a bordered card (with room for a description); the chosen pill or card takes a primary border", type: "RadioOptionVariant", defaultValue: ".list"),
                .init(property: "size", description: "The dots' size", type: "CGFloat", defaultValue: "16"),
                .init(property: "disabled", description: "Greys out every option", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with the chosen value", type: "(String) -> Void", defaultValue: "-"),
            ])
            note("options also accepts plain strings as shorthand: [\"http\", \"https\"] is the same as [RadioGroupOption(value: \"http\"), …].")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
