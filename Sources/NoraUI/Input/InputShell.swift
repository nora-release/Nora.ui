import Hugeicons
import SwiftUI
import ThemeKit

/// How a field is drawn: a filled wash, a bordered surface that lights up when focused, or bare.
/// Left nil, it is `filled` in a dark appearance and `outlined` in a light one.
public enum InputVariant: String, CaseIterable, Sendable {
    case filled, outlined, borderless
}

/// A field's height: 24, 32 or 40 pt.
public enum InputSize: String, CaseIterable, Sendable {
    case small, middle, large
}

/// What sits before or after the text: an icon, a short text such as a unit or a shortcut, or
/// any view. A string literal is a text.
public enum InputSlot: ExpressibleByStringLiteral {
    case icon(Hugeicon)
    case text(String)
    case view(AnyView)

    public init(stringLiteral value: String) {
        self = .text(value)
    }

    /// Any view.
    public static func view(_ content: some View) -> Self {
        .view(AnyView(content))
    }
}

/// The sizes the family shares.
enum InputMetrics {
    static func height(_ size: InputSize) -> CGFloat {
        switch size {
        case .small: 24
        case .middle: 32
        case .large: 40
        }
    }

    static func radius(_ size: InputSize) -> CGFloat {
        switch size {
        case .small: 4
        case .middle: 6
        case .large: 8
        }
    }

    static func fontSize(_ size: InputSize) -> CGFloat {
        switch size {
        case .small: 12
        case .middle: 14
        case .large: 16
        }
    }

    static func padding(_ size: InputSize) -> CGFloat {
        size == .small ? 8 : 12
    }
}

/// The frame every field of the family is drawn in: its fill, its border and the ring it wears
/// while focused, by variant, with its height, corners and type by size.
struct InputShell: ViewModifier {
    let variant: InputVariant?
    let size: InputSize
    let shadow: Bool
    let focused: Bool
    var multiline = false
    var horizontalPadding: CGFloat?
    /// Marks the field as wrong or doubtful, in this colour.
    var mark: Color?

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.formLink) private var formLink
    @Environment(\.isFormTableCell) private var isTableCell

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: InputMetrics.radius(size), style: .continuous)
        content
            .font(.app(size: InputMetrics.fontSize(size)))
            .foregroundStyle(isEnabled ? Color.textPrimary : Color.textQuaternary)
            .padding(.horizontal, horizontalPadding ?? InputMetrics.padding(size))
            .padding(.vertical, multiline ? 8 : 0)
            .frame(minHeight: InputMetrics.height(size))
            .background(shape.fill(fill).opacity(isQuiet ? 0 : 1))
            .overlay(shape.strokeBorder(border, lineWidth: 1).opacity(isQuiet ? 0 : 1))
            .overlay(shape.strokeBorder(errorInk, lineWidth: 1).opacity(isInvalid ? 1 : 0))
            .background(
                shape
                    .stroke((isInvalid ? errorInk : Color.themed { $0.content.primary }).opacity(ringOpacity), lineWidth: 4)
            )
            .shadow(color: .black.opacity(shadow ? 0.12 : 0), radius: 3, y: 2)
            .opacity(isEnabled ? 1 : 0.66)
            .contentShape(shape)
            .onHover { isHovered = $0 }
            .animation(.easeOut(duration: 0.15), value: focused)
            .animation(.easeOut(duration: 0.15), value: isHovered)
    }

    private var resolved: InputVariant {
        variant ?? (colorScheme == .dark ? .filled : .outlined)
    }

    /// Whether it is marked, or the form field it is in has an error to show.
    private var isInvalid: Bool { formLink?.error != nil || mark != nil }

    private var errorInk: Color { mark ?? .themed { $0.status.error } }

    /// In a form list's table the frame shows only in use, so the table reads as one surface.
    private var isQuiet: Bool { isTableCell && !focused && !isHovered && !isInvalid }

    private var hovering: Bool { isHovered && !focused && isEnabled }

    private var fill: Color {
        switch resolved {
        case .filled: hovering ? Color.themed { $0.content.controlHover } : Color.themed { $0.content.controlBackground }
        case .outlined: Color.themed { $0.content.surface }
        case .borderless: .clear
        }
    }

    private var border: Color {
        guard resolved == .outlined else { return .clear }
        if focused { return Color.themed { $0.content.primary } }
        return hovering ? Color.themed { $0.content.strongBorder } : Color.themed { $0.content.border }
    }

    private var ringOpacity: Double {
        focused && (isInvalid || resolved == .outlined) ? 0.18 : 0
    }
}

extension View {
    func inputShell(
        variant: InputVariant?,
        size: InputSize,
        shadow: Bool,
        focused: Bool,
        multiline: Bool = false,
        horizontalPadding: CGFloat? = nil,
        mark: Color? = nil
    ) -> some View {
        modifier(InputShell(
            variant: variant, size: size, shadow: shadow, focused: focused,
            multiline: multiline, horizontalPadding: horizontalPadding, mark: mark
        ))
    }
}

/// A slot's content, in the quiet colour slots take.
struct InputSlotView: View {
    let slot: InputSlot
    let size: InputSize

    var body: some View {
        Group {
            switch slot {
            case let .icon(icon): Icon(icon, size: size == .small ? 14 : 16, color: .textTertiary)
            case let .text(text): SwiftUI.Text(verbatim: text).foregroundStyle(.textTertiary)
            case let .view(view): view
            }
        }
        .fixedSize()
    }
}

/// The round button that empties a field, shown while it has text and is pointed at or focused.
struct InputClearButton: View {
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: action) {
            Icon(.cancel01, size: 10, color: Color.themed { $0.content.surface })
                .frame(width: 16, height: 16)
                .background(Circle().fill(isHovered ? Color.textTertiary : Color.textQuaternary))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { isHovered = $0 }
        .accessibilityLabel("Clear")
    }
}

/// A label above a control that names it, as LobeHub UI's field frame.
struct InputField<Control: View>: View {
    let label: String?
    @ViewBuilder let control: Control

    var body: some View {
        if let label {
            VStack(alignment: .leading, spacing: 6) {
                SwiftUI.Text(verbatim: label)
                    .font(.app(size: 13, weight: .medium))
                    .foregroundStyle(.textSecondary)
                control
            }
            .accessibilityElement(children: .combine)
        } else {
            control
        }
    }
}

/// A placeholder in the quiet colour placeholders take.
func inputPrompt(_ placeholder: String?) -> SwiftUI.Text? {
    placeholder.map { SwiftUI.Text(verbatim: $0).foregroundStyle(.textPlaceholder) }
}

/// Keeps a field's text in a binding when one is given, else in the field.
struct InputValue {
    let binding: Binding<String>?
    let own: Binding<String>

    var text: Binding<String> { binding ?? own }
}
