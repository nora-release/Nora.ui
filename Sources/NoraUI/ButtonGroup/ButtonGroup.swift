import AppKit
import SwiftUI
import ThemeKit

// After LobeHub UI's ButtonGroup (MIT, see LICENSE), itself adapted from the
// CopilotKit playground's: one choice drawn as joined buttons in a filled track. Its class names
// and styles props belong to the web.

/// One choice of a `ButtonGroup`; a string literal is a value that is its own label.
public struct ButtonGroupOption: Identifiable, Hashable, Sendable, ExpressibleByStringLiteral {
    public var value: String
    /// The button's text; the value when nil.
    public var label: String?
    public var disabled: Bool

    public var id: String { value }

    public init(value: String, label: String? = nil, disabled: Bool = false) {
        self.value = value
        self.label = label
        self.disabled = disabled
    }

    public init(stringLiteral value: String) {
        self.init(value: value)
    }
}

/// A single choice shown as a row of joined buttons under a label, such as a billing period or a
/// view mode. The chosen button lifts out of the track; picking it again does nothing, and the
/// arrow keys move the choice while the group has focus.
public struct ButtonGroup: View {
    private let options: [ButtonGroupOption]
    private let binding: Binding<String?>?
    private let label: String?
    private let disabled: Bool
    private let onChange: ((String) -> Void)?

    @State private var local: String?
    @FocusState private var focused: Bool
    /// The focus ring shows only once the arrow keys are used, as the web's focus-visible does.
    @State private var usedKeys = false

    /// - Parameters:
    ///   - options: The choices.
    ///   - value: The chosen value, when you keep it.
    ///   - label: A field label above the buttons.
    ///   - disabled: Stops every button.
    ///   - onChange: Called with a new choice.
    public init(
        options: [ButtonGroupOption],
        value: Binding<String?>,
        label: String? = nil,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        _local = State(initialValue: value.wrappedValue)
        self.label = label
        self.disabled = disabled
        self.onChange = onChange
    }

    /// A group that keeps its own choice, starting at `defaultValue`.
    public init(
        options: [ButtonGroupOption],
        defaultValue: String? = nil,
        label: String? = nil,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        _local = State(initialValue: defaultValue)
        self.label = label
        self.disabled = disabled
        self.onChange = onChange
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let label {
                SwiftUI.Text(label)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(.textPrimary)
                    .lineLimit(1)
            }
            track
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var track: some View {
        ViewThatFits(in: .horizontal) {
            buttons
            ScrollView(.horizontal) { buttons }
                .scrollIndicators(.never)
        }
        .focusable(!disabled)
        .focused($focused)
        .focusEffectDisabled()
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Color.themed { $0.content.primary }.opacity(focused && usedKeys ? 0.4 : 0), lineWidth: 2)
                .allowsHitTesting(false)
        )
        .onChange(of: focused) { _, now in if !now { usedKeys = false } }
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
            let step = press.key == .leftArrow || press.key == .upArrow ? -1 : 1
            guard let next = ButtonGroupLogic.step(from: selection, by: step, in: enabled) else { return .ignored }
            usedKeys = true
            pick(next)
            return .handled
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(label ?? "")
    }

    private var buttons: some View {
        HStack(spacing: 0) {
            ForEach(options) { option in
                ButtonGroupItem(
                    title: option.label ?? option.value,
                    on: option.value == selection,
                    disabled: disabled || option.disabled
                ) { pick(option.value) }
            }
        }
        .padding(2)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.themed { $0.content.controlBackground })
        )
        .fixedSize()
    }

    private var enabled: [String] {
        disabled ? [] : options.filter { !$0.disabled }.map(\.value)
    }

    private var selection: String? {
        binding?.wrappedValue ?? local
    }

    private func pick(_ value: String) {
        guard value != selection else { return }
        if let binding { binding.wrappedValue = value } else { local = value }
        onChange?(value)
    }
}

/// Where the arrow keys move the choice.
enum ButtonGroupLogic {
    /// The enabled value `step` from the current one, wrapping round; from none, the first or last.
    static func step<Value: Equatable>(from current: Value?, by step: Int, in enabled: [Value]) -> Value? {
        guard !enabled.isEmpty else { return nil }
        guard let current, let index = enabled.firstIndex(of: current) else {
            return step > 0 ? enabled.first : enabled.last
        }
        return enabled[(index + step + enabled.count) % enabled.count]
    }
}

/// One button: secondary text on the track, raised onto an elevated chip with a soft shadow when chosen.
private struct ButtonGroupItem: View {
    let title: String
    let on: Bool
    let disabled: Bool
    let pick: () -> Void

    @State private var hovered = false

    var body: some View {
        SwiftUI.Text(title)
            .font(.app(size: 14))
            .lineLimit(1)
            .foregroundStyle(on || (hovered && !disabled) ? Color.textPrimary : .textSecondary)
            .padding(.horizontal, 12)
            .frame(minWidth: 32, minHeight: 28)
            .background(chip)
            .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .opacity(disabled ? 0.5 : 1)
            .onTapGesture { if !disabled { pick() } }
            .onHover { inside in
                hovered = inside
                if inside { (disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
            }
            .animation(.easeOut(duration: 0.15), value: on)
            .animation(.easeOut(duration: 0.15), value: hovered)
            .accessibilityElement()
            .accessibilityLabel(title)
            .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { if !disabled { pick() } }
    }

    @ViewBuilder private var chip: some View {
        let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
        if on {
            shape
                .fill(Color.themed { $0.content.richSelected })
                .shadow(color: Color.themed { $0.ink.black }.opacity(0.08), radius: 1.5, y: 1)
        } else {
            shape.fill(Color.themed { $0.content.controlHover }.opacity(hovered && !disabled ? 1 : 0))
        }
    }
}
