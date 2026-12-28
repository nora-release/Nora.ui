import SwiftUI
import ThemeKit

/// Select's parameters, as LobeHub UI's documentation lists them.
struct SelectAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Select") { APITable(rows: Self.select) }
            section("SelectOption") { APITable(rows: Self.option) }
            section("SelectOptionGroup") { APITable(rows: Self.group) }
        }
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            content()
        }
    }

    static let select: [APITable.Row] = [
        .init(property: "options", description: "Options and groups of options", type: "SelectOptions<Value>", defaultValue: "[]"),
        .init(property: "mode", description: "Several values; tags also takes typed ones", type: ".multiple | .tags", defaultValue: "-"),
        .init(property: "value", description: "The chosen value, when the caller keeps it", type: "Binding<Value?> | Binding<[Value]>", defaultValue: "-"),
        .init(property: "defaultValue", description: "The value chosen first, when Select keeps its own", type: "Value? | [Value]", defaultValue: "-"),
        .init(property: "onChange", description: "Called with the new value", type: "(Value?) -> Void | ([Value]) -> Void", defaultValue: "-"),
        .init(property: "onSelect", description: "Called with each value chosen", type: "(Value) -> Void", defaultValue: "-"),
        .init(property: "placeholder", description: "Shown while nothing is chosen", type: "String?", defaultValue: "-"),
        .init(property: "label", description: "A label above the trigger", type: "String?", defaultValue: "-"),
        .init(property: "prefix", description: "An icon before the value", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "suffixIcon", description: "The icon in place of the chevron", type: "Hugeicon?", defaultValue: "-"),
        .init(property: "size", description: "The trigger's height, padding and text size", type: ".small | .middle | .large", defaultValue: ".middle"),
        .init(property: "variant", description: "Trigger look; filled in dark mode, outlined in light", type: ".borderless | .filled | .outlined", defaultValue: "-"),
        .init(property: "behaviorVariant", description: "Open under the trigger, or with the selected option over it", type: ".default | .itemAligned", defaultValue: ".default"),
        .init(property: "selectedIndicatorVariant", description: "How selected options are marked", type: ".check | .bold", defaultValue: ".check"),
        .init(property: "allowClear", description: "Show a clear button under the pointer", type: "Bool", defaultValue: "false"),
        .init(property: "showSearch", description: "Search the options", type: "Bool", defaultValue: "false"),
        .init(property: "filterOption", description: "Filter options as the search is typed: true, false, or a function", type: "SelectFilterOption<Value>", defaultValue: "true"),
        .init(property: "onSearch", description: "Called with the search text as it is typed", type: "(String) -> Void", defaultValue: "-"),
        .init(property: "tokenSeparators", description: "Text that ends a typed tag", type: "[String]", defaultValue: "[]"),
        .init(property: "loading", description: "Show a loader in place of the chevron", type: "Bool", defaultValue: "false"),
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "readOnly", description: "Show the value without letting it change", type: "Bool", defaultValue: "false"),
        .init(property: "shadow", description: "A shadow under the trigger", type: "Bool", defaultValue: "false"),
        .init(property: "popupMatchSelectWidth", description: "Popup width: the trigger's, the options', or points", type: "true | false | CGFloat", defaultValue: "true"),
        .init(property: "listHeight", description: "The popup's tallest height", type: "CGFloat", defaultValue: "512"),
        .init(property: "open", description: "Keep the popup open or closed", type: "Bool?", defaultValue: "-"),
        .init(property: "defaultOpen", description: "Open the popup as it first shows", type: "Bool", defaultValue: "false"),
        .init(property: "onOpenChange", description: "Called as the popup opens and closes", type: "(Bool) -> Void", defaultValue: "-"),
        .init(property: "labelRender", description: "Draw the chosen value in the trigger", type: "(SelectOption) -> AnyView", defaultValue: "-"),
        .init(property: "optionRender", description: "Draw an option in the popup", type: "(SelectOption, info) -> AnyView", defaultValue: "-"),
    ]

    static let option: [APITable.Row] = [
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "label", description: "Display text of option, or a view", type: "String | @ViewBuilder", defaultValue: "-"),
        .init(property: "title", description: "Text shown and searched for an option drawn with a view", type: "String?", defaultValue: "-"),
        .init(property: "value", description: "Value of option", type: "Value", defaultValue: "-"),
    ]

    static let group: [APITable.Row] = [
        .init(property: "disabled", description: "Whether disabled", type: "Bool", defaultValue: "false"),
        .init(property: "label", description: "Display text of group", type: "String", defaultValue: "-"),
        .init(property: "options", description: "Options in this group", type: "[SelectOption]", defaultValue: "-"),
    ]
}
