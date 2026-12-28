import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's AutoComplete (MIT, see LICENSE): an input that suggests
// from its own list, filtered by what is typed. Its class names and styles props belong to the web.

/// A text field with suggestions. Clicking it or typing opens the list of options that hold the
/// typed text; the arrow keys move through them, Return or a click puts one in the field, Escape
/// closes the list.
public struct AutoComplete: View {
    let value: Binding<String>?
    let options: [AutoCompleteOption]
    let placeholder: String?
    let prefix: InputSlot?
    let suffix: InputSlot?
    let variant: InputVariant?
    let size: InputSize
    let shadow: Bool
    let allowClear: Bool
    let disabled: Bool
    let emptyText: String?
    let onChange: ((String) -> Void)?
    let onSearch: ((String) -> Void)?

    @State private var own = ""
    @State private var model = AutoCompleteModel()
    @State private var popup = AutoCompletePopupWindow()
    @State private var open = false
    @State private var clearHovered = false
    @FocusState private var focused: Bool

    /// - Parameters:
    ///   - value: The field's text, when you keep it.
    ///   - options: The suggestions; a string literal is a value of its own.
    ///   - placeholder: What the empty field says.
    ///   - prefix: What sits before the text.
    ///   - suffix: What sits after the text.
    ///   - variant: Filled, outlined or borderless; by default filled in dark and outlined in light.
    ///   - size: Small, middle or large.
    ///   - shadow: Lifts the field with a shadow.
    ///   - allowClear: Shows a button that empties the field while it has text.
    ///   - disabled: Stops typing and the list.
    ///   - emptyText: What the list says when nothing matches; without it the list closes.
    ///   - onChange: Called with the text as it is typed or picked.
    ///   - onSearch: Called with onChange, by the name antd gives it.
    public init(
        value: Binding<String>? = nil,
        options: [AutoCompleteOption] = [],
        placeholder: String? = nil,
        prefix: InputSlot? = nil,
        suffix: InputSlot? = nil,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        shadow: Bool = false,
        allowClear: Bool = false,
        disabled: Bool = false,
        emptyText: String? = nil,
        onChange: ((String) -> Void)? = nil,
        onSearch: ((String) -> Void)? = nil
    ) {
        self.value = value
        self.options = options
        self.placeholder = placeholder
        self.prefix = prefix
        self.suffix = suffix
        self.variant = variant
        self.size = size
        self.shadow = shadow
        self.allowClear = allowClear
        self.disabled = disabled
        self.emptyText = emptyText
        self.onChange = onChange
        self.onSearch = onSearch
    }

    public var body: some View {
        HStack(spacing: 8) {
            if let prefix { InputSlotView(slot: prefix, size: size) }
            TextField("", text: text, prompt: inputPrompt(placeholder))
                .textFieldStyle(.plain)
                .labelsHidden()
                .focused($focused)
                .frame(maxWidth: .infinity)
                .accessibilityLabel(placeholder ?? "")
            if allowClear, !disabled, !text.wrappedValue.isEmpty { clearButton }
            if let suffix { InputSlotView(slot: suffix, size: size) }
        }
        .inputShell(variant: variant, size: size, shadow: shadow, focused: focused)
        .background(SelectAnchor { view in popup.anchor = view })
        .disabled(disabled)
        .formFocus($focused)
        .onAppear(perform: configure)
        .onChange(of: options) { _, _ in configure() }
        .onChange(of: emptyText) { _, _ in configure() }
        .onChange(of: focused) { _, now in if !now { setOpen(false) } }
        .onDisappear {
            popup.stopWatchingClicks()
            popup.close()
        }
    }

    private var clearButton: some View {
        SwiftUI.Button {
            text.wrappedValue = ""
            focused = true
        } label: {
            Icon(.cancel01, size: 14, color: clearHovered ? .textPrimary : .textTertiary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { clearHovered = $0 }
        .accessibilityLabel("Clear")
    }

    private var text: Binding<String> {
        let current = value ?? $own
        return Binding(get: { current.wrappedValue }, set: { new in
            guard new != current.wrappedValue else { return }
            current.wrappedValue = new
            if value != nil { own = new }
            model.query = new
            model.highlighted = nil
            onChange?(new)
            onSearch?(new)
            if focused { setOpen(true) } else { sync() }
        })
    }

    private func configure() {
        model.options = options
        model.emptyText = emptyText
        model.query = text.wrappedValue
        model.pick = { option in
            text.wrappedValue = option.value
            setOpen(false)
        }
        popup.onClose = { open = false }
        popup.watchClicks {
            guard !disabled else { return }
            focused = true
            setOpen(true)
        }
        sync()
    }

    private func setOpen(_ now: Bool) {
        open = now
        if !now { model.highlighted = nil }
        sync()
    }

    private func sync() {
        if open, !disabled, model.hasContent {
            popup.show(model)
        } else if popup.isShown {
            popup.close()
        }
    }
}
