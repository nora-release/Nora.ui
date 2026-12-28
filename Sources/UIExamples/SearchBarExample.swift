import SwiftUI
import ThemeKit
import NoraUI

/// SearchBar, laid out as LobeHub UI documents it: the demo with its controls, then the parameters.
struct SearchBarExample: View {
    @State private var keywords = ""
    @State private var searched = ""
    @State private var enableShortKey = true
    @State private var loading = false
    @State private var placeholder = "Type keywords..."
    @State private var shadow = false
    @State private var shortKey = "f"
    @State private var spotlight = false
    @State private var variant = InputVariant.filled

    var body: some View {
        ExamplePage(title: "SearchBar", summary: "An input field with a search icon and a clear button, to search for items or content, which a shortcut goes to.") {
            ExampleBlock(
                title: "Default",
                note: "Press the shortcut to go to the field, and Return to search.",
                code: SearchBarCode.basic(
                    enableShortKey: enableShortKey, loading: loading, placeholder: placeholder, shadow: shadow,
                    shortKey: shortKey, spotlight: spotlight, variant: variant
                )
            ) {
                ExampleControl(name: "enableShortKey", value: $enableShortKey)
                ExampleControl(name: "loading", value: $loading)
                ExampleTextControl(name: "placeholder", value: $placeholder)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleTextControl(name: "shortKey", value: $shortKey)
                ExampleControl(name: "spotlight", value: $spotlight)
                ExampleControl(name: "variant", values: InputVariant.allCases, value: $variant)
            } content: {
                VStack(alignment: .leading, spacing: 16) {
                    SearchBar(
                        value: $keywords, placeholder: placeholder, shortKey: shortKey, enableShortKey: enableShortKey,
                        spotlight: spotlight, loading: loading, variant: variant, shadow: shadow, onSearch: { searched = $0 }
                    )
                    ExampleCode("searched: \"\(searched)\"")
                }
            }
            SearchBarAPIs()
        }
    }
}

private struct SearchBarAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            SwiftUI.Text("SearchBar").font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
            APITable(rows: [
                .init(property: "value", description: "The text (controlled)", type: "Binding<String>?", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial text (uncontrolled)", type: "String", defaultValue: "\"\""),
                .init(property: "placeholder", description: "Shown while it is empty", type: "String", defaultValue: "\"Type keywords...\""),
                .init(property: "shortKey", description: "The shortcut that goes to it; a key alone goes with Command", type: "String", defaultValue: "\"mod+k\""),
                .init(property: "enableShortKey", description: "Listens for the shortcut in its window, and shows it while empty and not in use", type: "Bool", defaultValue: "false"),
                .init(property: "spotlight", description: "Lights it under the pointer", type: "Bool", defaultValue: "false"),
                .init(property: "loading", description: "Turns the icon into a spinner", type: "Bool", defaultValue: "false"),
                .init(property: "variant", description: "Filled, outlined or bare; nil is filled in dark, outlined in light", type: "InputVariant?", defaultValue: "-"),
                .init(property: "size", description: "The field's height", type: "InputSize", defaultValue: ".middle"),
                .init(property: "shadow", description: "A shadow under the field", type: "Bool", defaultValue: "false"),
                .init(property: "allowClear", description: "A button that empties the field", type: "Bool", defaultValue: "true"),
                .init(property: "autoFocus", description: "Takes the keyboard as it comes up", type: "Bool", defaultValue: "false"),
                .init(property: "focusRequest", description: "Takes the keyboard each time it changes", type: "Int", defaultValue: "0"),
                .init(property: "label", description: "Its name, above it", type: "String?", defaultValue: "-"),
                .init(property: "suffix", description: "At its end, in place of the shortcut", type: "InputSlot?", defaultValue: "-"),
                .init(property: "disabled / readOnly", description: "Greys it out; keeps its text as it is", type: "Bool", defaultValue: "false"),
                .init(property: "onChange", description: "Called with the text as it changes, also once it is cleared", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onSearch", description: "Called with the text on Return", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onClear", description: "Called once it is cleared", type: "() -> Void", defaultValue: "-"),
                .init(property: "onFocus / onBlur", description: "Called as it is entered and left", type: "() -> Void", defaultValue: "-"),
            ])
        }
    }
}
