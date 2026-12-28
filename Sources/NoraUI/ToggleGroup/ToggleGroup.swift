import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's ToggleGroup (MIT, see LICENSE). Its class names and styles
// props belong to the web.

/// A group of buttons that stay pressed: one at a time to switch modes, or any number with
/// `values`. Where one is chosen it cannot be let go, only another chosen.
///
/// The arrow keys choose in a group of one; in a group of any number they move from button to
/// button and Space presses it.
public struct ToggleGroup<Value: Hashable & Sendable>: View {
    private let options: [ToggleGroupOption<Value>]
    private let multiple: Bool
    private let binding: Binding<[Value]>?
    private let variant: ToggleGroupVariant
    private let size: ToggleGroupSize
    private let disabled: Bool
    private let collapsesLabels: Bool
    private let onChange: (([Value]) -> Void)?

    @State private var own: [Value]
    /// The button the keys are on; only then does it show a ring, as the web's focus-visible does.
    @State private var keyed: Value?
    @FocusState private var focused: Bool

    /// One choice of several, kept by you.
    /// - Parameters:
    ///   - options: The buttons.
    ///   - value: The chosen value.
    ///   - variant: Joined, on their own, or pills in a track.
    ///   - size: Middle or small.
    ///   - disabled: Stops every button.
    ///   - collapsesLabels: Shows only the icons where there is no room for the labels.
    ///   - onChange: Called with a new choice.
    public init(
        options: [ToggleGroupOption<Value>],
        value: Binding<Value>,
        variant: ToggleGroupVariant = .outlined,
        size: ToggleGroupSize = .middle,
        disabled: Bool = false,
        collapsesLabels: Bool = false,
        onChange: ((Value) -> Void)? = nil
    ) {
        self.init(
            options: options, multiple: false,
            binding: Binding(get: { [value.wrappedValue] }, set: { if let new = $0.first { value.wrappedValue = new } }),
            initial: [], variant: variant, size: size, disabled: disabled, collapsesLabels: collapsesLabels,
            onChange: onChange.map { call in { if let new = $0.first { call(new) } } }
        )
    }

    /// One choice of several, kept by the group; none is chosen without `defaultValue`.
    public init(
        options: [ToggleGroupOption<Value>],
        defaultValue: Value? = nil,
        variant: ToggleGroupVariant = .outlined,
        size: ToggleGroupSize = .middle,
        disabled: Bool = false,
        collapsesLabels: Bool = false,
        onChange: ((Value) -> Void)? = nil
    ) {
        self.init(
            options: options, multiple: false, binding: nil, initial: defaultValue.map { [$0] } ?? [],
            variant: variant, size: size, disabled: disabled, collapsesLabels: collapsesLabels,
            onChange: onChange.map { call in { if let new = $0.first { call(new) } } }
        )
    }

    /// Any number of choices, kept by you, in the options' order.
    public init(
        options: [ToggleGroupOption<Value>],
        values: Binding<[Value]>,
        variant: ToggleGroupVariant = .segmented,
        size: ToggleGroupSize = .middle,
        disabled: Bool = false,
        collapsesLabels: Bool = false,
        onChange: (([Value]) -> Void)? = nil
    ) {
        self.init(
            options: options, multiple: true, binding: values, initial: [], variant: variant, size: size,
            disabled: disabled, collapsesLabels: collapsesLabels, onChange: onChange
        )
    }

    /// Any number of choices, kept by the group.
    public init(
        options: [ToggleGroupOption<Value>],
        defaultValues: [Value],
        variant: ToggleGroupVariant = .segmented,
        size: ToggleGroupSize = .middle,
        disabled: Bool = false,
        collapsesLabels: Bool = false,
        onChange: (([Value]) -> Void)? = nil
    ) {
        self.init(
            options: options, multiple: true, binding: nil, initial: defaultValues, variant: variant, size: size,
            disabled: disabled, collapsesLabels: collapsesLabels, onChange: onChange
        )
    }

    private init(
        options: [ToggleGroupOption<Value>], multiple: Bool, binding: Binding<[Value]>?, initial: [Value],
        variant: ToggleGroupVariant, size: ToggleGroupSize, disabled: Bool, collapsesLabels: Bool,
        onChange: (([Value]) -> Void)?
    ) {
        self.options = options
        self.multiple = multiple
        self.binding = binding
        self.variant = variant
        self.size = size
        self.disabled = disabled
        self.collapsesLabels = collapsesLabels
        self.onChange = onChange
        _own = State(initialValue: initial)
    }

