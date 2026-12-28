import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

public enum ActionIconVariant: String, CaseIterable, Sendable {
    case borderless
    case filled
    case outlined

    /// The button variant each is drawn as.
    var buttonVariant: ButtonVariant {
        switch self {
        case .borderless: .ghost
        case .filled: .secondary
        case .outlined: .outline
        }
    }

    /// The surface a group of these sits on.
    var blockVariant: BlockVariant {
        switch self {
        case .borderless: .borderless
        case .filled: .filled
        case .outlined: .outlined
        }
    }
}

/// Which edge a borderless action icon pulls out by its icon's inset.
public enum ActionIconOutdent: String, CaseIterable, Sendable {
    case start
    case end
}

/// An action icon's size: a preset, the icon's size in points (the square is 1.8 times it), or
/// the square's size and corners given outright.
public enum ActionIconSize: Hashable, Sendable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case small
    case middle
    case large
    case points(CGFloat)
    case custom(blockSize: CGFloat? = nil, borderRadius: CGFloat? = nil, size: CGFloat? = nil)

    public init(integerLiteral value: Int) {
        self = .points(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .points(CGFloat(value))
    }

    /// The square's side.
    var blockSize: CGFloat {
        switch self {
        case .small: 24
        case .middle: 36
        case .large: 44
        case let .points(size): size * 1.8
        case let .custom(blockSize, _, _): blockSize ?? 36
        }
    }

    var borderRadius: CGFloat {
        switch self {
        case .small: 4
        case .middle: 6
        case .large: 8
        case .points: (blockSize / 6).rounded(.down)
        case let .custom(_, borderRadius, _): borderRadius ?? 6
        }
    }

    /// The icon's side.
    var glyph: CGFloat {
        switch self {
        case .small: 14
        case .middle: 20
        case .large: 24
        case let .points(size): size
        case let .custom(_, _, size): size ?? 24
        }
    }

    /// The space between the square's edge and the icon, which `outdent` takes back.
    var outdent: CGFloat {
        switch self {
        case .small: 5
        case .middle: 8
        case .large: 10
        case let .points(size): size * 0.4
        case .custom: max(0, (blockSize - glyph) / 2)
        }
    }
}

/// A compact icon button after LobeHub UI's ActionIcon: size presets, three variants, an
/// active and a danger state, a loader, and a tooltip.
public struct ActionIcon: View {
    private let icon: Hugeicon?
    private var image: NSImage?
    private var custom: AnyView?
    private let title: String?
    private let variant: ActionIconVariant
    private let size: ActionIconSize
    private let active: Bool
    private let danger: Bool
    private let disabled: Bool
    private let loading: Bool
    private let glass: Bool
    private let shadow: Bool
    private let spin: Bool
    private let color: Color?
    private let outdent: ActionIconOutdent?
    private let tooltipPlacement: TooltipPlacement?
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dropdownMenuTrigger) private var dropdownMenuTrigger
    @Environment(\.dropdownMenuIsOpen) private var dropdownMenuIsOpen

    public init(
        icon: Hugeicon?,
        title: String? = nil,
        variant: ActionIconVariant = .borderless,
        size: ActionIconSize = .middle,
        active: Bool = false,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        glass: Bool = false,
        shadow: Bool = false,
        spin: Bool = false,
        color: Color? = nil,
        outdent: ActionIconOutdent? = nil,
        tooltipPlacement: TooltipPlacement? = nil,
        action: @escaping () -> Void = {}
    ) {
        self.icon = icon
        self.title = title
        self.variant = variant
        self.size = size
        self.active = active
        self.danger = danger
        self.disabled = disabled
        self.loading = loading
        self.glass = glass
        self.shadow = shadow
        self.spin = spin
        self.color = color
        self.outdent = outdent
        self.tooltipPlacement = tooltipPlacement
        self.action = action
    }

    /// An icon that is a picture, such as a provider's logo, in its own colours unless it is a template.
    public init(
        image: NSImage,
        title: String? = nil,
        variant: ActionIconVariant = .borderless,
        size: ActionIconSize = .middle,
        active: Bool = false,
        disabled: Bool = false,
        tooltipPlacement: TooltipPlacement? = nil,
        action: @escaping () -> Void = {}
    ) {
        self.init(
            icon: nil, title: title, variant: variant, size: size, active: active, disabled: disabled,
            tooltipPlacement: tooltipPlacement, action: action
        )
        self.image = image
    }

    /// An icon that is a view of your own, such as a plugin's icon or a progress ring, drawn in the
    /// foreground colour the button gives it.
    public init(
        title: String,
        variant: ActionIconVariant = .borderless,
        size: ActionIconSize = .middle,
        active: Bool = false,
        disabled: Bool = false,
        color: Color? = nil,
        tooltipPlacement: TooltipPlacement? = nil,
        action: @escaping () -> Void = {},
        @ViewBuilder glyph: () -> some View
    ) {
        self.init(
            icon: nil, title: title, variant: variant, size: size, active: active, disabled: disabled,
            color: color, tooltipPlacement: tooltipPlacement, action: action
        )
        custom = AnyView(glyph())
    }

    public var body: some View {
        SwiftUI.Button(action: press) {
            ActionIconGlyph(icon: icon, image: image, custom: custom, glyph: size.glyph, loading: loading, spin: spin)
        }
        .buttonStyle(ActionIconLook(
            variant: variant,
            size: size,
            active: active || dropdownMenuIsOpen,
            danger: danger,
            glass: glass,
            shadow: shadow,
            color: color,
            isInteractive: isEnabled && !disabled && !loading
        ))
        .disabled(disabled)
        .tooltip(title, placement: tooltipPlacement)
        .accessibilityLabel(title ?? icon?.rawValue ?? "")
        .padding(outdentEdge, -outdentAmount)
    }

    private var outdentAmount: CGFloat {
        guard variant == .borderless, outdent != nil else { return 0 }
        return size.outdent
    }

    private var outdentEdge: Edge.Set {
        outdent == .end ? .trailing : .leading
    }

    private func press() {
        guard !loading else { return }
        action()
        dropdownMenuTrigger?()
    }
}

