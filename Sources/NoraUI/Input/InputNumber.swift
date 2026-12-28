import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// The arithmetic of a number field: reading what was typed, keeping it in bounds, rounding it
/// to its precision and stepping it.
public enum InputNumberMath {
    /// The number a text names, or nil when it names none. Grouping commas and spaces are ignored.
    public static func parse(_ text: String) -> Double? {
        let cleaned = text.replacingOccurrences(of: ",", with: "").trimmingCharacters(in: .whitespaces)
        return Double(cleaned).flatMap { $0.isFinite ? $0 : nil }
    }

    /// `value` kept between `min` and `max`, then rounded to `precision` fraction digits.
    public static func fit(_ value: Double, min: Double?, max: Double?, precision: Int?) -> Double {
        var fitted = value
        if let min { fitted = Swift.max(fitted, min) }
        if let max { fitted = Swift.min(fitted, max) }
        guard let precision else { return fitted }
        let scale = pow(10, Double(precision))
        let rounded = (fitted * scale).rounded() / scale
        // A number too large to be scaled has no fraction to round.
        return rounded.isFinite ? rounded : fitted
    }

    /// `value` moved `count` steps (negative for down), from `min` (else 0) when there is none yet.
    public static func step(
        _ value: Double?, by count: Int, step: Double, min: Double?, max: Double?, precision: Int?
    ) -> Double {
        let start = value ?? min ?? 0
        let moved = value == nil ? start : start + Double(count) * step
        return fit(moved, min: min, max: max, precision: precision ?? decimals(of: step))
    }

    /// How a value reads in the field: `precision` fraction digits when set, else as few as it needs.
    public static func format(_ value: Double?, precision: Int?) -> String {
        guard let value else { return "" }
        if let precision { return String(format: "%.\(precision)f", value) }
        if value == value.rounded(), abs(value) < 1e15 { return String(Int64(value)) }
        return String(value)
    }

    /// The fraction digits a step has, so 0.1 steps never show 0.30000000000000004.
    static func decimals(of step: Double) -> Int? {
        let text = String(step)
        guard let dot = text.firstIndex(of: "."), !text.contains("e") else { return nil }
        let digits = text[text.index(after: dot)...]
        return digits == "0" ? nil : digits.count
    }
}

/// A number field with up and down buttons, as LobeHub UI's InputNumber: `min`, `max`, `step`
/// and `precision`; the arrow keys step it, and with `changeOnWheel` so does the scroll wheel
/// while it is focused. A typed number the field may hold is kept at once; any other is moved into
/// bounds when the field is left or Return is pressed.
public struct InputNumber: View {
    private let value: Binding<Double?>?
    private let min: Double?
    private let max: Double?
    private let step: Double
    private let precision: Int?
    private let controls: Bool
    private let changeOnWheel: Bool
    private let placeholder: String?
    private let prefix: InputSlot?
    private let suffix: InputSlot?
    private let variant: InputVariant?
    private let size: InputSize
    private let shadow: Bool
    private let disabled: Bool
    private let onChange: ((Double?) -> Void)?
    private let onPressEnter: (() -> Void)?

    @State private var own: Double?
    @State private var draft: String
    @FocusState private var focused: Bool
    @State private var isHovered = false
    @State private var wheel = InputWheelMonitor()
    @Environment(\.formFieldLabel) private var fieldLabel

    public init(
        value: Binding<Double?>? = nil,
        defaultValue: Double? = nil,
        min: Double? = nil,
        max: Double? = nil,
        step: Double = 1,
        precision: Int? = nil,
        controls: Bool = true,
        changeOnWheel: Bool = false,
        placeholder: String? = nil,
        prefix: InputSlot? = nil,
        suffix: InputSlot? = nil,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        shadow: Bool = false,
        disabled: Bool = false,
        onChange: ((Double?) -> Void)? = nil,
        onPressEnter: (() -> Void)? = nil
    ) {
        self.value = value
        self.min = min
        self.max = max
        self.step = step
        self.precision = precision
        self.controls = controls
        self.changeOnWheel = changeOnWheel
        self.placeholder = placeholder
        self.prefix = prefix
        self.suffix = suffix
        self.variant = variant
        self.size = size
        self.shadow = shadow
        self.disabled = disabled
        self.onChange = onChange
        self.onPressEnter = onPressEnter
        _own = State(initialValue: defaultValue)
        _draft = State(initialValue: InputNumberMath.format(value?.wrappedValue ?? defaultValue, precision: precision))
    }

    /// A whole number of yours in `range`; an emptied field goes back to it.
    public init(
        value: Binding<Int>,
        in range: ClosedRange<Int>,
        controls: Bool = true,
        suffix: InputSlot? = nil,
        variant: InputVariant? = nil,
        size: InputSize = .middle,
        disabled: Bool = false
    ) {
        self.init(
            value: Binding { Double(value.wrappedValue) } set: { if let new = $0 { value.wrappedValue = Int(new) } },
            min: Double(range.lowerBound), max: Double(range.upperBound), precision: 0, controls: controls,
            placeholder: "\(range.lowerBound)–\(range.upperBound)", suffix: suffix, variant: variant, size: size,
            disabled: disabled
        )
    }

