import AppKit
import SwiftUI
import ThemeKit

// After LobeHub UI's Slider (MIT, see LICENSE). Its class names and styles
// props belong to the web.

/// A slider: drag the thumb or press the track to choose a value between `min` and `max`. With a
/// label or a unit it shows a row above the track with the current value on the right. The arrow
/// keys move it a step, with Shift or Page Up and Down ten, and Home and End go to the ends.
public struct Slider: View {
    private let binding: Binding<Double>?
    private let min: Double
    private let max: Double
    private let step: Double
    private let largeStep: Double
    private let label: String?
    private let unit: String?
    private let format: ((Double) -> String)?
    private let disabled: Bool
    private let onChange: ((Double) -> Void)?
    private let onChangeComplete: ((Double) -> Void)?
    private var paint: SliderPaint?

    @State private var own: Double
    @State private var hovered = false
    /// From the thumb's centre to where it was taken hold of, so it does not jump to the pointer.
    @State private var grabOffset: CGFloat?
    /// The focus ring shows only once the keys are used, as the web's focus-visible does.
    @State private var usedKeys = false
    @GestureState private var dragging = false
    @FocusState private var focused: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formFieldLabel) private var fieldLabel

    /// - Parameters:
    ///   - value: The value, when you keep it.
    ///   - min: The value at the track's start.
    ///   - max: The value at the track's end.
    ///   - step: What the value moves by, counted from `min`; 0 for any value.
    ///   - largeStep: What Shift with an arrow key, Page Up and Page Down move it by.
    ///   - label: A label above the track, with the current value on the right.
    ///   - unit: What follows the current value, e.g. `%`; shows the value's row even without a label.
    ///   - format: Writes the current value in place of the number and `unit`; shows the value's row even without a label.
    ///   - disabled: Greys the slider out and stops it.
    ///   - onChange: Called with each new value, as it is dragged.
    ///   - onChangeComplete: Called with the value once the thumb is let go or a key moved it.
    public init(
        value: Binding<Double>,
        min: Double = 0,
        max: Double = 100,
        step: Double = 1,
        largeStep: Double = 10,
        label: String? = nil,
        unit: String? = nil,
        format: ((Double) -> String)? = nil,
        disabled: Bool = false,
        onChange: ((Double) -> Void)? = nil,
        onChangeComplete: ((Double) -> Void)? = nil
    ) {
        self.init(
            binding: value, initial: value.wrappedValue, min: min, max: max, step: step, largeStep: largeStep,
            label: label, unit: unit, format: format, disabled: disabled, onChange: onChange, onChangeComplete: onChangeComplete
        )
    }

    /// A slider that keeps its own value, starting at `defaultValue`, else at `min`.
    public init(
        defaultValue: Double? = nil,
        min: Double = 0,
        max: Double = 100,
        step: Double = 1,
        largeStep: Double = 10,
        label: String? = nil,
        unit: String? = nil,
        format: ((Double) -> String)? = nil,
        disabled: Bool = false,
        onChange: ((Double) -> Void)? = nil,
        onChangeComplete: ((Double) -> Void)? = nil
    ) {
        self.init(
            binding: nil, initial: defaultValue ?? min, min: min, max: max, step: step, largeStep: largeStep,
            label: label, unit: unit, format: format, disabled: disabled, onChange: onChange, onChangeComplete: onChangeComplete
        )
    }

    private init(
        binding: Binding<Double>?, initial: Double, min: Double, max: Double, step: Double, largeStep: Double,
        label: String?, unit: String?, format: ((Double) -> String)?, disabled: Bool,
        onChange: ((Double) -> Void)?, onChangeComplete: ((Double) -> Void)?
    ) {
        self.binding = binding
        self.min = min
        self.max = max
        self.step = step
        self.largeStep = largeStep
        self.label = label
        self.unit = unit
        self.format = format
        self.disabled = disabled
        self.onChange = onChange
        self.onChangeComplete = onChangeComplete
        _own = State(initialValue: initial)
    }

    public var body: some View {
        if label != nil || unit != nil || format != nil {
            VStack(alignment: .leading, spacing: 8) {
                header
                control
            }
        } else {
            control
        }
    }

    private var header: some View {
        HStack(spacing: 8) {
            SwiftUI.Text(label ?? "")
                .font(.app(size: 13, weight: .medium))
                .foregroundStyle(.textSecondary)
            Spacer(minLength: 0)
            SwiftUI.Text(valueText)
                .font(.app(size: 13, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(.textPrimary)
        }
        .accessibilityHidden(true)
    }

    private var isOff: Bool { disabled || !isEnabled }

    private var control: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let x = width * SliderMath.fraction(value, min: min, max: max)
            ZStack(alignment: .leading) {
                if let paint {
                    paint.track
                        .clipShape(Capsule())
                        .overlay(Capsule().strokeBorder(Color.themed { $0.content.controlHover }, lineWidth: 1))
                    ColorThumb(color: paint.thumb, ringed: focused && usedKeys)
                        .offset(x: x - ColorThumb.size / 2)
                } else {
                    Capsule()
                        .fill(Color.themed { $0.content.controlHover })
                        .frame(height: SliderMetrics.track)
                    Capsule()
                        .fill(tone)
                        .frame(width: x, height: SliderMetrics.track)
                    SliderThumb(tone: tone, lit: !isOff && (hovered || dragging || (focused && usedKeys)))
                        .onHover { hovered = $0 }
                        .offset(x: x - SliderMetrics.thumb.width / 2)
                }
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle().inset(by: -SliderMetrics.thumb.width / 2))
            .gesture(drag(width: width), including: isOff ? .none : .all)
        }
        .frame(height: height)
        .onHover { inside in
            guard isOff else { return }
            if inside { NSCursor.operationNotAllowed.push() } else { NSCursor.pop() }
        }
        .focusable(!isOff)
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(keys: [.leftArrow, .downArrow, .rightArrow, .upArrow, .pageUp, .pageDown, .home, .end], action: press)
        .onChange(of: focused) { _, now in if !now { usedKeys = false } }
        .onChange(of: dragging) { _, now in if !now { grabOffset = nil } }
        .accessibilityElement()
        .accessibilityLabel(label ?? fieldLabel ?? "")
        .accessibilityValue(valueText)
        .accessibilityAdjustableAction { direction in
            guard !isOff else { return }
            nudge(direction == .increment ? step : -step)
        }
    }

    private var height: CGFloat { paint == nil ? SliderMetrics.height : SliderMetrics.paintedTrack }

    private var value: Double { binding?.wrappedValue ?? own }

    private var valueText: String {
        if let format { return format(value) }
        let number = InputNumberMath.format(value, precision: nil)
        return unit.map { "\(number) \($0)" } ?? number
    }

    private var tone: Color {
        isOff ? .textQuaternary : .themed { $0.content.primary }
    }

    private func drag(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($dragging) { _, dragging, _ in dragging = true }
            .onChanged { gesture in
                if grabOffset == nil {
                    let centre = width * SliderMath.fraction(value, min: min, max: max)
                    let off = gesture.startLocation.x - centre
                    grabOffset = abs(off) <= SliderMetrics.grab ? off : 0
                    focused = true
                }
                let x = gesture.location.x - (grabOffset ?? 0)
                // A press on the thumb that has not moved leaves a value between steps as it is.
                guard grabOffset == 0 || gesture.translation.width != 0 else { return }
                set(SliderMath.value(at: x, width: width, min: min, max: max, step: step))
            }
            .onEnded { _ in onChangeComplete?(value) }
    }

    private func press(_ press: KeyPress) -> KeyPress.Result {
        usedKeys = true
        let arrow = press.modifiers.contains(.shift) ? largeStep : step
        switch press.key {
        case .leftArrow, .downArrow: nudge(-arrow)
        case .rightArrow, .upArrow: nudge(arrow)
        case .pageUp: nudge(largeStep)
        case .pageDown: nudge(-largeStep)
        case .home: finish(min)
        case .end: finish(max)
        default: return .ignored
        }
        return .handled
    }

    private func nudge(_ amount: Double) {
        finish(SliderMath.snapped(value + amount, min: min, max: max, step: step))
    }

    private func finish(_ new: Double) {
        guard new != value else { return }
        set(new)
        onChangeComplete?(new)
    }

    private func set(_ new: Double) {
        guard new != value else { return }
        if let binding { binding.wrappedValue = new } else { own = new }
        onChange?(new)
    }
}

