import SwiftUI
import ThemeKit

/// A set of radios of which one is chosen, after LobeHub UI's RadioGroup: in a row that wraps or
/// a column, as plain dots, pills or cards, with a label above that names it.
public struct RadioGroup: View {
    private let options: [RadioGroupOption]
    private let binding: Binding<String?>?
    private let horizontal: Bool
    private let gap: CGFloat?
    private let label: String?
    private let optionVariant: RadioOptionVariant
    private let size: CGFloat
    private let disabled: Bool
    private let onChange: ((String) -> Void)?

    @State private var local: String?

    /// - Parameters:
    ///   - options: The choices; a string literal is a value that is its own label.
    ///   - value: The chosen value, when you keep it.
    ///   - horizontal: A row that wraps; false stacks the choices.
    ///   - gap: Between choices; 12 in a list, 8 between pills or cards.
    ///   - label: A line above the choices that names the group.
    ///   - optionVariant: Plain dots, pills or cards.
    ///   - size: The dots' side.
    ///   - disabled: Greys out every choice.
    ///   - onChange: Called with the value chosen.
    public init(
        options: [RadioGroupOption],
        value: Binding<String?>,
        horizontal: Bool = true,
        gap: CGFloat? = nil,
        label: String? = nil,
        optionVariant: RadioOptionVariant = .list,
        size: CGFloat = 16,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil
    ) {
        self.options = options
        binding = value
        _local = State(initialValue: value.wrappedValue)
        self.horizontal = horizontal
        self.gap = gap
        self.label = label
        self.optionVariant = optionVariant
        self.size = size
        self.disabled = disabled
        self.onChange = onChange
    }

    /// A group that keeps its own choice, starting at `defaultValue`.
    public init(
        options: [RadioGroupOption],
        defaultValue: String? = nil,
        horizontal: Bool = true,
        gap: CGFloat? = nil,
        label: String? = nil,
        optionVariant: RadioOptionVariant = .list,
        size: CGFloat = 16,
        disabled: Bool = false,
        onChange: ((String) -> Void)? = nil
    ) {
        self.options = options
        binding = nil
        _local = State(initialValue: defaultValue)
        self.horizontal = horizontal
        self.gap = gap
        self.label = label
        self.optionVariant = optionVariant
        self.size = size
        self.disabled = disabled
        self.onChange = onChange
    }

    public var body: some View {
        if let label {
            VStack(alignment: .leading, spacing: 4) {
                SwiftUI.Text(label)
                    .font(.app(size: 13, weight: .medium))
                    .foregroundStyle(.textSecondary)
                group
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(label)
        } else {
            group
        }
    }

    private var group: some View {
        Flexbox(horizontal: horizontal, align: .start, gap: gap ?? RadioMetrics.groupGap(optionVariant), wrap: horizontal ? .wrap : .noWrap) {
            ForEach(options) { option in
                RadioGroupItem(
                    option: option,
                    checked: selection == option.value,
                    variant: optionVariant,
                    size: size,
                    disabled: disabled || option.disabled
                ) { choose(option.value) }
            }
        }
    }

    private var selection: String? {
        binding?.wrappedValue ?? local
    }

    private func choose(_ value: String) {
        guard selection != value else { return }
        if let binding { binding.wrappedValue = value } else { local = value }
        onChange?(value)
    }
}

/// One choice, drawn as the group's variant asks.
private struct RadioGroupItem: View {
    let option: RadioGroupOption
    let checked: Bool
    let variant: RadioOptionVariant
    let size: CGFloat
    let disabled: Bool
    let choose: () -> Void

    var body: some View {
        Radio(checked: checked, size: size, disabled: disabled, action: choose) {
            ChoiceLabel(title: option.label, description: option.description)
        }
        .modifier(RadioItemFrame(variant: variant, checked: checked, hasDescription: option.description != nil))
    }
}

/// The pill's or card's border round a choice, primary when it is chosen.
private struct RadioItemFrame: ViewModifier {
    let variant: RadioOptionVariant
    let checked: Bool
    let hasDescription: Bool

    func body(content: Content) -> some View {
        switch variant {
        case .list:
            content
        case .pills:
            content
                .padding(.vertical, 4)
                .padding(.horizontal, 12)
                .overlay(Capsule().strokeBorder(border, lineWidth: 1))
                .contentShape(Capsule())
                .animation(.easeOut(duration: 0.15), value: checked)
        case .cards:
            content
                .padding(12)
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(border, lineWidth: 1))
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .animation(.easeOut(duration: 0.15), value: checked)
        }
    }

    private var border: Color {
        checked ? Color.themed { $0.content.primary } : Color.themed { $0.label.separator }
    }
}
