import Hugeicons
import SwiftUI
import ThemeKit

/// A single-line text field, as LobeHub UI's Input: a variant, a size and an optional shadow,
/// a prefix and a suffix, a clear button, and a label above. `value` is bound when given, else
/// kept here from `defaultValue`; `onPressEnter` is told on Return, never while an input method
/// is still composing, `onFocus` when the field is entered and `onBlur` when it is left.
public struct Input: View {
    private let value: Binding<String>?
    private let placeholder: String?
    private let label: String?
    private let prefix: InputSlot?
    private let suffix: InputSlot?
    private let variant: InputVariant?
    private let size: InputSize
    private let shadow: Bool
    private let allowClear: Bool
    private let disabled: Bool
    private let readOnly: Bool
    private let secure: Bool
    private let onChange: ((String) -> Void)?
    private let onClear: (() -> Void)?
    private let onPressEnter: (() -> Void)?
    private let onFocus: (() -> Void)?
    private let onBlur: (() -> Void)?
    private let focusRequest: Int
    private let autoFocus: Bool

    @State private var own: String
    @FocusState private var focused: Bool
    @State private var isHovered = false
    @Environment(\.formFieldLabel) private var fieldLabel

    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "",
        placeholder: String? = nil,
        label: String? = nil,
        prefix: InputSlot? = nil,
        suffix: InputSlot? = nil,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        shadow: Bool = false,
        allowClear: Bool = false,
        autoFocus: Bool = false,
        disabled: Bool = false,
        readOnly: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onPressEnter: (() -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        self.init(
            value: value, defaultValue: defaultValue, placeholder: placeholder, label: label, prefix: prefix,
            suffix: suffix, variant: variant, size: size, shadow: shadow, allowClear: allowClear,
            disabled: disabled, readOnly: readOnly, secure: false,
            onChange: onChange, onClear: onClear, onPressEnter: onPressEnter, onFocus: onFocus, onBlur: onBlur,
            autoFocus: autoFocus
        )
    }

    /// - Parameter focusRequest: Focuses the field each time it changes.
    init(
        value: Binding<String>?, defaultValue: String, placeholder: String?, label: String?, prefix: InputSlot?,
        suffix: InputSlot?, variant: InputVariant?, size: InputSize, shadow: Bool, allowClear: Bool,
        disabled: Bool, readOnly: Bool, secure: Bool,
        onChange: ((String) -> Void)?, onClear: (() -> Void)?, onPressEnter: (() -> Void)?,
        onFocus: (() -> Void)? = nil, onBlur: (() -> Void)? = nil, focusRequest: Int = 0, autoFocus: Bool = false
    ) {
        self.value = value
        self.placeholder = placeholder
        self.label = label
        self.prefix = prefix
        self.suffix = suffix
        self.variant = variant
        self.size = size
        self.shadow = shadow
        self.allowClear = allowClear
        self.disabled = disabled
        self.readOnly = readOnly
        self.secure = secure
        self.onChange = onChange
        self.onClear = onClear
        self.onPressEnter = onPressEnter
        self.onFocus = onFocus
        self.onBlur = onBlur
        self.focusRequest = focusRequest
        self.autoFocus = autoFocus
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        InputField(label: label) {
            HStack(spacing: 8) {
                if let prefix { InputSlotView(slot: prefix, size: size) }
                field
                if showsClear { InputClearButton(action: clear) }
                if let suffix { InputSlotView(slot: suffix, size: size) }
            }
            .inputShell(variant: variant, size: size, shadow: shadow, focused: focused)
            .onHover { isHovered = $0 }
            .onTapGesture { focused = true }
            .disabled(disabled)
            .formFocus($focused)
            .onChange(of: focused) { _, now in now ? onFocus?() : onBlur?() }
            .onChange(of: focusRequest) { _, _ in focused = true }
            .onAppear {
                // Once its window is there to give it the keyboard.
                if autoFocus { DispatchQueue.main.async { focused = true } }
            }
        }
    }

    @ViewBuilder private var field: some View {
        Group {
            if secure {
                SecureField("", text: text, prompt: inputPrompt(placeholder))
            } else {
                TextField("", text: text, prompt: inputPrompt(placeholder))
            }
        }
        .textFieldStyle(.plain)
        .labelsHidden()
        .focused($focused)
        .disabled(readOnly)
        .onSubmit { onPressEnter?() }
        .frame(maxWidth: .infinity)
        .accessibilityLabel(label ?? fieldLabel ?? placeholder ?? "")
    }

    private var text: Binding<String> {
        let current = value ?? $own
        return Binding(get: { current.wrappedValue }, set: { new in
            // A text field also writes what it already shows, as it is entered and left.
            guard new != current.wrappedValue else { return }
            current.wrappedValue = new
            if value != nil { own = new }
            onChange?(new)
        })
    }

    private var showsClear: Bool {
        allowClear && !disabled && !readOnly && !text.wrappedValue.isEmpty && (isHovered || focused)
    }

    private func clear() {
        text.wrappedValue = ""
        onClear?()
        focused = true
    }
}

