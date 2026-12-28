import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's HotkeyInput (MIT, see LICENSE).

/// Words of your own for a `HotkeyInput`; what is nil keeps its own.
public struct HotkeyInputTexts: Hashable, Sendable {
    public var clear: String?
    public var conflicts: String?
    public var invalidCombination: String?
    public var reset: String?

    public init(clear: String? = nil, conflicts: String? = nil, invalidCombination: String? = nil, reset: String? = nil) {
        self.clear = clear
        self.conflicts = conflicts
        self.invalidCombination = invalidCombination
        self.reset = reset
    }
}

/// A field that records a keyboard shortcut: click it, press the keys, let go. A shortcut needs a
/// modifier and one other key, or is a function key; one that is already taken, or is not a shortcut, is refused and said
/// so under the field. Escape, or a click elsewhere, leaves it as it was.
public struct HotkeyInput: View {
    private let binding: Binding<String>?
    private let options: HotkeyInputOptions

    @State private var own: String
    @State private var recorder = HotkeyRecorder()
    @State private var problem: Problem?
    @State private var isHovered = false
    @FocusState private var focused: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formLink) private var formLink
    @Environment(\.formFieldLabel) private var fieldLabel

    private enum Problem { case conflict, invalid, refused(String) }

    /// - Parameters:
    ///   - value: The shortcut, such as `mod+shift+k`, kept by you; empty is none.
    ///   - resetValue: What the reset button puts back.
    ///   - placeholder: Shown while there is no shortcut, or none pressed yet.
    ///   - hotkeyConflicts: Shortcuts already taken, which are refused.
    ///   - allowClear: A button that empties the field.
    ///   - allowReset: A button that puts `resetValue` back, shown while the value differs.
    ///   - disabled: Greys the field out and stops it.
    ///   - shadow: A shadow under the field.
    ///   - variant: Filled, outlined or bare; nil is filled in a dark appearance, outlined in a light one.
    ///   - texts: Words of your own.
    ///   - isApple: Draws the Mac's key symbols; false names the keys as Windows does.
    ///   - onChange: Called with a new shortcut.
    ///   - onClear: Called with the shortcut that was cleared.
    ///   - onReset: Called with the shortcut there was, and the one put back.
    ///   - onConflict: Called with a shortcut refused because it is taken.
    ///   - refuse: Says what is wrong with a new shortcut, such as one the system keeps, or nil.
    ///   - onFocus: Called as recording starts.
    ///   - onBlur: Called as it ends.
    public init(
        value: Binding<String>,
        resetValue: String = "",
        placeholder: String = "Press keys to record shortcut",
        hotkeyConflicts: [String] = [],
        allowClear: Bool = false,
        allowReset: Bool = true,
        disabled: Bool = false,
        shadow: Bool = false,
        variant: InputVariant? = nil,
        texts: HotkeyInputTexts = HotkeyInputTexts(),
        isApple: Bool = true,
        onChange: ((String) -> Void)? = nil,
        onClear: ((String) -> Void)? = nil,
        onReset: ((_ current: String, _ reset: String) -> Void)? = nil,
        onConflict: ((String) -> Void)? = nil,
        refuse: ((String) -> String?)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        binding = value
        options = HotkeyInputOptions(
            resetValue: resetValue, placeholder: placeholder, conflicts: hotkeyConflicts, allowClear: allowClear,
            allowReset: allowReset, disabled: disabled, shadow: shadow, variant: variant, texts: texts, isApple: isApple,
            onChange: onChange, onClear: onClear, onReset: onReset, onConflict: onConflict, refuse: refuse, onFocus: onFocus, onBlur: onBlur
        )
        _own = State(initialValue: value.wrappedValue)
    }

    /// A field that keeps its own shortcut, starting at `defaultValue`.
    public init(
        defaultValue: String = "",
        resetValue: String = "",
        placeholder: String = "Press keys to record shortcut",
        hotkeyConflicts: [String] = [],
        allowClear: Bool = false,
        allowReset: Bool = true,
        disabled: Bool = false,
        shadow: Bool = false,
        variant: InputVariant? = nil,
        texts: HotkeyInputTexts = HotkeyInputTexts(),
        isApple: Bool = true,
        onChange: ((String) -> Void)? = nil,
        onClear: ((String) -> Void)? = nil,
        onReset: ((_ current: String, _ reset: String) -> Void)? = nil,
        onConflict: ((String) -> Void)? = nil,
        refuse: ((String) -> String?)? = nil,
        onFocus: (() -> Void)? = nil,
        onBlur: (() -> Void)? = nil
    ) {
        binding = nil
        options = HotkeyInputOptions(
            resetValue: resetValue, placeholder: placeholder, conflicts: hotkeyConflicts, allowClear: allowClear,
            allowReset: allowReset, disabled: disabled, shadow: shadow, variant: variant, texts: texts, isApple: isApple,
            onChange: onChange, onClear: onClear, onReset: onReset, onConflict: onConflict, refuse: refuse, onFocus: onFocus, onBlur: onBlur
        )
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            field
            if let problem {
                SwiftUI.Text(verbatim: words(for: problem))
                    .font(.app(size: 12))
                    .foregroundStyle(Color.themed { $0.status.error })
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .onDisappear { recorder.stop() }
    }

    private var field: some View {
        HStack(spacing: 4) {
            shown.frame(maxWidth: .infinity, alignment: .leading)
            if !isRecording, !value.isEmpty, isOn { actions }
        }
        .padding(.horizontal, 12)
        .frame(height: 36)
        .background { HotkeyInputSurface(variant: resolved, lit: isRecording || (isHovered && isOn), recording: isRecording, isError: problem != nil || formLink?.error != nil) }
        .shadow(color: options.shadow ? Color.themed { $0.ink.black }.opacity(0.12) : .clear, radius: 3, y: 2)
        .opacity(isOn ? 1 : 0.5)
        .background(SelectAnchor { recorder.anchor = $0 })
        .contentShape(Rectangle())
        .onTapGesture {
            guard isOn else { return }
            focused = true
            begin()
        }
        .onHover { inside in
            isHovered = inside
            if inside { (isOn ? NSCursor.pointingHand : NSCursor.operationNotAllowed).push() } else { NSCursor.pop() }
        }
        .focusable(isOn)
        .focused($focused)
        .focusEffectDisabled()
        .onChange(of: focused) { _, now in
            if !now { leave() } else if Self.cameByTab { begin() }
        }
        .onChange(of: isOn) { _, on in
            guard !on else { return }
            focused = false
            leave()
        }
        .onKeyPress(keys: [.space, .return]) { _ in
            begin()
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(fieldLabel ?? "Keyboard shortcut")
    }

    @ViewBuilder private var shown: some View {
        let keys = recorder.recording.map(\.keys) ?? value
        if keys.isEmpty {
            SwiftUI.Text(verbatim: options.placeholder)
                .font(.app(size: 14))
                .foregroundStyle(.textTertiary)
                .lineLimit(1)
        } else {
            Hotkey(keys, isApple: options.isApple)
        }
    }

    @ViewBuilder private var actions: some View {
        if options.allowReset, value != options.resetValue {
            ActionIcon(icon: .undo03, title: options.texts.reset ?? "Reset to default", variant: .filled, size: .small) {
                let before = value
                problem = nil
                set(options.resetValue)
                options.onReset?(before, options.resetValue)
            }
        }
        if options.allowClear {
            ActionIcon(icon: .cancel01, title: options.texts.clear ?? "Clear binding", variant: .filled, size: .small) {
                let before = value
                problem = nil
                set("")
                options.onClear?(before)
            }
        }
    }

    private var value: String { binding?.wrappedValue ?? own }

    private var isOn: Bool { isEnabled && !options.disabled }

    private var isRecording: Bool { recorder.recording != nil }

    private var resolved: InputVariant {
        options.variant ?? (colorScheme == .dark ? .filled : .outlined)
    }

    private func words(for problem: Problem) -> String {
        switch problem {
        case let .refused(reason):
            reason
        case .conflict:
            options.texts.conflicts ?? "This shortcut conflicts with an existing one."
        case .invalid:
            options.texts.invalidCombination
                ?? "Shortcut must include a modifier key (\(options.isApple ? "⌘, ⌃, ⌥, ⇧" : "Ctrl, Alt, Shift")) and only one regular key."
        }
    }

    /// A window gives its first control the focus as it opens, which must not start a recording.
    private static var cameByTab: Bool {
        guard let event = NSApp.currentEvent, event.type == .keyDown else { return false }
        return HotkeyEvent.name(code: event.keyCode, typed: nil) == "tab"
    }

    private func begin() {
        guard isOn, !isRecording else { return }
        problem = nil
        recorder.start(isApple: options.isApple) { recording in
            focused = false
            options.onBlur?()
            if let recording { take(recording) }
        }
        options.onFocus?()
    }

    /// Leaves a recording as the focus goes elsewhere.
    private func leave() {
        guard isRecording else { return }
        recorder.stop()
        options.onBlur?()
    }

    private func take(_ recording: HotkeyRecording) {
        guard recording.isValid else {
            problem = .invalid
            return
        }
        guard !HotkeyInputLogic.isTaken(recording.keys, by: options.conflicts, resetValue: options.resetValue, isApple: options.isApple) else {
            problem = .conflict
            options.onConflict?(recording.keys)
            return
        }
        if let reason = options.refuse?(recording.keys) {
            problem = .refused(reason)
            return
        }
        set(recording.keys)
    }

    private func set(_ new: String) {
        guard new != value else { return }
        if let binding { binding.wrappedValue = new } else { own = new }
        options.onChange?(new)
    }
}

enum HotkeyInputLogic {
    /// Whether a shortcut is one of those taken. The one a reset puts back is this field's own.
    static func isTaken(_ keys: String, by conflicts: [String], resetValue: String, isApple: Bool = true) -> Bool {
        conflicts.contains { $0 != resetValue && HotkeyKeys.same($0, keys, isApple: isApple) }
    }
}

private struct HotkeyInputOptions {
    let resetValue: String
    let placeholder: String
    let conflicts: [String]
    let allowClear: Bool
    let allowReset: Bool
    let disabled: Bool
    let shadow: Bool
    let variant: InputVariant?
    let texts: HotkeyInputTexts
    let isApple: Bool
    let onChange: ((String) -> Void)?
    let onClear: ((String) -> Void)?
    let onReset: ((String, String) -> Void)?
    let onConflict: ((String) -> Void)?
    let refuse: ((String) -> String?)?
    let onFocus: (() -> Void)?
    let onBlur: (() -> Void)?
}

/// The field's fill and border. They change at once, as LobeHub UI's do.
private struct HotkeyInputSurface: View {
    let variant: InputVariant
    let lit: Bool
    let recording: Bool
    let isError: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)
        shape.fill(fill)
            .overlay {
                if isError {
                    shape.strokeBorder(Color.themed { $0.status.error }, lineWidth: 1)
                } else if variant == .outlined {
                    shape.strokeBorder(lit ? Color.themed { $0.content.controlActive } : .themed { $0.content.controlHover }, lineWidth: 1)
                }
            }
    }

    private var fill: Color {
        if recording { return .themed { $0.content.controlHover } }
        return switch variant {
        case .filled: lit ? .themed { $0.content.controlHover } : .themed { $0.content.controlBackground }
        case .outlined: .themed { $0.content.surface }
        case .borderless: lit ? .themed { $0.content.controlBackground } : .clear
        }
    }
}
