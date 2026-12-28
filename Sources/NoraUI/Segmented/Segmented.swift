import SwiftUI
import ThemeKit

// After LobeHub UI's Segmented (MIT, see LICENSE): one choice in a track, with
// a card that slides to it. Its class names and form name belong to the web.

/// One choice of several shown side by side, the chosen one on a card that slides between them.
/// Choosing the current one again does nothing.
public struct Segmented<Value: Hashable & Sendable>: View {
    private let options: [SegmentedOption<Value>]
    private let binding: Binding<Value>?
    private let label: String?
    private let size: SegmentedSize
    private let variant: SegmentedVariant
    private let block: Bool
    private let glass: Bool
    private let shadow: Bool
    private let vertical: Bool
    private let disabled: Bool
    private let styles: SegmentedStyles
    private let onChange: ((Value) -> Void)?

    @State private var own: Value?
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formFieldLabel) private var fieldLabel

    /// - Parameters:
    ///   - options: The choices.
    ///   - value: The chosen value, when you keep it.
    ///   - label: A field label above the control; it names the group for assistive apps.
    ///   - size: Small, middle or large.
    ///   - variant: A filled or an outlined track.
    ///   - block: Fills the width, the options sharing it evenly.
    ///   - glass: Blurs what is behind the track.
    ///   - shadow: A shadow under the track.
    ///   - vertical: Stacks the options.
    ///   - disabled: Stops every option.
    ///   - styles: Measures of your own for the parts.
    ///   - onChange: Called with a new choice.
    public init(
        options: [SegmentedOption<Value>],
        value: Binding<Value>,
        label: String? = nil,
        size: SegmentedSize = .middle,
        variant: SegmentedVariant = .filled,
        block: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        vertical: Bool = false,
        disabled: Bool = false,
        styles: SegmentedStyles = SegmentedStyles(),
        onChange: ((Value) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        self.label = label
        self.size = size
        self.variant = variant
        self.block = block
        self.glass = glass
        self.shadow = shadow
        self.vertical = vertical
        self.disabled = disabled
        self.styles = styles
        self.onChange = onChange
        _own = State(initialValue: value.wrappedValue)
    }

    /// A control that keeps its own choice, starting at `defaultValue`, or at none.
    public init(
        options: [SegmentedOption<Value>],
        defaultValue: Value? = nil,
        label: String? = nil,
        size: SegmentedSize = .middle,
        variant: SegmentedVariant = .filled,
        block: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        vertical: Bool = false,
        disabled: Bool = false,
        styles: SegmentedStyles = SegmentedStyles(),
        onChange: ((Value) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        self.label = label
        self.size = size
        self.variant = variant
        self.block = block
        self.glass = glass
        self.shadow = shadow
        self.vertical = vertical
        self.disabled = disabled
        self.styles = styles
        self.onChange = onChange
        _own = State(initialValue: defaultValue)
    }

    public var body: some View {
        if let label {
            VStack(alignment: .leading, spacing: 6) {
                SwiftUI.Text(verbatim: label)
                    .font(.app(size: 13, weight: .medium))
                    .foregroundStyle(.textSecondary)
                    .accessibilityHidden(true)
                control.accessibilityLabel(label)
            }
        } else if let fieldLabel {
            control.accessibilityLabel(fieldLabel)
        } else {
            control
        }
    }

    private var control: some View {
        SegmentedRoot(
            selection: (binding?.wrappedValue ?? own).map { AnyHashable($0) }, variant: variant, block: block, glass: glass,
            shadow: shadow, vertical: vertical, disabled: disabled || !isEnabled, styles: styles, select: select
        ) {
            ForEach(options, id: \.value) { option in
                SegmentedItem(value: option.value, size: size, disabled: option.disabled, title: option.title) {
                    if let icon = option.icon {
                        Icon(icon, size: .points((styles.itemFontSize ?? size.fontSize) + 1))
                    }
                    if let label = option.label {
                        SwiftUI.Text(verbatim: label)
                    }
                }
            }
        }
    }

    private func select(_ value: AnyHashable) {
        guard let new = value.base as? Value else { return }
        if let binding { binding.wrappedValue = new } else { own = new }
        onChange?(new)
    }
}
