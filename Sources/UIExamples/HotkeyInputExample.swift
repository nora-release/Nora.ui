import SwiftUI
import ThemeKit
import NoraUI

/// HotkeyInput, laid out as LobeHub UI documents it: the demo with its controls, then the
/// parameters, what it does and how keys are written.
struct HotkeyInputExample: View {
    @State private var shortcut = "alt+k"
    @State private var allowClear = false
    @State private var allowReset = true
    @State private var disabled = false
    @State private var placeholder = "Press keys to record shortcut"
    @State private var resetValue = "alt+k"
    @State private var shadow = false
    @State private var variant = InputVariant.filled

    var body: some View {
        ExamplePage(title: "HotkeyInput", summary: "A field for capturing keyboard shortcuts: record a combination by pressing its keys, with visual feedback and validation.") {
            ExampleBlock(
                title: "Default",
                note: "Click the field and press a shortcut. ⌘M is taken here, so it is refused.",
                code: HotkeyInputCode.basic(
                    allowClear: allowClear, allowReset: allowReset, disabled: disabled, placeholder: placeholder,
                    resetValue: resetValue, shadow: shadow, variant: variant
                )
            ) {
                ExampleControl(name: "allowClear", value: $allowClear)
                ExampleControl(name: "allowReset", value: $allowReset)
                ExampleControl(name: "disabled", value: $disabled)
                ExampleTextControl(name: "placeholder", value: $placeholder)
                ExampleTextControl(name: "resetValue", value: $resetValue)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "variant", values: InputVariant.allCases, value: $variant)
            } content: {
                VStack(alignment: .leading, spacing: 16) {
                    HotkeyInput(
                        value: $shortcut, resetValue: resetValue, placeholder: placeholder, hotkeyConflicts: ["mod+m"],
                        allowClear: allowClear, allowReset: allowReset, disabled: disabled, shadow: shadow, variant: variant
                    )
                    ExampleCode("value: \"\(shortcut)\"")
                }
            }
            HotkeyInputAPIs()
        }
    }
}

private struct HotkeyInputAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            heading("HotkeyInput")
            APITable(rows: [
                .init(property: "value", description: "The shortcut (controlled); empty is none", type: "Binding<String>", defaultValue: "-"),
                .init(property: "defaultValue", description: "Initial shortcut (uncontrolled)", type: "String", defaultValue: "\"\""),
                .init(property: "resetValue", description: "What the reset button puts back", type: "String", defaultValue: "\"\""),
                .init(property: "placeholder", description: "Shown while there is no shortcut, or none pressed yet", type: "String", defaultValue: "\"Press keys…\""),
                .init(property: "hotkeyConflicts", description: "Shortcuts already taken, which are refused", type: "[String]", defaultValue: "[]"),
                .init(property: "allowClear", description: "A button that empties the field", type: "Bool", defaultValue: "false"),
                .init(property: "allowReset", description: "A button that puts resetValue back, shown while the value differs", type: "Bool", defaultValue: "true"),
                .init(property: "disabled", description: "Greys the field out and stops it", type: "Bool", defaultValue: "false"),
                .init(property: "shadow", description: "A shadow under the field", type: "Bool", defaultValue: "false"),
                .init(property: "variant", description: "Filled, outlined or bare; nil is filled in dark, outlined in light", type: "InputVariant?", defaultValue: "-"),
                .init(property: "texts", description: "Words of your own: clear, conflicts, invalidCombination, reset", type: "HotkeyInputTexts", defaultValue: "-"),
                .init(property: "isApple", description: "Draws the Mac's key symbols; false names the keys as Windows does", type: "Bool", defaultValue: "true"),
                .init(property: "onChange", description: "Called with a new shortcut", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onClear", description: "Called with the shortcut that was cleared", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "onReset", description: "Called with the shortcut there was, and the one put back", type: "(String, String) -> Void", defaultValue: "-"),
                .init(property: "onConflict", description: "Called with a shortcut refused because it is taken", type: "(String) -> Void", defaultValue: "-"),
                .init(property: "refuse", description: "Says what is wrong with a new shortcut, such as one the system keeps, or nil", type: "(String) -> String?", defaultValue: "-"),
                .init(property: "onFocus", description: "Called as recording starts", type: "() -> Void", defaultValue: "-"),
                .init(property: "onBlur", description: "Called as it ends", type: "() -> Void", defaultValue: "-"),
            ])
            heading("Features")
            note("• Recording: press the keys and let go. The app's own menu shortcuts are recorded, not run, while the field listens.")
            note("• Validation: a shortcut needs a modifier and one other key.")
            note("• Conflicts: one that is already taken is refused, and said so.")
            note("• Reset: puts the default shortcut back.")
            note("• Escape or a click elsewhere leaves the shortcut as it was; Tab goes on to the next field. Space or Return starts a recording from the keyboard.")
            heading("Key Format")
            note("Values are written as Hotkey's are, keys separated by +, modifiers first: \"mod+shift+a\". Command is mod.")
        }
    }

    private func heading(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 15, weight: .semibold)).foregroundStyle(.textPrimary).padding(.top, 8)
    }

    private func note(_ text: String) -> some View {
        SwiftUI.Text(text).font(.app(size: 12)).foregroundStyle(.textTertiary).fixedSize(horizontal: false, vertical: true)
    }
}