/// A slider drawn as what it chooses, such as the hues: a track of its own and a round thumb.
private struct SliderPaint {
    let track: AnyView
    let thumb: Color
}

extension Slider {
    func painted(thumb: Color, @ViewBuilder track: () -> some View) -> Slider {
        var slider = self
        slider.paint = SliderPaint(track: AnyView(track()), thumb: thumb)
        return slider
    }
}

/// The thumb: an upright pill edged in the surface colour, ringed while pointed at, dragged or
/// moved with the keys.
private struct SliderThumb: View {
    let tone: Color
    let lit: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Capsule()
            .fill(tone)
            // A greyed-out thumb is translucent: this hides the bar's end under it and gives it the bar's shade.
            .background(Capsule().fill(Color.themed { $0.content.controlHover }))
            .background(Capsule().fill(Color.themed { $0.content.surface }))
            .frame(width: SliderMetrics.thumb.width, height: SliderMetrics.thumb.height)
            .overlay {
                // Two rings that fade past each other: one animated between their colours flashes.
                Capsule().inset(by: -1).strokeBorder(Color.themed { $0.content.surface }, lineWidth: 1).opacity(lit ? 0 : 1)
                Capsule().inset(by: -2).strokeBorder(Color.themed { $0.content.primary }.opacity(0.4), lineWidth: 2).opacity(lit ? 1 : 0)
            }
            .contentShape(Rectangle().inset(by: -4))
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: lit)
    }
}
