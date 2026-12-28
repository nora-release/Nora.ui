import SwiftUI
import ThemeKit
import NoraUI

/// AutoComplete, laid out as LobeHub UI documents it: the default demo, then its parameters.
struct AutoCompleteExample: View {
    var body: some View {
        ExamplePage(title: "AutoComplete", summary: "An input that filters its own suggestion list as you type.") {
            ExampleBlock(title: "Default", code: AutoCompleteCode.basic) {
                AutoCompleteDemo()
            }
            SwiftUI.Text("Filtering is built in: suggestions are matched against the typed text, so options only supplies the candidate list.")
                .font(.app(size: 12))
                .foregroundStyle(.textTertiary)
            AutoCompleteAPIs()
        }
    }
}

private struct AutoCompleteDemo: View {
    @State private var value = ""

    private static let models: [AutoCompleteOption] = [
        "claude-fable-5", "claude-opus-4-8", "claude-sonnet-5",
        "claude-haiku-4-5", "gpt-5.2", "gemini-3-pro",
    ]

    var body: some View {
        VStack(spacing: 16) {
            AutoComplete(
                value: $value,
                options: Self.models,
                placeholder: "Search a model...",
                allowClear: true,
                emptyText: "No matching model"
            )
            AutoComplete(
                options: [
                    AutoCompleteOption("prod", label: "Production"),
                    AutoCompleteOption("staging", label: "Staging"),
                    AutoCompleteOption("legacy", label: "Legacy (read-only)", disabled: true),
                ],
                placeholder: "Object options",
                variant: .filled
            )
        }
        .frame(maxWidth: 480)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct AutoCompleteAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            APITable(rows: [
                .init(property: "options", description: "Suggestion list", type: "[AutoCompleteOption]", defaultValue: "[]"),
                .init(property: "value", description: "Controlled input value", type: "Binding<String>?", defaultValue: "-"),
                .init(property: "onChange", description: "Fires on typing or item pick", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onSearch", description: "Alias fired together with onChange", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "allowClear", description: "Show clear button", type: "Bool", defaultValue: "false"),
                .init(property: "emptyText", description: "Content when nothing matches", type: "String?", defaultValue: "-"),
                .init(property: "variant", description: "Input visual variant", type: "InputVariant?", defaultValue: "auto"),
                .init(property: "size", description: "Input size", type: "InputSize", defaultValue: ".middle"),
                .init(property: "shadow", description: "Apply lobe shadow style", type: "Bool", defaultValue: "false"),
                .init(property: "prefix / suffix", description: "Input slots", type: "InputSlot?", defaultValue: "-"),
                .init(property: "disabled", description: "Stops typing and the list", type: "Bool", defaultValue: "false"),
            ])
        }
    }
}
