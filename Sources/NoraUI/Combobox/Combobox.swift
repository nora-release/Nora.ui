import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Combobox (MIT, see LICENSE).

/// A searchable single choice for long lists, such as countries, cities or time zones. The trigger
/// shows the choice made and opens a search field over the choices; typing keeps those whose label,
/// value or keywords hold the text, the arrow keys move through them and Return picks one.
public struct Combobox: View {
    private let value: Binding<String?>?
    private let options: [ComboboxOption]
    private let placeholder: String
    private let label: String?
    private let texts: ComboboxTexts
    private let disabled: Bool
    private let open: Binding<Bool>?
    private let defaultOpen: Bool
    private let onChange: ((String, ComboboxOption) -> Void)?
    private let onOpenChange: ((Bool) -> Void)?

    @State private var own: String?
    @State private var model = ComboboxModel()
    @State private var presenter = PopupCardPresenter()
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formLink) private var formLink

    /// - Parameters:
    ///   - value: The choice made, kept by you; else it starts at `defaultValue`.
    ///   - options: The choices; a string is both the value and the label.
    ///   - placeholder: What the trigger says while nothing is chosen.
    ///   - label: Its name, above the trigger.
    ///   - texts: Words of your own for the list.
    ///   - disabled: Greys it out and stops it.
    ///   - open: Whether the list is open, kept by you.
    ///   - defaultOpen: Whether it starts open.
    ///   - onChange: Called with the value picked and its option.
    ///   - onOpenChange: Called as the list opens or closes.
    public init(
        value: Binding<String?>? = nil,
        defaultValue: String? = nil,
        options: [ComboboxOption],
        placeholder: String = "Search options",
        label: String? = nil,
        texts: ComboboxTexts = ComboboxTexts(),
        disabled: Bool = false,
        open: Binding<Bool>? = nil,
        defaultOpen: Bool = false,
        onChange: ((String, ComboboxOption) -> Void)? = nil,
        onOpenChange: ((Bool) -> Void)? = nil
    ) {
        self.value = value
        self.options = options
        self.placeholder = placeholder
        self.label = label
        self.texts = texts
        self.disabled = disabled
        self.open = open
        self.defaultOpen = defaultOpen
        self.onChange = onChange
        self.onOpenChange = onOpenChange
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let label {
                SwiftUI.Text(verbatim: label)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
                    .onTapGesture { if isOn { focused = true } }
            }
            trigger
        }
        .onChange(of: open?.wrappedValue) { _, now in
            guard let now, now != presenter.isOpen else { return }
            now ? show() : presenter.dismiss()
        }
        .onChange(of: options.map(\.text)) { _, _ in refresh() }
        .onChange(of: current) { _, now in model.current = now }
        .onChange(of: formLink?.focusRequest) { _, _ in focused = true }
        .onChange(of: isOn) { _, now in if !now { presenter.close() } }
        .onAppear {
            formLink?.tracksFocus = true
            // Once the trigger is in a window, which the list opens from.
            if open?.wrappedValue ?? defaultOpen { DispatchQueue.main.async { DispatchQueue.main.async { show() } } }
        }
        .onDisappear { presenter.dismiss() }
    }

    private var trigger: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        return HStack(spacing: 8) {
            Group {
                if let picked {
                    ComboboxLabel(option: picked).foregroundStyle(.textPrimary)
                } else {
                    SwiftUI.Text(verbatim: placeholder).lineLimit(1).foregroundStyle(.textPlaceholder)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Icon(.unfoldMore, size: 14, color: .textSecondary)
        }
        .font(.app(size: 14))
        .padding(.horizontal, 11)
        .frame(height: 32)
        .background(shape.fill(Color.themed { $0.content.surface }))
        .overlay(shape.strokeBorder(formLink?.error == nil ? Color.themed { $0.content.border } : .themed { $0.status.error }, lineWidth: 1))
        .modifier(PopupTrigger(
            shape: shape, isOn: isOn, focused: $focused, keys: [.space, .return, .downArrow, .upArrow],
            anchor: { presenter.anchor = $0 }, show: show, toggle: toggle
        ))
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(label ?? placeholder)
        .accessibilityValue(picked?.label ?? "")
        .accessibilityAction { if isOn { toggle() } }
    }

    private var current: String? { value == nil ? own : value?.wrappedValue }

    private var picked: ComboboxOption? { options.first { $0.value == current } }

    private var isOn: Bool { isEnabled && !disabled }

    private func toggle() {
        presenter.isOpen ? presenter.close() : show()
    }

    private func show() {
        guard isOn, !presenter.isOpen, let anchor = presenter.anchor, anchor.window != nil else { return }
        model.options = options
        model.texts = texts
        model.current = current
        model.width = max(ComboboxMetrics.minWidth, anchor.bounds.width)
        model.open(at: NSEvent.mouseLocation)
        model.pick = { option in
            pick(option)
            presenter.close()
        }
        presenter.acceptsKey = true
        presenter.closesOnHoverEnd = false
        presenter.onKey = { [model] event in model.handleKey(event.keyCode) }
        presenter.onClose = {
            if open?.wrappedValue == true { open?.wrappedValue = false }
            onOpenChange?(false)
            formLink?.blurred()
        }
        place()
        guard presenter.isOpen else { return }
        presenter.takeKeyboard()
        if open?.wrappedValue == false { open?.wrappedValue = true }
        onOpenChange?(true)
    }

    private func place() {
        presenter.open(AnyView(ComboboxPopup(model: model)), placement: .bottomLeft, gap: ComboboxMetrics.gap, size: model.room)
    }

    /// Choices that come while the list is open, such as ones still loading, show in it.
    private func refresh() {
        guard presenter.isOpen else { return }
        model.options = options
        if !model.visible.contains(where: { $0.value == model.active }) { model.activateFirst() }
        place()
    }

    private func pick(_ option: ComboboxOption) {
        if let value { value.wrappedValue = option.value } else { own = option.value }
        onChange?(option.value, option)
    }
}