/// The icon, which a loader takes the place of, turning when `spin` is on.
private struct ActionIconGlyph: View {
    let icon: Hugeicon?
    let image: NSImage?
    let custom: AnyView?
    let glyph: CGFloat
    let loading: Bool
    let spin: Bool

    var body: some View {
        ZStack {
            if let icon {
                Icon(icon, size: .points(glyph), spin: spin)
                    .opacity(loading ? 0 : 1)
                    .scaleEffect(loading ? 0.5 : 1)
            } else if let image {
                SwiftUI.Image(nsImage: image)
                    .renderingMode(image.isTemplate ? .template : .original)
                    .resizable()
                    .scaledToFit()
                    .frame(width: glyph, height: glyph)
                    .opacity(loading ? 0 : 1)
            } else if let custom {
                custom.opacity(loading ? 0 : 1)
            }
            // There only while it loads, as a button's.
            if loading {
                ButtonSpinner().transition(.scale(scale: 0.5).combined(with: .opacity))
            }
        }
        .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.18), value: loading)
    }
}

/// The square, drawn as the button variant it maps to, with the icon in tertiary text that
/// darkens under the pointer.
private struct ActionIconLook: ButtonStyle {
    let variant: ActionIconVariant
    let size: ActionIconSize
    let active: Bool
    let danger: Bool
    let glass: Bool
    let shadow: Bool
    let color: Color?
    let isInteractive: Bool

    func makeBody(configuration: Configuration) -> some View {
        ActionIconLookBody(look: self, configuration: configuration)
    }
}

private struct ActionIconLookBody: View {
    let look: ActionIconLook
    let configuration: ButtonStyleConfiguration

    @State private var isHovered = false

    var body: some View {
        configuration.label
            .foregroundStyle(ink)
            .frame(width: look.size.blockSize, height: look.size.blockSize)
            .background {
                if look.glass { shape.fill(.ultraThinMaterial) }
                shape.fill(palette.fill)
                shape.fill(activeFill ?? palette.wash)
            }
            .overlay {
                shape.strokeBorder(palette.border, lineWidth: 1)
                shape.strokeBorder(palette.borderWash, lineWidth: 1)
            }
            .shadow(color: look.shadow ? Color.themed { $0.content.border } : .clear, radius: 1.5, y: 1)
            .contentShape(shape)
            .opacity(look.isInteractive ? 1 : 0.5)
            .scaleEffect(configuration.isPressed && look.isInteractive ? 0.98 : 1)
            .animation(.spring(response: 0.18, dampingFraction: 0.75), value: configuration.isPressed)
            .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: interaction)
            .onHover { isHovered = $0 }
            .allowsHitTesting(look.isInteractive)
    }

    /// A full circle has plain corners: the border of a continuous one breaks where its sides meet.
    private var shape: RoundedRectangle {
        let isRound = look.size.borderRadius * 2 >= look.size.blockSize
        return RoundedRectangle(cornerRadius: look.size.borderRadius, style: isRound ? .circular : .continuous)
    }

    private var interaction: ButtonInteraction {
        guard look.isInteractive else { return .rest }
        if configuration.isPressed { return .press }
        return isHovered ? .hover : .rest
    }

    private var palette: ButtonPalette {
        ButtonPalette(
            appearance: ButtonAppearance(variant: look.variant.buttonVariant, danger: look.danger),
            interaction: interaction
        )
    }

    /// An active icon keeps a fill, which darkens as a filled one is pressed or an outlined one
    /// is under the pointer.
    private var activeFill: Color? {
        guard look.active else { return nil }
        let secondary = Color.themed { $0.content.controlHover }
        let fill = Color.themed { $0.content.controlActive }
        return switch look.variant {
        case .borderless: secondary
        case .filled: interaction == .press ? fill : secondary
        case .outlined: interaction == .rest ? secondary : fill
        }
    }

    private var ink: Color {
        if let color = look.color { return color }
        if look.danger {
            let error = Color.themed { $0.status.error }
            return switch interaction {
            case .rest: error.opacity(0.66)
            case .hover: error
            case .press: .themed { $0.status.errorActive }
            }
        }
        return switch interaction {
        case .rest: .textTertiary
        case .hover: .textSecondary
        case .press: .textPrimary
        }
    }
}
