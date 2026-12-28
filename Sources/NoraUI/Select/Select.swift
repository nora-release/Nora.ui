import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Select (MIT, see LICENSE): its props, variants, sizes and
// measures, drawn in the theme's colours.

/// A trigger showing the chosen value, and a popup of options to choose from.
///
/// One value, or several with `mode` (`.tags` also takes values typed in). Controlled when given
/// `value`; otherwise it keeps its own, starting at `defaultValue`.
public struct Select<Value: Hashable & Sendable>: View {
    struct Config {
        var options: SelectOptions<Value>
        var placeholder: String?
        var label: String?
        var prefix: Hugeicon?
        var suffixIcon: Hugeicon?
        var size: SelectSize
        var variant: SelectVariant?
        var behaviorVariant: SelectBehaviorVariant
        var selectedIndicatorVariant: SelectIndicatorVariant
        var allowClear: Bool
        var showSearch: Bool
        var filterOption: SelectFilterOption<Value>
        var onSearch: ((String) -> Void)?
        var onSelect: ((Value) -> Void)?
        var loading: Bool
        var disabled: Bool
        var readOnly: Bool
        var shadow: Bool
        var popupMatchSelectWidth: SelectPopupWidth
        var listHeight: CGFloat
        var open: Bool?
        var defaultOpen: Bool
        var onOpenChange: ((Bool) -> Void)?
        var labelRender: ((SelectOption<Value>) -> AnyView)?
        var optionRender: ((SelectOption<Value>, SelectOptionRenderInfo) -> AnyView)?
    }

    enum Selection {
        case single(Binding<Value?>?, onChange: ((Value?) -> Void)?)
        case multiple(Binding<[Value]>?, mode: SelectMode, tokenSeparators: [String], onChange: (([Value]) -> Void)?)
    }

    let config: Config
    let selection: Selection

    @State var model = SelectModel<Value>()
    @State var popup = SelectPopupWindow<Value>()
    @State var uncontrolled: [Value]
    @State var isHovered = false
    @FocusState var tagFieldFocused: Bool
    @Environment(\.formLink) var formLink
    @Environment(\.formFieldLabel) var fieldLabel
    @Environment(\.isEnabled) var isEnabled
    @Environment(\.colorScheme) var colorScheme

    /// One value.
    public init(
        options: SelectOptions<Value> = [],
        value: Binding<Value?>? = nil,
        defaultValue: Value? = nil,
        onChange: ((Value?) -> Void)? = nil,
        onSelect: ((Value) -> Void)? = nil,
        placeholder: String? = nil,
        label: String? = nil,
        prefix: Hugeicon? = nil,
        suffixIcon: Hugeicon? = nil,
        size: SelectSize = .middle,
        variant: SelectVariant? = nil,
        behaviorVariant: SelectBehaviorVariant = .default,
        selectedIndicatorVariant: SelectIndicatorVariant = .check,
        allowClear: Bool = false,
        showSearch: Bool = false,
        filterOption: SelectFilterOption<Value> = .on,
        onSearch: ((String) -> Void)? = nil,
        loading: Bool = false,
        disabled: Bool = false,
        readOnly: Bool = false,
        shadow: Bool = false,
        popupMatchSelectWidth: SelectPopupWidth = .matchSelect,
        listHeight: CGFloat = 512,
        open: Bool? = nil,
        defaultOpen: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        labelRender: ((SelectOption<Value>) -> AnyView)? = nil,
        optionRender: ((SelectOption<Value>, SelectOptionRenderInfo) -> AnyView)? = nil
    ) {
        config = Config(
            options: options, placeholder: placeholder, label: label, prefix: prefix, suffixIcon: suffixIcon,
            size: size, variant: variant, behaviorVariant: behaviorVariant,
            selectedIndicatorVariant: selectedIndicatorVariant, allowClear: allowClear, showSearch: showSearch,
            filterOption: filterOption, onSearch: onSearch, onSelect: onSelect, loading: loading,
            disabled: disabled, readOnly: readOnly, shadow: shadow, popupMatchSelectWidth: popupMatchSelectWidth,
            listHeight: listHeight, open: open, defaultOpen: defaultOpen, onOpenChange: onOpenChange,
            labelRender: labelRender, optionRender: optionRender
        )
        selection = .single(value, onChange: onChange)
        _uncontrolled = State(initialValue: defaultValue.map { [$0] } ?? [])
    }