    public var body: some View {
        Group {
            if collapsesLabels {
                ViewThatFits(in: .horizontal) {
                    group(iconsOnly: false)
                    group(iconsOnly: true)
                }
            } else {
                group(iconsOnly: false)
            }
        }
        .focusable(!disabled)
        .focused($focused)
        .focusEffectDisabled()
        .onChange(of: focused) { _, now in if !now { keyed = nil } }
        .onKeyPress(keys: [.leftArrow, .rightArrow, .upArrow, .downArrow]) { press in
            move(by: press.key == .leftArrow || press.key == .upArrow ? -1 : 1) ? .handled : .ignored
        }
        .onKeyPress(keys: [.space, .return]) { _ in
            guard let keyed else { return .ignored }
            self.press(keyed)
            return .handled
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder private func group(iconsOnly: Bool) -> some View {
        switch variant {
        case .outlined:
            let shape = RoundedRectangle(cornerRadius: 6, style: .continuous)
            HStack(spacing: 0) {
                ForEach(Array(options.enumerated()), id: \.element.value) { index, option in
                    if index > 0 {
                        Rectangle()
                            .fill(Color.themed { $0.content.border })
                            .frame(width: 1, height: ToggleGroupMetrics(size: size, variant: variant).height)
                    }
                    item(option, iconsOnly: iconsOnly)
                }
            }
            .padding(1)
            .clipShape(shape)
            .overlay { shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1).allowsHitTesting(false) }
        case .borderless:
            HStack(spacing: 2) { items(iconsOnly: iconsOnly) }
        case .segmented:
            HStack(spacing: 4) { items(iconsOnly: iconsOnly) }
                .padding(4)
                .background { SegmentedTrack(variant: .filled) }
        }
    }

    private func items(iconsOnly: Bool) -> some View {
        ForEach(options, id: \.value) { item($0, iconsOnly: iconsOnly) }
    }

    private func item(_ option: ToggleGroupOption<Value>, iconsOnly: Bool) -> some View {
        ToggleGroupItem(
            label: iconsOnly && option.icon != nil ? nil : option.label,
            icon: option.icon,
            name: option.label ?? option.title,
            title: option.title ?? (iconsOnly && option.icon != nil ? option.label : nil),
            on: on.contains(option.value),
            ringed: focused && keyed == option.value,
            disabled: disabled || option.disabled,
            variant: variant,
            metrics: ToggleGroupMetrics(size: size, variant: variant)
        ) { press(option.value) }
    }

    private var on: [Value] { binding?.wrappedValue ?? own }

    private func press(_ value: Value) {
        let next = ToggleGroupLogic.pressed(value, on: on, multiple: multiple, order: options.map(\.value))
        guard next != on else { return }
        if let binding { binding.wrappedValue = next } else { own = next }
        onChange?(next)
    }

    private func move(by step: Int) -> Bool {
        let enabled = options.filter { !$0.disabled }.map(\.value)
        guard let next = ButtonGroupLogic.step(from: multiple ? keyed : on.first, by: step, in: enabled) else { return false }
        keyed = next
        if !multiple { press(next) }
        return true
    }
}

/// One button. It keeps its own hover, so the pointer moving over it redraws only this button.
private struct ToggleGroupItem: View {
    let label: String?
    let icon: Hugeicon?
    let name: String?
    let title: String?
    let on: Bool
    let ringed: Bool
    let disabled: Bool
    let variant: ToggleGroupVariant
    let metrics: ToggleGroupMetrics
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: variant == .outlined ? 0 : 6, style: .continuous)
        SwiftUI.Button(action: action) {
            HStack(spacing: 4) {
                if let icon { Icon(icon, size: 14) }
                if let label { SwiftUI.Text(verbatim: label) }
            }
            .font(.app(size: metrics.fontSize, weight: variant == .segmented ? .medium : .regular))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(ink)
            .padding(.horizontal, metrics.paddingInline)
            .frame(height: metrics.height)
            // The tint fades by its opacity: between a colour and clear it would pass through grey.
            .background { shape.fill(tint).opacity(on || washed ? 1 : 0) }
            .overlay { shape.strokeBorder(Color.themed { $0.content.primary }.opacity(ringed ? 0.4 : 0), lineWidth: 2) }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .modifier(OptionalHelp(title: title))
        .onHover { inside in
            isHovered = inside
            if inside { (disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .animation(.easeOut(duration: 0.12), value: isHovered)
        .animation(.easeOut(duration: 0.12), value: on)
        .accessibilityLabel(name ?? "")
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var hovered: Bool { isHovered && !disabled }

    /// Pills answer the pointer with their text alone.
    private var washed: Bool { hovered && variant != .segmented }

    private var tint: Color {
        if variant == .segmented { return .themed { $0.content.richSelected } }
        return on && hovered ? .themed { $0.content.controlActive } : .themed { $0.content.controlHover }
    }

    private var ink: Color {
        if disabled { return .themed { $0.content.disabledText } }
        if variant == .segmented { return on || hovered ? .textPrimary : .textSecondary }
        if hovered { return .textSecondary }
        return on ? .textPrimary : .textTertiary
    }
}
