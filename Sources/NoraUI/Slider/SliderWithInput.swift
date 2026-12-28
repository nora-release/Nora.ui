import SwiftUI

/// A slider beside a number field that share one value, after LobeHub UI's SliderWithInput:
/// drag it roughly or type it exactly.
public struct SliderWithInput: View {
    private let binding: Binding<Double>?
    private let min: Double
    private let max: Double
    private let step: Double
    private let size: InputSize
    private let controls: Bool
    private let gap: CGFloat
    private let variant: InputVariant?
    private let shadow: Bool
    private let unlimitedInput: Bool
    private let changeOnWheel: Bool
    private let disabled: Bool
    private let onChange: ((Double) -> Void)?
    private let onChangeComplete: ((Double) -> Void)?

    @State private var own: Double

    /// - Parameters:
    ///   - value: The value, when you keep it.
    ///   - min: The least value.
    ///   - max: The greatest value.
    ///   - step: What the slider and the field's buttons move it by.
    ///   - size: The field's size; small is narrow and has no buttons.
    ///   - controls: Shows the field's up and down buttons.
    ///   - gap: Between the slider and the field.
    ///   - variant: The field's look.
    ///   - shadow: Lifts the field with a shadow.
    ///   - unlimitedInput: Lets the field take values past `max`; the slider stays at its end.
    ///   - changeOnWheel: Lets the scroll wheel step the focused field.
    ///   - disabled: Stops both.
    ///   - onChange: Called with each new value.
    ///   - onChangeComplete: Called once the slider's thumb is let go or a key moved it.
    public init(
        value: Binding<Double>,
        min: Double = 0,
        max: Double = 100,
        step: Double = 1,
        size: InputSize = .middle,
        controls: Bool = true,
        gap: CGFloat = 16,
        variant: InputVariant? = nil,
        shadow: Bool = false,
        unlimitedInput: Bool = false,
        changeOnWheel: Bool = false,
        disabled: Bool = false,
        onChange: ((Double) -> Void)? = nil,
        onChangeComplete: ((Double) -> Void)? = nil
    ) {
        self.init(
            binding: value, initial: value.wrappedValue, min: min, max: max, step: step, size: size,
            controls: controls, gap: gap, variant: variant, shadow: shadow, unlimitedInput: unlimitedInput,
            changeOnWheel: changeOnWheel, disabled: disabled, onChange: onChange, onChangeComplete: onChangeComplete
        )
    }

    /// A pair that keeps its own value, starting at `defaultValue`, else at `min`.
    public init(
        defaultValue: Double? = nil,
        min: Double = 0,
        max: Double = 100,
        step: Double = 1,
        size: InputSize = .middle,
        controls: Bool = true,
        gap: CGFloat = 16,
        variant: InputVariant? = nil,
        shadow: Bool = false,
        unlimitedInput: Bool = false,
        changeOnWheel: Bool = false,
        disabled: Bool = false,
        onChange: ((Double) -> Void)? = nil,
        onChangeComplete: ((Double) -> Void)? = nil
    ) {
        self.init(
            binding: nil, initial: defaultValue ?? min, min: min, max: max, step: step, size: size,
            controls: controls, gap: gap, variant: variant, shadow: shadow, unlimitedInput: unlimitedInput,
            changeOnWheel: changeOnWheel, disabled: disabled, onChange: onChange, onChangeComplete: onChangeComplete
        )
    }

    private init(
        binding: Binding<Double>?, initial: Double, min: Double, max: Double, step: Double, size: InputSize,
        controls: Bool, gap: CGFloat, variant: InputVariant?, shadow: Bool, unlimitedInput: Bool,
        changeOnWheel: Bool, disabled: Bool, onChange: ((Double) -> Void)?, onChangeComplete: ((Double) -> Void)?
    ) {
        self.binding = binding
        self.min = min
        self.max = max
        self.step = step
        self.size = size
        self.controls = controls
        self.gap = gap
        self.variant = variant
        self.shadow = shadow
        self.unlimitedInput = unlimitedInput
        self.changeOnWheel = changeOnWheel
        self.disabled = disabled
        self.onChange = onChange
        self.onChangeComplete = onChangeComplete
        _own = State(initialValue: initial)
    }

    public var body: some View {
        HStack(spacing: gap) {
            Slider(
                value: Binding(get: { value }, set: set), min: min, max: max, step: step,
                disabled: disabled, onChangeComplete: onChangeComplete
            )
            InputNumber(
                value: Binding(get: { value }, set: { if let new = $0 { set(new) } }),
                min: min,
                max: unlimitedInput ? nil : max,
                step: step > 0 ? step : 1,
                controls: controls && size != .small,
                changeOnWheel: changeOnWheel,
                variant: variant,
                size: size,
                shadow: shadow,
                disabled: disabled
            )
            .frame(width: size == .small ? 48 : 88)
        }
    }

    private var value: Double { binding?.wrappedValue ?? own }

    private func set(_ new: Double) {
        guard new != value else { return }
        if let binding { binding.wrappedValue = new } else { own = new }
        onChange?(new)
    }
}
