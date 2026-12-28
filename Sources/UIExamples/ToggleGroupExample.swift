import SwiftUI
import ThemeKit
import NoraUI

/// ToggleGroup, laid out as LobeHub UI documents it: the default, multiple and responsive demos,
/// then the parameters, how selection works and the variants.
struct ToggleGroupExample: View {
    var body: some View {
        ExamplePage(title: "ToggleGroup", summary: "A frameless group of action buttons for mode switches. Single selection by default, opt-in multiple selection via the Segmented-like detached variant.") {
            ExampleBlock(
                title: "Default",
                note: "The default outlined variant is a joined group: a border round it and hairlines between items. The borderless variant is detached action buttons for flush toolbars. Hover and pressed states follow ActionIcon.",
                code: ToggleGroupCode.basic
            ) {
                ToggleGroupDefaultDemo()
            }
            ExampleBlock(
                title: "Multiple",
                note: "values (or defaultValues) turns the group into a multi-select: every item toggles on its own, and clicking a pressed item deselects it (none is valid). It defaults to the segmented variant, whose items are detached pills with their own pressed background, because a single sliding indicator cannot show several active items at once.",
                code: ToggleGroupCode.multiple
            ) {
                ToggleGroupMultipleDemo()
            }
            ExampleBlock(
                title: "Responsive Labels",
                note: "collapsesLabels hides the labels where the group has no room for them, leaving icon-only buttons.",
                code: ToggleGroupCode.responsive
            ) {
                VStack(alignment: .leading, spacing: 16) {
                    ToggleGroupToolbar(width: 320)
                    ToggleGroupToolbar(width: 160)
                }
            }
            ToggleGroupAPIs()
        }
    }
}

private enum ToggleGroupMode { case preview, source }

private let toggleGroupModes = [
    ToggleGroupOption(value: ToggleGroupMode.preview, label: "Preview", icon: .view),
    ToggleGroupOption(value: ToggleGroupMode.source, label: "Source", icon: .sourceCode),
]

private struct ToggleGroupDefaultDemo: View {
    @State private var mode = ToggleGroupMode.preview

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            NoraUI.ToggleGroup(options: toggleGroupModes, value: $mode)
            NoraUI.ToggleGroup(options: toggleGroupModes, defaultValue: .preview, size: .small)
            NoraUI.ToggleGroup(options: toggleGroupModes, defaultValue: .preview, variant: .borderless)
            NoraUI.ToggleGroup(
                options: [
                    ToggleGroupOption(value: "a", label: "Alpha"),
                    ToggleGroupOption(value: "b", label: "Beta", disabled: true),
                    ToggleGroupOption(value: "gamma", label: "Gamma"),
                ],
                defaultValue: "b"
            )
        }
    }
}

private struct ToggleGroupMultipleDemo: View {
    @State private var days = ["Mon", "Tue", "Wed", "Thu", "Fri"]

    private static let options: [ToggleGroupOption<String>] = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            NoraUI.ToggleGroup(options: Self.options, values: $days)
            NoraUI.ToggleGroup(options: Self.options, defaultValues: ["Wed", "Fri"], size: .small)
        }
    }
}

private struct ToggleGroupToolbar: View {
    let width: CGFloat

    var body: some View {
        NoraUI.ToggleGroup(options: toggleGroupModes, defaultValue: .preview, variant: .borderless, collapsesLabels: true)
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(8)
            .frame(width: width)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.themed { $0.content.border }, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
            )
    }
}

private struct ToggleGroupAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("ToggleGroup")
            APITable(rows: [
                .init(property: "options", description: "The buttons", type: "[ToggleGroupOption<Value>]", defaultValue: "-"),
                .init(property: "value", description: "The chosen value (controlled)", type: "Binding<Value>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled); none is chosen without it", type: "Value?", defaultValue: "-"),
                .init(property: "values", description: "The pressed values of a multi-select (controlled)", type: "Binding<[Value]>", defaultValue: "-"),
                .init(property: "defaultValues", description: "Initial values of a multi-select (uncontrolled)", type: "[Value]", defaultValue: "-"),
                .init(property: "variant", description: "Joined, detached, or pills in a track", type: "ToggleGroupVariant", defaultValue: ".outlined; .segmented when multiple"),
                .init(property: "size", description: "Middle or small", type: "ToggleGroupSize", defaultValue: ".middle"),
                .init(property: "disabled", description: "Stops every button", type: "Bool", defaultValue: "false"),
                .init(property: "collapsesLabels", description: "Shows only the icons where there is no room for the labels", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with the new value, or values when multiple", type: "(Value) -> Void", defaultValue: "-"),
            ])
            heading("Selection semantics")
            note("• Single (default): value. The pressed item cannot be deselected.")
            note("• Multiple: values, in the options' order. Any item can be pressed or released, including clearing the whole selection.")
            heading("ToggleGroupOption")
            APITable(rows: [
                .init(property: "value", description: "Unique value identifying the option", type: "Value", defaultValue: "-"),
                .init(property: "label", description: "Label text (hidable with collapsesLabels)", type: "String?", defaultValue: "-"),
                .init(property: "icon", description: "Leading icon", type: "Hugeicon?", defaultValue: "-"),
                .init(property: "disabled", description: "Whether the option is disabled", type: "Bool", defaultValue: "false"),
                .init(property: "title", description: "Tooltip, and the name for assistive apps without a label", type: "String?", defaultValue: "-"),
            ])
            note("A plain string option is shorthand for ToggleGroupOption(value: option, label: option).")
            heading("Variants")
            note("• outlined (default): joined group with a border, hairlines and square inner corners.")
            note("• borderless: detached action buttons with a 2pt gap, for flush toolbars.")
            note("• segmented: a Segmented-like filled track with detached pills. Each carries its own pressed background instead of a sliding indicator, so several can be active at once.")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
