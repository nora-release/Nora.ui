import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's SearchBar (MIT, see LICENSE).

/// A search field: an `Input` with a search icon and a clear button, which can be reached with a
/// shortcut it shows while it is empty and not in use.
public struct SearchBar: View {
    private let value: Binding<String>?
    private let placeholder: String
    private let label: String?
    private let suffix: InputSlot?
    private let shortKey: String
    private let enableShortKey: Bool
    private let spotlight: Bool
    private let loading: Bool
    private let variant: InputVariant?
    private let size: InputSize
    private let shadow: Bool
    private let allowClear: Bool
    private let autoFocus: Bool
    private let focusRequest: Int
    private let disabled: Bool
    private let readOnly: Bool
    private let onChange: ((String) -> Void)?
    private let onSearch: ((String) -> Void)?
    private let onClear: (() -> Void)?
    private let onFocus: (() -> Void)?
    private let onBlur: (() -> Void)?

    @State private var own: String
    @State private var isFocused = false
    @State private var ownRequest = 0
    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - value: The text, kept by you; else it starts at `defaultValue`.
    ///   - placeholder: Shown while it is empty.
    ///   - label: Its name, above it.
    ///   - suffix: At its end.
    ///   - shortKey: The shortcut that goes to it, such as `mod+shift+f`; a key alone goes with Command.
    ///   - enableShortKey: Listens for the shortcut, in its window, and shows it.
    ///   - spotlight: Lights it under the pointer.
    ///   - loading: Turns the icon into a spinner.
    ///   - autoFocus: Takes the keyboard as it comes up.
    ///   - focusRequest: Takes the keyboard each time this changes, such as for a menu's Find.
    ///   - onChange: Called with the text as it changes, also once it is cleared.
    ///   - onSearch: Called with the text on Return.
    ///   - onClear: Called once it is cleared.
    ///   - onFocus: Called as it is entered.
    ///   - onBlur: Called as it is left.
    public init(
        value: Binding<String>? = nil,
        defaultValue: String = "",
        placeholder: String = "Type keywords...",
        label: String? = nil,
        suffix: InputSlot? = nil,
        shortKey: String = "mod+k",
        enableShortKey: Bool = false,
        spotlight: Bool = false,
        loading: Bool = false,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        shadow: Bool = false,
        allowClear: Bool = true,
        autoFocus: Bool = false,
        focusRequest: Int = 0,
        disabled: Bool = false,
        readOnly: Bool = false,
        onChange: ((String) -> Void)? = nil,
        onSearch: ((String) -> Void)? = nil,
        onClear: (() -> Void)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        self.value = value
        self.placeholder = placeholder
        self.label = label
        self.suffix = suffix
        self.shortKey = shortKey
        self.enableShortKey = enableShortKey
        self.spotlight = spotlight
        self.loading = loading
        self.variant = variant
        self.size = size
        self.shadow = shadow
        self.allowClear = allowClear
        self.autoFocus = autoFocus
        self.focusRequest = focusRequest
        self.disabled = disabled
        self.readOnly = readOnly
        self.onChange = onChange
        self.onSearch = onSearch
        self.onClear = onClear
        self.onFocus = onFocus
        self.onBlur = onBlur
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        InputField(label: label) {
            Input(
                value: text, defaultValue: "", placeholder: placeholder, label: nil, prefix: .view(icon), suffix: suffix,
                variant: variant, size: size, shadow: shadow, allowClear: allowClear, disabled: disabled, readOnly: readOnly,
                secure: false, onChange: onChange, onClear: onClear, onPressEnter: { onSearch?(text.wrappedValue) },
                onFocus: {
                    isFocused = true
                    onFocus?()
                },
                onBlur: {
                    isFocused = false
                    onBlur?()
                },
                focusRequest: ownRequest
            )
            .overlay(alignment: .trailing) {
                if showsShortKey {
                    Hotkey(hotkey, compact: true).ink(.textTertiary)
                        .padding(.trailing, 6)
                        .allowsHitTesting(false)
                }
            }
            .spotlight(spotlight, cornerRadius: InputMetrics.radius(size))
        }
        .onHotkey(enableShortKey && !shortKey.isEmpty && !disabled && isEnabled ? hotkey : nil) { ownRequest += 1 }
        .onChange(of: focusRequest) { ownRequest += 1 }
        .onAppear {
            // Once its window is there to give it the keyboard.
            if autoFocus { DispatchQueue.main.async { ownRequest += 1 } }
        }
    }

    private var icon: some View {
        let side: CGFloat = size == .small ? 12 : 14
        return Group {
            if loading {
                Icon(.loaderCircle, size: .points(side), color: .textPlaceholder, spin: true)
            } else {
                Icon(.search01, size: .points(side), color: .textPlaceholder)
            }
        }
        .padding(.trailing, 4)
    }

    private var text: Binding<String> { value ?? $own }

    private var hotkey: String { SearchBarLogic.hotkey(shortKey) }

    private var showsShortKey: Bool {
        enableShortKey && !shortKey.isEmpty && !isFocused && text.wrappedValue.isEmpty && suffix == nil
    }
}

enum SearchBarLogic {
    /// A key alone goes with Command.
    static func hotkey(_ shortKey: String) -> String {
        shortKey.contains("+") ? shortKey : "mod+\(shortKey)"
    }
}
