import Hugeicons
import SwiftUI
import ThemeKit

/// An on/off switch, after LobeHub UI's Switch: a thumb that springs across and widens while
/// pressed, inner icons or text that grow the track, a loading spinner, and an optional label and
/// description in a row beside it.
public struct Switch<Checked: View, Unchecked: View>: View {
    private let binding: Binding<Bool>?
    private let size: SwitchSize
    private let disabled: Bool
    private let loading: Bool
    private let stretchOnPress: Bool
    private let label: String?
    private let description: String?
    private let onChange: ((Bool) -> Void)?
    private let onClick: ((Bool) -> Void)?
    private let checkedChildren: Checked?
    private let uncheckedChildren: Unchecked?

    @State private var local: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.formFieldLabel) private var fieldLabel

    /// A switch whose state lives in `isOn`.
    public init(
        isOn: Binding<Bool>,
        size: SwitchSize = .default,
        disabled: Bool = false,
        loading: Bool = false,
        stretchOnPress: Bool = true,
        label: String? = nil,
        description: String? = nil,
        onChange: ((Bool) -> Void)? = nil,
        onClick: ((Bool) -> Void)? = nil,
        @ViewBuilder checkedChildren: () -> Checked,
        @ViewBuilder uncheckedChildren: () -> Unchecked
    ) {
        binding = isOn
        _local = State(initialValue: isOn.wrappedValue)
        self.size = size
        self.disabled = disabled
        self.loading = loading
        self.stretchOnPress = stretchOnPress
        self.label = label
        self.description = description
        self.onChange = onChange
        self.onClick = onClick
        self.checkedChildren = checkedChildren()
        self.uncheckedChildren = uncheckedChildren()
    }

    /// A switch that keeps its own state, starting at `defaultChecked`.
    public init(
        defaultChecked: Bool = false,
        size: SwitchSize = .default,
        disabled: Bool = false,
        loading: Bool = false,
        stretchOnPress: Bool = true,
        label: String? = nil,
        description: String? = nil,
        onChange: ((Bool) -> Void)? = nil,
        onClick: ((Bool) -> Void)? = nil,
        @ViewBuilder checkedChildren: () -> Checked,
        @ViewBuilder uncheckedChildren: () -> Unchecked
    ) {
        binding = nil
        _local = State(initialValue: defaultChecked)
        self.size = size
        self.disabled = disabled
        self.loading = loading
        self.stretchOnPress = stretchOnPress
        self.label = label
        self.description = description
        self.onChange = onChange
        self.onClick = onClick
        self.checkedChildren = checkedChildren()
        self.uncheckedChildren = uncheckedChildren()
    }

    public var body: some View {
        if label == nil, description == nil {
            control
        } else {
            field
        }
    }

    private var checked: Bool {
        binding?.wrappedValue ?? local
    }

    private var hasChildren: Bool {
        Checked.self != EmptyView.self || Unchecked.self != EmptyView.self
    }

    private func toggle() {
        guard !disabled, !loading, isEnabled else { return }
        let next = !checked
        onClick?(next)
        if let binding {
            binding.wrappedValue = next
        } else {
            local = next
        }
        onChange?(next)
    }

    private var control: some View {
        SwiftUI.Button(action: toggle) {
            EmptyView()
        }
        .buttonStyle(SwitchStyle(
            checked: checked,
            metrics: SwitchMetrics(size: size, stretchOnPress: stretchOnPress),
            disabled: disabled || loading || !isEnabled,
            loading: loading,
            checkedChildren: hasChildren ? checkedChildren : nil,
            uncheckedChildren: hasChildren ? uncheckedChildren : nil
        ))
        .disabled(disabled || loading)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(checked ? "on" : "off")
        .accessibilityLabel(label ?? fieldLabel ?? "")
    }

    private var field: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                if let label {
                    SwiftUI.Text(label)
                        .font(.app(size: 14, weight: .medium))
                        .foregroundStyle(isEnabled ? Color.textPrimary : .textSecondary)
                        .onTapGesture(perform: toggle)
                }
                if let description {
                    SwiftUI.Text(description)
                        .font(.app(size: 12))
                        .foregroundStyle(.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            control
        }
        .frame(maxWidth: .infinity)
    }
}

extension Switch where Checked == EmptyView, Unchecked == EmptyView {
    public init(
        isOn: Binding<Bool>,
        size: SwitchSize = .default,
        disabled: Bool = false,
        loading: Bool = false,
        stretchOnPress: Bool = true,
        label: String? = nil,
        description: String? = nil,
        onChange: ((Bool) -> Void)? = nil,
        onClick: ((Bool) -> Void)? = nil
    ) {
        self.init(
            isOn: isOn, size: size, disabled: disabled, loading: loading, stretchOnPress: stretchOnPress,
            label: label, description: description, onChange: onChange, onClick: onClick,
            checkedChildren: { EmptyView() }, uncheckedChildren: { EmptyView() }
        )
    }