    public var body: some View {
        HStack(spacing: 8) {
            if let prefix { InputSlotView(slot: prefix, size: size) }
            TextField("", text: $draft, prompt: inputPrompt(placeholder))
                .textFieldStyle(.plain)
                .labelsHidden()
                .monospacedDigit()
                .focused($focused)
                .frame(maxWidth: .infinity)
                .onSubmit {
                    commit()
                    onPressEnter?()
                }
                .accessibilityLabel(fieldLabel ?? placeholder ?? "")
                .onKeyPress(.upArrow) { stepBy(1); return .handled }
                .onKeyPress(.downArrow) { stepBy(-1); return .handled }
            if let suffix { InputSlotView(slot: suffix, size: size) }
            if controls { stepper }
        }
        .inputShell(variant: variant, size: size, shadow: shadow, focused: focused)
        .onHover { isHovered = $0 }
        .onTapGesture { focused = true }
        .disabled(disabled)
        .formFocus($focused)
        .onChange(of: focused) { _, now in if !now { commit() } }
        .onChange(of: draft) { _, typed in if focused { take(typed) } }
        .onChange(of: current) { _, now in
            if !focused { draft = InputNumberMath.format(now, precision: precision) }
        }
        .onChange(of: changeOnWheel && focused && isHovered, initial: true) { _, on in
            if on { wheel.start { stepBy($0) } } else { wheel.stop() }
        }
        .onDisappear { wheel.stop() }
    }

    private var stepper: some View {
        let width: CGFloat = size == .small ? 16 : size == .large ? 22 : 20
        let height: CGFloat = size == .small ? 10 : size == .large ? 15 : 13
        let iconSize: IconSize = size == .small ? 10 : size == .large ? 13 : 12
        return VStack(spacing: 0) {
            InputNumberStepButton(icon: .arrowUp01, iconSize: iconSize, width: width, height: height,
                                  enabled: canStep(1)) { stepBy(1) }
            InputNumberStepButton(icon: .arrowDown01, iconSize: iconSize, width: width, height: height,
                                  enabled: canStep(-1)) { stepBy(-1) }
        }
        .padding(.trailing, size == .small ? -4 : -6)
    }

    private var current: Double? { value?.wrappedValue ?? own }

    private func set(_ new: Double?) {
        let changed = new != current
        if let value { value.wrappedValue = new } else { own = new }
        // Whoever keeps the value may have turned the new one down, such as an emptied field.
        let kept = value == nil ? new : current
        draft = InputNumberMath.format(kept, precision: precision)
        if changed { onChange?(new) }
    }

    /// Keeps a typed number at once while it is one the field may hold, and leaves the text alone.
    private func take(_ typed: String) {
        guard let parsed = InputNumberMath.parse(typed), parsed != current,
              InputNumberMath.fit(parsed, min: min, max: max, precision: precision) == parsed else { return }
        if let value { value.wrappedValue = parsed } else { own = parsed }
        onChange?(parsed)
    }

    private func commit() {
        guard let parsed = InputNumberMath.parse(draft) else {
            if draft.trimmingCharacters(in: .whitespaces).isEmpty { set(nil) } else {
                draft = InputNumberMath.format(current, precision: precision)
            }
            return
        }
        set(InputNumberMath.fit(parsed, min: min, max: max, precision: precision))
    }

    private func canStep(_ count: Int) -> Bool {
        guard let current else { return true }
        if count > 0, let max { return current < max }
        if count < 0, let min { return current > min }
        return true
    }

    private func stepBy(_ count: Int) {
        let base = InputNumberMath.parse(draft) ?? current
        set(InputNumberMath.step(base, by: count, step: step, min: min, max: max, precision: precision))
    }
}

private struct InputNumberStepButton: View {
    let icon: Hugeicon
    let iconSize: IconSize
    let width: CGFloat
    let height: CGFloat
    let enabled: Bool
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(icon, size: iconSize, color: isHovered && enabled ? .textPrimary : .textTertiary)
                .frame(width: width, height: height)
                .background(
                    RoundedRectangle(cornerRadius: height < 12 ? 3 : 4, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover }.opacity(isHovered && enabled ? 1 : 0))
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
        .onHover { isHovered = $0 }
    }
}

/// Steps a focused number field with the scroll wheel while the pointer is over it.
@MainActor
final class InputWheelMonitor {
    private var monitor: Any?
    private var travel: CGFloat = 0

    func start(_ step: @escaping @MainActor (Int) -> Void) {
        stop()
        monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self else { return event }
            travel += event.scrollingDeltaY
            let threshold: CGFloat = event.hasPreciseScrollingDeltas ? 12 : 1
            guard abs(travel) >= threshold else { return nil }
            step(travel > 0 ? 1 : -1)
            travel = 0
            return nil
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        travel = 0
    }
}
