import Hugeicons
import SwiftUI
import ThemeKit

/// A checkbox with an optional label, after LobeHub UI's Checkbox: square or round, any size, an
/// indeterminate minus, and a colour of its own when checked.
public struct Checkbox<Label: View>: View {
    private let binding: Binding<Bool>?
    private let indeterminate: Bool
    private let size: CGFloat
    private let shape: CheckboxShape
    private let backgroundColor: Color?
    private let disabled: Bool
    private let onChange: ((Bool) -> Void)?
    private let label: Label?

    @State private var local: Bool
    @Environment(\.isEnabled) private var isEnabled

    public init(
        isOn: Binding<Bool>,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        binding = isOn
        _local = State(initialValue: isOn.wrappedValue)
        self.indeterminate = indeterminate
        self.size = size
        self.shape = shape
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.onChange = onChange
        self.label = label()
    }

    public init(
        defaultChecked: Bool = false,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        binding = nil
        _local = State(initialValue: defaultChecked)
        self.indeterminate = indeterminate
        self.size = size
        self.shape = shape
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.onChange = onChange
        self.label = label()
    }

    private var isOff: Bool { disabled || !isEnabled }

    public var body: some View {
        if let label {
            HStack(alignment: .firstTextBaseline, spacing: CheckboxMetrics.gap(size: size)) {
                box.alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4.5 }
                label
                    .font(.app(size: 14))
                    .foregroundStyle(isOff ? Color.textSecondary : .textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: toggle)
            .onHover { inside in
                if inside { (isOff ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
            }
        } else {
            box
                .contentShape(Rectangle())
                .onTapGesture(perform: toggle)
        }
    }

    private var checked: Bool {
        binding?.wrappedValue ?? local
    }

    private func toggle() {
        guard !isOff else { return }
        let next = !checked
        if let binding { binding.wrappedValue = next } else { local = next }
        onChange?(next)
    }

    private var box: some View {
        CheckboxBox(
            on: checked || indeterminate,
            indeterminate: indeterminate,
            size: size,
            shape: shape,
            backgroundColor: backgroundColor,
            disabled: isOff
        )
        .modifier(ChoiceKeys(cornerRadius: CheckboxMetrics.radius(size: size, shape: shape), disabled: isOff, press: toggle))
        .accessibilityElement()
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(indeterminate ? "mixed" : checked ? "on" : "off")
        .accessibilityAction { toggle() }
    }
}

extension Checkbox where Label == SwiftUI.Text {
    public init(
        _ title: String,
        isOn: Binding<Bool>,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil
    ) {
        self.init(
            isOn: isOn, indeterminate: indeterminate, size: size, shape: shape,
            backgroundColor: backgroundColor, disabled: disabled, onChange: onChange
        ) { SwiftUI.Text(title) }
    }

    public init(
        _ title: String,
        defaultChecked: Bool = false,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil
    ) {
        self.init(
            defaultChecked: defaultChecked, indeterminate: indeterminate, size: size, shape: shape,
            backgroundColor: backgroundColor, disabled: disabled, onChange: onChange
        ) { SwiftUI.Text(title) }
    }
}

extension Checkbox where Label == EmptyView {
    /// A box with no label.
    public init(
        isOn: Binding<Bool>,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil
    ) {
        binding = isOn
        _local = State(initialValue: isOn.wrappedValue)
        self.indeterminate = indeterminate
        self.size = size
        self.shape = shape
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.onChange = onChange
        label = nil
    }

    public init(
        defaultChecked: Bool = false,
        indeterminate: Bool = false,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        onChange: ((Bool) -> Void)? = nil
    ) {
        binding = nil
        _local = State(initialValue: defaultChecked)
        self.indeterminate = indeterminate
        self.size = size
        self.shape = shape
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.onChange = onChange
        label = nil
    }
}

/// The box: a hairline border that darkens on hover, filled with the colour and a mark when on.
private struct CheckboxBox: View {
    let on: Bool
    let indeterminate: Bool
    let size: CGFloat
    let shape: CheckboxShape
    let backgroundColor: Color?
    let disabled: Bool

    @State private var hovered = false

    var body: some View {
        let box = RoundedRectangle(cornerRadius: CheckboxMetrics.radius(size: size, shape: shape), style: .continuous)
        let mark = CheckboxMetrics.mark(size: size, shape: shape)
        ZStack {
            box.fill(fill)
            box.strokeBorder(border, lineWidth: 1)
            if on {
                Icon(
                    indeterminate ? .minusSign : .tick02,
                    size: .custom(size: mark, strokeWidth: 3),
                    color: disabled ? .textPrimary : Color.themed { $0.content.layoutBackground }
                )
                .transition(.opacity)
            }
        }
        .frame(width: size, height: size)
        .opacity(disabled ? 0.25 : 1)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: on)
        .animation(.easeOut(duration: 0.15), value: hovered)
    }

    private var tone: Color {
        backgroundColor ?? Color.themed { $0.content.primary }
    }

    private var fill: Color {
        if disabled { return Color.themed { $0.content.controlActive } }
        return on ? tone : Color.themed { $0.content.surface }
    }

    private var border: Color {
        if disabled { return Color.themed { $0.content.controlActive } }
        if on { return tone }
        return hovered ? Color.themed { $0.content.border } : Color.themed { $0.label.separator }
    }
}
