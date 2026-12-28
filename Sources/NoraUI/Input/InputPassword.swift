import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// What the eye button of a password field is called while it would show or hide the password.
public struct InputPasswordVisibilityToggleLabels: Sendable {
    public var show: String
    public var hide: String

    public init(show: String = "Show password", hide: String = "Hide password") {
        self.show = show
        self.hide = hide
    }
}

/// A password field with an eye button that shows and hides what is typed, as LobeHub UI's
/// InputPassword; the rest is Input's.
public struct InputPassword: View {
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
    private let visibilityToggle: Bool
    private let labels: InputPasswordVisibilityToggleLabels
    private let onChange: ((String) -> Void)?
    private let onPressEnter: (() -> Void)?
    private let onFocus: (() -> Void)?
    private let onBlur: (() -> Void)?

    @State private var own: String
    @State private var visible = false
    @State private var isFocused = false
    @State private var focusRequest = 0
    @State private var place = Place()

    private final class Place {
        weak var view: NSView?
    }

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
        disabled: Bool = false,
        visibilityToggle: Bool = true,
        visibilityToggleLabels: InputPasswordVisibilityToggleLabels = .init(),
        onChange: ((String) -> Void)? = nil,
        onPressEnter: (() -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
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
        self.visibilityToggle = visibilityToggle
        labels = visibilityToggleLabels
        self.onChange = onChange
        self.onPressEnter = onPressEnter
        self.onFocus = onFocus
        self.onBlur = onBlur
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        Input(
            value: value ?? $own, defaultValue: "", placeholder: placeholder, label: label, prefix: prefix,
            suffix: trailing, variant: variant, size: size, shadow: shadow, allowClear: allowClear,
            disabled: disabled, readOnly: false, secure: !visible,
            onChange: onChange, onClear: nil, onPressEnter: onPressEnter,
            onFocus: {
                isFocused = true
                onFocus?()
            },
            onBlur: {
                isFocused = false
                onBlur?()
            },
            focusRequest: focusRequest
        )
        .background(SelectAnchor { place.view = $0 })
    }

    /// Showing the password draws another field in place of this one: typing goes on in that one.
    private func toggleVisible() {
        let wasFocused = isFocused
        visible.toggle()
        guard wasFocused else { return }
        DispatchQueue.main.async {
            focusRequest += 1
            // A field just focused has all its text selected, which the next key would replace.
            DispatchQueue.main.async { (place.view?.window?.firstResponder as? NSTextView)?.moveToEndOfDocument(nil) }
        }
    }

    private var trailing: InputSlot? {
        guard visibilityToggle else { return suffix }
        let toggle = PasswordToggle(visible: visible, toggle: toggleVisible, labels: labels, size: size)
        guard let suffix else { return .view(toggle) }
        return .view(HStack(spacing: 8) {
            InputSlotView(slot: suffix, size: size)
            toggle
        })
    }
}

private struct PasswordToggle: View {
    let visible: Bool
    let toggle: () -> Void
    let labels: InputPasswordVisibilityToggleLabels
    let size: InputSize

    @State private var isHovered = false

    var body: some View {
        let title = visible ? labels.hide : labels.show
        SwiftUI.Button(action: toggle) {
            Icon(visible ? .view : .viewOff, size: size == .small ? 14 : 16,
                 color: isHovered ? .textPrimary : .textTertiary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .help(title)
        .accessibilityLabel(title)
    }
}