    /// One value of yours, which is always one of the options.
    public init(
        options: SelectOptions<Value>,
        selection: Binding<Value>,
        placeholder: String? = nil,
        prefix: Hugeicon? = nil,
        size: SelectSize = .middle,
        variant: SelectVariant? = nil,
        showSearch: Bool = false,
        loading: Bool = false,
        disabled: Bool = false,
        popupMatchSelectWidth: SelectPopupWidth = .matchSelect,
        labelRender: ((SelectOption<Value>) -> AnyView)? = nil
    ) {
        self.init(
            options: options, value: Binding { selection.wrappedValue } set: { if let new = $0 { selection.wrappedValue = new } },
            placeholder: placeholder, prefix: prefix, size: size, variant: variant, showSearch: showSearch,
            loading: loading, disabled: disabled, popupMatchSelectWidth: popupMatchSelectWidth, labelRender: labelRender
        )
    }

    /// Several values. In `.tags` mode text typed into the trigger becomes a value too, when
    /// `Value` is `String`; `tokenSeparators` end one tag and start the next as they are typed.
    public init(
        options: SelectOptions<Value> = [],
        mode: SelectMode,
        value: Binding<[Value]>? = nil,
        defaultValue: [Value] = [],
        onChange: (([Value]) -> Void)? = nil,
        onSelect: ((Value) -> Void)? = nil,
        tokenSeparators: [String] = [],
        placeholder: String? = nil,
        label: String? = nil,
        prefix: Hugeicon? = nil,
        suffixIcon: Hugeicon? = nil,
        size: SelectSize = .middle,
        variant: SelectVariant? = nil,
        behaviorVariant: SelectBehaviorVariant = .default,
        selectedIndicatorVariant: SelectIndicatorVariant = .check,
        allowClear: Bool = false,
        showSearch: Bool = false,
        filterOption: SelectFilterOption<Value> = .on,
        onSearch: ((String) -> Void)? = nil,
        loading: Bool = false,
        disabled: Bool = false,
        readOnly: Bool = false,
        shadow: Bool = false,
        popupMatchSelectWidth: SelectPopupWidth = .matchSelect,
        listHeight: CGFloat = 512,
        open: Bool? = nil,
        defaultOpen: Bool = false,
        onOpenChange: ((Bool) -> Void)? = nil,
        labelRender: ((SelectOption<Value>) -> AnyView)? = nil,
        optionRender: ((SelectOption<Value>, SelectOptionRenderInfo) -> AnyView)? = nil
    ) {
        config = Config(
            options: options, placeholder: placeholder, label: label, prefix: prefix, suffixIcon: suffixIcon,
            size: size, variant: variant, behaviorVariant: behaviorVariant,
            selectedIndicatorVariant: selectedIndicatorVariant, allowClear: allowClear, showSearch: showSearch,
            filterOption: filterOption, onSearch: onSearch, onSelect: onSelect, loading: loading,
            disabled: disabled, readOnly: readOnly, shadow: shadow, popupMatchSelectWidth: popupMatchSelectWidth,
            listHeight: listHeight, open: open, defaultOpen: defaultOpen, onOpenChange: onOpenChange,
            labelRender: labelRender, optionRender: optionRender
        )
        selection = .multiple(value, mode: mode, tokenSeparators: tokenSeparators, onChange: onChange)
        _uncontrolled = State(initialValue: defaultValue)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let label = config.label {
                SwiftUI.Text(label)
                    .font(.app(size: 12, weight: .medium))
                    .foregroundStyle(.textSecondary)
            }
            trigger
        }
        .onChange(of: values) { _, values in model.selected = values }
        .onAppear { formLink?.tracksFocus = true }
        .tellsPopupIsOpen(model.isOpen)
        .onChange(of: model.isOpen) { _, open in if !open { formLink?.blurred() } }
        .onChange(of: config.open) { _, open in
            guard let open else { return }
            open ? show() : popup.close()
        }
        .onAppear {
            guard config.open == true || (config.open == nil && config.defaultOpen) else { return }
            DispatchQueue.main.async { show() }
        }
        .onDisappear { popup.close() }
    }
}