    public init(
        defaultChecked: Bool = false,
        size: SwitchSize = .default,
        disabled: Bool = false,
        loading: Bool = false,
        stretchOnPress: Bool = true,
        label: String? = nil,
        description: String? = nil,
        onChange: ((Bool) -> Void)? = nil,
        onClick: ((Bool) -> Void)? = nil
    ) {
        self.init(
            defaultChecked: defaultChecked, size: size, disabled: disabled, loading: loading,
            stretchOnPress: stretchOnPress, label: label, description: description,
            onChange: onChange, onClick: onClick,
            checkedChildren: { EmptyView() }, uncheckedChildren: { EmptyView() }
        )
    }
}

/// Draws the track, the inner children and the thumb, which reads the press from the button.
private struct SwitchStyle<Checked: View, Unchecked: View>: ButtonStyle {
    let checked: Bool
    let metrics: SwitchMetrics
    let disabled: Bool
    let loading: Bool
    let checkedChildren: Checked?
    let uncheckedChildren: Unchecked?

    func makeBody(configuration: Configuration) -> some View {
        SwitchTrack(
            checked: checked,
            pressed: configuration.isPressed && !disabled,
            metrics: metrics,
            disabled: disabled,
            loading: loading,
            checkedChildren: checkedChildren,
            uncheckedChildren: uncheckedChildren
        )
    }
}

private struct SwitchTrack<Checked: View, Unchecked: View>: View {
    let checked: Bool
    let pressed: Bool
    let metrics: SwitchMetrics
    let disabled: Bool
    let loading: Bool
    let checkedChildren: Checked?
    let uncheckedChildren: Unchecked?

    @State private var hovered = false
    @State private var trackWidth: CGFloat = 0

    var body: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(trackColor)
            Capsule()
                .stroke(Color.inkBlack.opacity(checked ? 0.18 : 0.08), lineWidth: 2)
                .blur(radius: 1)
                .offset(y: 1.5)
                .clipShape(Capsule())
            if checkedChildren != nil || uncheckedChildren != nil {
                children
            }
            thumb
                .padding(.leading, SwitchMetrics.padding)
                .offset(x: metrics.thumbOffset(checked: checked, pressed: pressed, trackWidth: width))
        }
        .frame(width: width, height: metrics.height)
        .clipShape(Capsule())
        .opacity(disabled ? 0.45 : 1)
        .contentShape(Capsule())
        .onHover { inside in
            hovered = inside
            if inside { (disabled ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .animation(SwitchMetrics.spring, value: checked)
        .animation(SwitchMetrics.spring, value: pressed)
        .animation(SwitchMetrics.fade, value: hovered)
    }

    private var width: CGFloat {
        guard checkedChildren != nil || uncheckedChildren != nil else { return metrics.width }
        return max(metrics.textMinWidth, trackWidth)
    }

    private var trackColor: Color {
        let lit = hovered && !disabled
        if checked {
            return lit ? Color.themed { $0.content.primaryHover } : Color.themed { $0.content.primary }
        }
        return lit ? Color.themed { $0.content.controlActive } : Color.themed { $0.content.controlHover }
    }

    /// The inner children, and a hidden copy of both that sizes the track to the longer one.
    private var children: some View {
        ZStack(alignment: .leading) {
            ZStack {
                checkedChildren
                uncheckedChildren
            }
            .hidden()
            .padding(.leading, metrics.textLeading)
            .padding(.trailing, metrics.textTrailing)
            .padding(.horizontal, SwitchMetrics.padding)
            .fixedSize()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { trackWidth = $0 }
            checkedChildren
                .opacity(checked ? 1 : 0)
                .scaleEffect(checked ? 1 : 0.001)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, SwitchMetrics.iconInset)
            uncheckedChildren
                .foregroundStyle(.textTertiary)
                .opacity(checked ? 0 : 1)
                .scaleEffect(checked ? 0.001 : 1)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, SwitchMetrics.iconInset)
        }
        .font(.app(size: metrics.textFont))
        .foregroundStyle(Color.themed { $0.content.layoutBackground })
        .lineLimit(1)
        .animation(SwitchMetrics.fade, value: checked)
    }

    private var thumb: some View {
        Capsule()
            .fill(Color.themed { $0.content.surface })
            .shadow(color: disabled ? .clear : Color.inkBlack.opacity(0.06), radius: 0.5, y: 1)
            .shadow(color: disabled ? .clear : Color.inkBlack.opacity(hovered ? 0.24 : 0.16), radius: hovered ? 7 : 4, y: hovered ? 6 : 3)
            .frame(width: metrics.thumbWidth(pressed: pressed), height: metrics.thumb)
            .overlay {
                if loading {
                    Icon(.loading03, size: .points(metrics.spinner), color: Color.themed { $0.content.primary }, spin: true)
                }
            }
    }
}
