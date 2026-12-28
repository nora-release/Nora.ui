import Hugeicons
import SwiftUI
import ThemeKit
import NoraUI

/// Input, laid out as LobeHub UI documents it: the field, the rest of its family, clearing,
/// Return and counting, then its parameters.
struct InputExample: View {
    @State private var variant = InputVariant.filled
    @State private var size = InputSize.middle
    @State private var shadow = false
    @State private var allowClear = true
    @State private var disabled = false
    @State private var otp = ""
    @State private var sent = "Nothing sent yet"

    var body: some View {
        ExamplePage(
            title: "Input",
            summary: "A text field with variants, sizes, a clear button and slots, plus the Password, Number, OTP and TextArea family."
        ) {
            ExampleBlock(
                title: "Default",
                code: InputCode.default(variant: variant, size: size, shadow: shadow, allowClear: allowClear, disabled: disabled)
            ) {
                ExampleControl(name: "variant", values: InputVariant.allCases, label: \.rawValue, value: $variant)
                ExampleControl(name: "size", values: InputSize.allCases, label: \.rawValue, value: $size)
                ExampleControl(name: "shadow", value: $shadow)
                ExampleControl(name: "allowClear", value: $allowClear)
                ExampleControl(name: "disabled", value: $disabled)
            } content: {
                Input(
                    defaultValue: "Nora",
                    placeholder: "Type something…",
                    variant: variant,
                    size: size,
                    shadow: shadow,
                    allowClear: allowClear,
                    disabled: disabled
                )
                .frame(width: 320)
                .padding(16)
            }
            ExampleBlock(title: "Variants, slots and sizes", code: InputCode.basic) {
                InputBasicDemos()
            }
            ExampleBlock(
                title: "Password, Number and OTP",
                note: "InputPassword, InputNumber and InputOTP share Input's frame, so variant, size and shadow behave the same way across the family.",
                code: InputCode.family
            ) {
                Flexbox(gap: 16, padding: 16) {
                    InputPassword(defaultValue: "secret-password", placeholder: "Password")
                    InputPassword(placeholder: "No toggle", visibilityToggle: false)
                    Flexbox(horizontal: true, gap: 16) {
                        InputNumber(defaultValue: 42, min: 0, max: 100, placeholder: "Number")
                            .flex(1)
                        InputNumber(defaultValue: 0.5, step: 0.1, controls: false)
                            .flex(1)
                    }
                    InputNumber(defaultValue: 10, step: 5, changeOnWheel: true, size: .small)
                        .frame(width: 140)
                    InputOTP(value: $otp, length: 6)
                    InputOTP(length: 4, mask: true, size: .small)
                }
                .frame(width: 420)
            }
            ExampleBlock(
                title: "Clear, Enter and counting",
                note: "allowClear shows a round clear button while the field has text and is pointed at or focused; onClear is told after it is emptied, and focus stays in the field. onPressEnter is told on Return, but not while an input method is composing, so confirming a Chinese or Japanese candidate never submits. InputNumber rounds to precision and holds units in prefix and suffix. TextArea's showCount counts characters, an emoji as one, against maxLength.",
                code: InputCode.behaviour
            ) {
                Flexbox(gap: 16, padding: 16) {
                    Input(placeholder: "Press Return to send", label: "Message", allowClear: true) { _ in } onPressEnter: {
                        sent = "Sent at \(Date.now.formatted(date: .omitted, time: .standard))"
                    }
                    SwiftUI.Text(sent).font(.app(size: 12)).foregroundStyle(.textTertiary)
                    InputNumber(defaultValue: 1299.5, precision: 2, prefix: "$", suffix: "USD")
                        .frame(width: 200)
                    TextArea(placeholder: "TextArea with autoSize", autoSize: .rows(min: 2, max: 6))
                    TextArea(defaultValue: "Hello 👋", placeholder: "Resizable TextArea", resize: true, allowClear: true, showCount: true, maxLength: 120)
                }
                .frame(width: 420)
            }
            InputAPIs()
        }
    }
}

private struct InputBasicDemos: View {
    var body: some View {
        Flexbox(gap: 16, padding: 16) {
            Input(placeholder: "Outlined (default in light mode)", variant: .outlined)
            Input(placeholder: "Filled", variant: .filled)
            Input(placeholder: "Borderless", variant: .borderless)
            Input(placeholder: "With shadow", shadow: true)
            Input(placeholder: "Search something…", prefix: .icon(.search01), suffix: "⌘K")
            Input(placeholder: "Disabled", disabled: true)
            Flexbox(horizontal: true, gap: 16) {
                Input(placeholder: "Small", size: .small)
                    .flex(1)
                Input(placeholder: "Middle", size: .middle)
                    .flex(1)
                Input(placeholder: "Large", size: .large)
                    .flex(1)
            }
        }
        .frame(width: 480)
    }
}

