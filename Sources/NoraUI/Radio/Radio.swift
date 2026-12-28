import AppKit
import SwiftUI
import ThemeKit

// After LobeHub UI's Radio and RadioGroup (MIT, see LICENSE): a round dot that
// fills with the primary colour and a small dot when chosen. Its class names belong to the web.

/// A radio: the dot, with a label beside it when it has one. A `RadioGroup` keeps which of its
/// radios is chosen; a radio on its own only draws.
public struct Radio<Label: View>: View {
    let checked: Bool
    let size: CGFloat
    let backgroundColor: Color?
    let disabled: Bool
    let action: () -> Void
    let label: Label?

    /// - Parameters:
    ///   - checked: Whether the dot is filled.
    ///   - size: The dot's side; 16 by default.
    ///   - backgroundColor: The chosen dot's colour in place of the primary one.
    ///   - disabled: Greys the radio out and stops clicks.
    ///   - action: Called when the radio is clicked.
    ///   - label: What sits beside the dot.
    public init(
        checked: Bool,
        size: CGFloat = 16,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        action: @escaping () -> Void = {},
        @ViewBuilder label: () -> Label
    ) {
        self.checked = checked
        self.size = size
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.action = action
        self.label = label()
    }

    @Environment(\.isEnabled) private var isEnabled
    private var isOff: Bool { disabled || !isEnabled }

    public var body: some View {
        Group {
            if let label {
                HStack(alignment: .firstTextBaseline, spacing: RadioMetrics.gap(size: size)) {
                    dot.alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 4.5 }
                    label
                        .font(.app(size: 14))
                        .foregroundStyle(isOff ? Color.textSecondary : .textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                dot
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: choose)
        .onHover { inside in
            if inside { (isOff ? NSCursor.operationNotAllowed : NSCursor.pointingHand).push() } else { NSCursor.pop() }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(checked ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction { if !isOff { action() } }
    }

    private func choose() {
        guard !isOff, !checked else { return }
        action()
    }

    private var dot: some View {
        RadioDot(checked: checked, size: size, backgroundColor: backgroundColor, disabled: isOff)
            .modifier(ChoiceKeys(cornerRadius: size / 2, disabled: isOff, press: choose))
    }
}

public extension Radio where Label == EmptyView {
    /// The dot on its own.
    init(checked: Bool, size: CGFloat = 16, backgroundColor: Color? = nil, disabled: Bool = false, action: @escaping () -> Void = {}) {
        self.checked = checked
        self.size = size
        self.backgroundColor = backgroundColor
        self.disabled = disabled
        self.action = action
        label = nil
    }
}

public extension Radio where Label == SwiftUI.Text {
    /// The dot with a line of text.
    init(
        _ title: String,
        checked: Bool,
        size: CGFloat = 16,
        backgroundColor: Color? = nil,
        disabled: Bool = false,
        action: @escaping () -> Void = {}
    ) {
        self.init(checked: checked, size: size, backgroundColor: backgroundColor, disabled: disabled, action: action) {
            SwiftUI.Text(title)
        }
    }
}

/// The dot: a hairline ring that darkens on hover, filled with the colour and a small dot when chosen.
private struct RadioDot: View {
    let checked: Bool
    let size: CGFloat
    let backgroundColor: Color?
    let disabled: Bool

    @State private var hovered = false

    var body: some View {
        let inner = RadioMetrics.indicator(size: size)
        ZStack {
            Circle().fill(fill)
            Circle().strokeBorder(border, lineWidth: 1)
            if checked {
                Circle()
                    .fill(disabled ? Color.textPrimary : Color.themed { $0.content.layoutBackground })
                    .frame(width: inner, height: inner)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(width: size, height: size)
        .opacity(disabled ? 0.25 : 1)
        .onHover { hovered = $0 }
        .animation(.easeOut(duration: 0.15), value: checked)
        .animation(.easeOut(duration: 0.15), value: hovered)
    }

    private var tone: Color {
        backgroundColor ?? Color.themed { $0.content.primary }
    }

    private var fill: Color {
        if disabled { return Color.themed { $0.content.controlActive } }
        return checked ? tone : Color.themed { $0.content.surface }
    }

    private var border: Color {
        if disabled { return Color.themed { $0.content.controlActive } }
        if checked { return tone }
        return hovered ? Color.themed { $0.content.border } : Color.themed { $0.label.separator }
    }
}
