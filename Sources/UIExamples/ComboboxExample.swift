import SwiftUI
import ThemeKit
import NoraUI

/// Combobox, laid out as LobeHub UI documents it: how it is used with its demo, then the parameters.
struct ComboboxExample: View {
    @State private var timezone: String? = "Asia/Kolkata"
    @State private var label = "Timezone"
    @State private var placeholder = "Search timezones"
    @State private var disabled = false

    private let timezones = [
        ComboboxOption("America/Los_Angeles", label: "Pacific Time, Los Angeles"),
        ComboboxOption("America/Denver", label: "Mountain Time, Denver"),
        ComboboxOption("America/Chicago", label: "Central Time, Chicago"),
        ComboboxOption("America/New_York", label: "Eastern Time, New York"),
        ComboboxOption("Europe/London", label: "London"),
        ComboboxOption("Europe/Berlin", label: "Berlin"),
        ComboboxOption("Asia/Kolkata", label: "India Standard Time, Kolkata"),
        ComboboxOption("Asia/Tokyo", label: "Tokyo"),
        ComboboxOption("Australia/Sydney", label: "Sydney"),
    ]

    var body: some View {
        ExamplePage(title: "Combobox", summary: "A searchable single choice for long option lists such as countries, cities or timezones; the trigger opens a search field over a filtered list.") {
            ExampleBlock(
                title: "Usage",
                note: "Typing filters the options by label, value and keywords, the arrow keys move the highlight and Return picks it.",
                code: ComboboxCode.basic(label: label, placeholder: placeholder, disabled: disabled)
            ) {
                ExampleTextControl(name: "label", value: $label)
                ExampleTextControl(name: "placeholder", value: $placeholder)
                ExampleControl(name: "disabled", value: $disabled)
            } content: {
                Combobox(
                    value: $timezone, options: timezones, placeholder: placeholder,
                    label: label.isEmpty ? nil : label, disabled: disabled
                )
            }
            ComboboxAPIs()
        }
    }
}

private struct ComboboxAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("Combobox")
            APITable(rows: [
                .init(property: "value", description: "Picked value (controlled)", type: "Binding<String?>?", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial value (uncontrolled)", type: "String?", defaultValue: "-"),
                .init(property: "options", description: "The choices; a string is both the value and the label", type: "[ComboboxOption]", defaultValue: "-"),
                .init(property: "placeholder", description: "Trigger text without a value", type: "String", defaultValue: "\"Search options\""),
                .init(property: "label", description: "Field label above the trigger", type: "String?", defaultValue: "-"),
                .init(property: "texts", description: "Your own words for the search field and for no match", type: "ComboboxTexts", defaultValue: "-"),
                .init(property: "disabled", description: "Greys it out and stops it", type: "Bool", defaultValue: "false"),
                .init(property: "open", description: "Whether the list is open (controlled)", type: "Binding<Bool>?", defaultValue: "-"),
                .init(property: "defaultOpen", description: "Whether the list starts open", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with the picked value and its option", type: "(String, ComboboxOption) -> Void", defaultValue: "-"),
                .init(property: "onOpenChange", description: "Called as the list opens or closes", type: "(Bool) -> Void", defaultValue: "-"),
            ])
            heading("ComboboxOption")
            APITable(rows: [
                .init(property: "value", description: "What picking it gives", type: "String", defaultValue: "-"),
                .init(property: "label", description: "Item text, which the search matches", type: "String", defaultValue: "value"),
                .init(property: "keywords", description: "Extra text the search matches, e.g. a country code", type: "String?", defaultValue: "-"),
                .init(property: "disabled", description: "Shown but not to be picked", type: "Bool", defaultValue: "false"),
                .init(property: "content", description: "A view of its own, in place of the label", type: "() -> View", defaultValue: "-"),
            ])
        }
    }

    private func heading(_ title: String) -> some View {
        SwiftUI.Text(title).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }
}