/// Input's parameters, as LobeHub UI's documentation lists them.
private struct InputAPIs: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            SwiftUI.Text("APIs").font(.app(size: 18, weight: .bold)).foregroundStyle(.textPrimary)
            section("Input", note: "value is bound when given, else kept from defaultValue.") { APITable(rows: Self.input) }
            section("InputPassword", note: "Takes Input's parameters.") { APITable(rows: Self.password) }
            section("InputNumber", note: "Also takes variant, size, shadow, disabled, prefix, suffix, placeholder and onPressEnter.") { APITable(rows: Self.number) }
            section("InputOTP", note: "Also takes variant, size, shadow and disabled.") { APITable(rows: Self.otp) }
            section("TextArea", note: "Also takes value, defaultValue, placeholder, label, allowClear, disabled, readOnly and the callbacks.") { APITable(rows: Self.textArea) }
        }
    }

    private func section(_ title: String, note: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SwiftUI.Text(title).font(.app(size: 14, weight: .semibold)).foregroundStyle(.textPrimary)
            SwiftUI.Text(note).font(.app(size: 12)).foregroundStyle(.textTertiary)
            content()
        }
    }

    static let input: [APITable.Row] = [
        .init(property: "variant", description: "Visual variant", type: "filled | outlined | borderless", defaultValue: "dark: filled, light: outlined"),
        .init(property: "size", description: "Control height: 24, 32 or 40 pt", type: "small | middle | large", defaultValue: "middle"),
        .init(property: "shadow", description: "A soft shadow under the field", type: "Bool", defaultValue: "false"),
        .init(property: "prefix", description: "Before the text: an icon, a text or a view", type: "InputSlot?", defaultValue: "-"),
        .init(property: "suffix", description: "After the text: an icon, a text or a view", type: "InputSlot?", defaultValue: "-"),
        .init(property: "label", description: "A label above that names the field", type: "String?", defaultValue: "-"),
        .init(property: "allowClear", description: "A round clear button while there is text", type: "Bool", defaultValue: "false"),
        .init(property: "autoFocus", description: "Takes the keyboard as it comes up", type: "Bool", defaultValue: "false"),
        .init(property: "value", description: "The text, bound", type: "Binding<String>?", defaultValue: "-"),
        .init(property: "defaultValue", description: "The first text when value is not bound", type: "String", defaultValue: "\"\""),
        .init(property: "placeholder", description: "Shown while the field is empty", type: "String?", defaultValue: "-"),
        .init(property: "disabled", description: "Greyed and not editable", type: "Bool", defaultValue: "false"),
        .init(property: "readOnly", description: "Shown but not editable", type: "Bool", defaultValue: "false"),
        .init(property: "onChange", description: "Told each new text", type: "((String) -> Void)?", defaultValue: "-"),
        .init(property: "onClear", description: "Told after the clear button empties the field", type: "(() -> Void)?", defaultValue: "-"),
        .init(property: "onPressEnter", description: "Told on Return, never while an input method composes", type: "(() -> Void)?", defaultValue: "-"),
        .init(property: "onFocus / onBlur", description: "Told as the field is entered and left", type: "(() -> Void)?", defaultValue: "-"),
    ]

    static let password: [APITable.Row] = [
        .init(property: "visibilityToggle", description: "The eye button", type: "Bool", defaultValue: "true"),
        .init(property: "visibilityToggleLabels", description: "The eye button's tooltip and accessibility label", type: "InputPasswordVisibilityToggleLabels", defaultValue: "Show password / Hide password"),
    ]

    static let number: [APITable.Row] = [
        .init(property: "value", description: "The number, bound; nil while empty", type: "Binding<Double?>?", defaultValue: "-"),
        .init(property: "defaultValue", description: "The first number when value is not bound", type: "Double?", defaultValue: "-"),
        .init(property: "onChange", description: "Told each number committed", type: "((Double?) -> Void)?", defaultValue: "-"),
        .init(property: "min / max", description: "Bounds a number is kept within", type: "Double?", defaultValue: "-"),
        .init(property: "step", description: "What the buttons, arrow keys and wheel add", type: "Double", defaultValue: "1"),
        .init(property: "precision", description: "Fraction digits the number is rounded and shown to", type: "Int?", defaultValue: "-"),
        .init(property: "controls", description: "The up and down buttons", type: "Bool", defaultValue: "true"),
        .init(property: "changeOnWheel", description: "The scroll wheel steps the focused field under the pointer", type: "Bool", defaultValue: "false"),
    ]

    static let otp: [APITable.Row] = [
        .init(property: "length", description: "Number of cells", type: "Int", defaultValue: "6"),
        .init(property: "value / defaultValue", description: "The code, bound or first", type: "Binding<String>? / String", defaultValue: "-"),
        .init(property: "mask", description: "Dots in place of the characters", type: "Bool", defaultValue: "false"),
        .init(property: "onChange", description: "Told each new code", type: "((String) -> Void)?", defaultValue: "-"),
        .init(property: "onComplete", description: "Told once every cell is filled", type: "((String) -> Void)?", defaultValue: "-"),
    ]

    static let textArea: [APITable.Row] = [
        .init(property: "autoFocus", description: "Take the keyboard as it appears", type: "Bool", defaultValue: "false"),
        .init(property: "autoSize", description: "Grow with the text, optionally between rows", type: "TextAreaAutoSize", defaultValue: "false"),
        .init(property: "submitsOnReturn", description: "Return only tells onPressEnter; Shift-Return starts a new line", type: "Bool", defaultValue: "false"),
        .init(property: "resize", description: "A grip to drag it taller", type: "Bool", defaultValue: "false"),
        .init(property: "variant", description: "Visual variant", type: "filled | outlined | borderless", defaultValue: "dark: filled, light: outlined"),
        .init(property: "shadow", description: "A soft shadow under the field", type: "Bool", defaultValue: "false"),
        .init(property: "showCount", description: "The character count, against maxLength when set", type: "Bool", defaultValue: "false"),
        .init(property: "maxLength", description: "The most characters it takes", type: "Int?", defaultValue: "-"),
    ]
}
