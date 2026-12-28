import SwiftUI

/// A row of checkboxes that keeps the values of the checked ones, after LobeHub UI's
/// CheckboxGroup; it wraps when the row runs out of room.
public struct CheckboxGroup: View {
    private let options: [CheckboxGroupOption]
    private let binding: Binding<[String]>?
    private let horizontal: Bool
    private let gap: CGFloat
    private let size: CGFloat
    private let shape: CheckboxShape
    private let onChange: (([String]) -> Void)?

    @State private var local: [String]

    public init(
        options: [CheckboxGroupOption],
        value: Binding<[String]>,
        horizontal: Bool = true,
        gap: CGFloat = 12,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        onChange: (([String]) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        _local = State(initialValue: value.wrappedValue)
        self.horizontal = horizontal
        self.gap = gap
        self.size = size
        self.shape = shape
        self.onChange = onChange
    }

    public init(
        options: [CheckboxGroupOption],
        defaultValue: [String] = [],
        horizontal: Bool = true,
        gap: CGFloat = 12,
        size: CGFloat = 16,
        shape: CheckboxShape = .square,
        onChange: (([String]) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        _local = State(initialValue: defaultValue)
        self.horizontal = horizontal
        self.gap = gap
        self.size = size
        self.shape = shape
        self.onChange = onChange
    }

    public var body: some View {
        Flexbox(horizontal: horizontal, align: .start, gap: gap, wrap: horizontal ? .wrap : .noWrap) {
            ForEach(options) { option in
                Checkbox(
                    isOn: Binding(get: { selection.contains(option.value) }, set: { set(option.value, on: $0) }),
                    size: size,
                    shape: shape,
                    disabled: option.disabled
                ) { ChoiceLabel(title: option.label, description: option.description) }
            }
        }
    }

    private var selection: [String] {
        binding?.wrappedValue ?? local
    }

    private func set(_ value: String, on: Bool) {
        let next = CheckboxMetrics.toggled(selection, value: value, on: on, order: options.map(\.value))
        if let binding { binding.wrappedValue = next } else { local = next }
        onChange?(next)
    }
}
