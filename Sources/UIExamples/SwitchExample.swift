import SwiftUI
import ThemeKit
import NoraUI

/// Switch, laid out as LobeHub UI documents it: the default states, async loading, a labelled
/// field, then the parameters.
struct SwitchExample: View {
    @State private var checked = false
    @State private var asyncChecked = false
    @State private var asyncLoading = false
    @State private var notifications = true

    var body: some View {
        ExamplePage(title: "Switch", summary: "An on/off switch with a springy thumb, inner icons or text, loading, and an optional label and description.") {
            ExampleBlock(title: "Default", code: SwitchCode.basic) {
                VStack(alignment: .leading, spacing: 16) {
                    row("Default:") { Switch(isOn: $checked) }
                    row("Small:") { Switch(isOn: $checked, size: .small) }
                    row("With Icons:") {
                        Switch(isOn: $checked) {
                            Icon(.tick02, size: 12)
                        } uncheckedChildren: {
                            Icon(.cancel01, size: 12)
                        }
                    }
                    row("With Text:") {
                        Switch(isOn: $checked) {
                            SwiftUI.Text("ON")
                        } uncheckedChildren: {
                            SwiftUI.Text("OFF")
                        }
                    }
                    row("Disabled:") { Switch(disabled: true) }
                    row("Disabled Checked:") { Switch(defaultChecked: true, disabled: true) }
                    row("Loading:") { Switch(loading: true) }
                    row("Loading Small:") { Switch(size: .small, loading: true) }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(title: "Async Loading", code: SwitchCode.async) {
                row("Async:") {
                    Switch(isOn: Binding(get: { asyncChecked }, set: changeLater), loading: asyncLoading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            ExampleBlock(
                title: "Label and Description",
                note: "label sits on the leading side of the switch, in one row with description; clicking it toggles the switch.",
                code: SwitchCode.field
            ) {
                Switch(
                    isOn: $notifications,
                    label: "Desktop notifications",
                    description: "Show a banner when a reply finishes while Nora is in the background"
                )
                .frame(maxWidth: 420)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SwitchAPIs()
        }
    }

    private func changeLater(_ value: Bool) {
        asyncLoading = true
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            asyncChecked = value
            asyncLoading = false
        }
    }

    private func row(_ title: String, @ViewBuilder control: () -> some View) -> some View {
        HStack(spacing: 8) {
            NoraUI.Text(title)
            control()
        }
    }
}

/// Switch's parameters, as LobeHub UI's types document them.
private struct SwitchAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "isOn", description: "Whether the switch is checked", type: "Binding<Bool>", defaultValue: "-"),
                .init(property: "defaultChecked", description: "Initial state when the switch keeps its own", type: "Bool", defaultValue: "false"),
                .init(property: "checkedChildren", description: "Shown inside the track when checked; grows the track", type: "() -> some View", defaultValue: "-"),
                .init(property: "uncheckedChildren", description: "Shown inside the track when unchecked; grows the track", type: "() -> some View", defaultValue: "-"),
                .init(property: "size", description: "Size of the switch", type: "SwitchSize", defaultValue: ".default"),
                .init(property: "disabled", description: "Whether the switch is disabled", type: "Bool", defaultValue: "false"),
                .init(property: "loading", description: "Show a spinner in the thumb; the switch does not toggle", type: "Bool", defaultValue: "false"),
                .init(property: "stretchOnPress", description: "Widen the thumb while the switch is pressed", type: "Bool", defaultValue: "true"),
                .init(property: "label", description: "Label on the leading side, in one row with description; clicking it toggles", type: "String?", defaultValue: "-"),
                .init(property: "description", description: "Muted line under label", type: "String?", defaultValue: "-"),
                .init(property: "onChange", description: "Called with the new state when the switch changes", type: "((Bool) -> Void)?", defaultValue: "-"),
                .init(property: "onClick", description: "Called with the next state when the switch is clicked", type: "((Bool) -> Void)?", defaultValue: "-"),
            ])
        }
    }
}
