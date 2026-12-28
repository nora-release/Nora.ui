import AppKit
import Hugeicons
import SwiftUI
import ThemeKit

/// A button after LobeHub UI's: eight variants, three sizes, three shapes, an icon on either
/// side, a loader that takes the icon's place, and red for any variant.
///
/// Write it `NoraUI.Button`: in a file that imports SwiftUI too, a plain `Button` whose arguments
/// fit this one's is this one.
public struct Button<Label: View>: View {
    private let variant: ButtonVariant
    private let size: ButtonSize
    private let shape: ButtonShape
    private let icon: Hugeicon?
    private let iconPosition: ButtonIconPosition
    private let danger: Bool
    private let disabled: Bool
    private let loading: Bool
    private let block: Bool
    private let href: URL?
    private let action: () -> Void
    private let label: Label
    private var split = ButtonSplit()

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.dropdownMenuTrigger) private var dropdownMenuTrigger

    public init(
        variant: ButtonVariant = .outline,
        size: ButtonSize = .middle,
        shape: ButtonShape = .default,
        icon: Hugeicon? = nil,
        iconPosition: ButtonIconPosition = .start,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        block: Bool = false,
        href: URL? = nil,
        action: @escaping () -> Void = {},
        @ViewBuilder label: () -> Label
    ) {
        self.variant = variant
        self.size = size
        self.shape = shape
        self.icon = icon
        self.iconPosition = iconPosition
        self.danger = danger
        self.disabled = disabled
        self.loading = loading
        self.block = block
        self.href = href
        self.action = action
        self.label = label()
    }

    public var body: some View {
        SwiftUI.Button(action: press) {
            ButtonContent(
                icon: icon,
                iconPosition: iconPosition,
                loading: loading,
                hasLabel: hasLabel,
                fontSize: size.fontSize,
                label: label
            )
        }
        .buttonStyle(ButtonLook(
            appearance: ButtonAppearance(variant: variant, danger: danger),
            size: size,
            shape: shape,
            block: block,
            iconOnly: !hasLabel,
            isInteractive: isEnabled && !disabled && !loading,
            flatEdges: split.flatEdges,
            sharedInteraction: split.sharedInteraction,
            report: split.report
        ))
        .disabled(disabled)
        .accessibilityAddTraits(href == nil ? [] : .isLink)
    }

    /// This button as one half of a split button.
    func splitHalf(_ split: ButtonSplit) -> Self {
        var half = self
        half.split = split
        return half
    }

    private var hasLabel: Bool {
        Label.self != EmptyView.self
    }

    private func press() {
        guard !loading else { return }
        action()
        if let href { NSWorkspace.shared.open(href) }
        dropdownMenuTrigger?()
    }
}

public extension Button where Label == SwiftUI.Text {
    /// A button with a title.
    init(
        _ title: String,
        variant: ButtonVariant = .outline,
        size: ButtonSize = .middle,
        shape: ButtonShape = .default,
        icon: Hugeicon? = nil,
        iconPosition: ButtonIconPosition = .start,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        block: Bool = false,
        href: URL? = nil,
        action: @escaping () -> Void = {}
    ) {
        self.init(
            variant: variant, size: size, shape: shape, icon: icon, iconPosition: iconPosition,
            danger: danger, disabled: disabled, loading: loading, block: block, href: href,
            action: action
        ) {
            SwiftUI.Text(title)
        }
    }
}

public extension Button where Label == EmptyView {
    /// A button that is only its icon, or only its loader: as wide as it is tall.
    init(
        icon: Hugeicon? = nil,
        variant: ButtonVariant = .outline,
        size: ButtonSize = .middle,
        shape: ButtonShape = .default,
        danger: Bool = false,
        disabled: Bool = false,
        loading: Bool = false,
        href: URL? = nil,
        action: @escaping () -> Void = {}
    ) {
        self.init(
            variant: variant, size: size, shape: shape, icon: icon, danger: danger,
            disabled: disabled, loading: loading, href: href, action: action
        ) {
            EmptyView()
        }
    }
}

// MARK: Content

/// The icon and the label. With an icon, the loader takes the icon's place, so the button's
/// width never moves; without one, the loader grows a slot of its own beside the label.
struct ButtonContent<Label: View>: View {
    let icon: Hugeicon?
    let iconPosition: ButtonIconPosition
    let loading: Bool
    let hasLabel: Bool
    let fontSize: CGFloat
    let label: Label

    var body: some View {
        HStack(spacing: 0) {
            if iconPosition == .start { mark }
            if hasLabel { title }
            if iconPosition == .end { mark }
        }
        .animation(.timingCurve(0.22, 1, 0.36, 1, duration: 0.3), value: loading)
    }

    /// A label of its own may hold icons, so it lines its text up itself.
    @ViewBuilder private var title: some View {
        if icon != nil, Label.self == SwiftUI.Text.self {
            label.lineLimit(1).besideIcon(size: fontSize)
        } else {
            label.lineLimit(1)
        }
    }

    /// There only while it loads: one that turned unseen would keep the whole window redrawing.
    @ViewBuilder private var spinner: some View {
        if loading {
            ButtonSpinner().transition(.scale(scale: 0.5).combined(with: .opacity))
        }
    }

    @ViewBuilder private var mark: some View {
        if let icon {
            ZStack {
                Icon(icon, size: .small)
                    .opacity(loading ? 0 : 1)
                    .scaleEffect(loading ? 0.5 : 1)
                    // The label says what the button does; the icon would only read out its name.
                    .accessibilityHidden(true)
                spinner
            }
            .frame(width: 14, height: 14)
            .padding(iconPosition == .start ? .trailing : .leading, hasLabel ? 6 : 0)
        } else {
            let shows = loading || !hasLabel
            ZStack { spinner }
                .frame(width: shows ? 12 : 0, height: 12)
                .padding(iconPosition == .start ? .trailing : .leading, shows && hasLabel ? 6 : 0)
        }
    }
}

/// A ring with a gap that turns once every 0.6 seconds.
struct ButtonSpinner: View {
    @State private var turning = false

    var body: some View {
        Circle()
            .trim(from: 0, to: 0.75)
            .stroke(.foreground, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
            .frame(width: 12, height: 12)
            .rotationEffect(.degrees(turning ? 360 : 0))
            .animation(.linear(duration: 0.6).repeatForever(autoreverses: false), value: turning)
            .onAppear { turning = true }
    }
}

// MARK: Look

/// The surface, border, text colour and press of each variant, as LobeHub UI draws them.
struct ButtonLook: ButtonStyle {
    let appearance: ButtonAppearance
    let size: ButtonSize
    let shape: ButtonShape
    let block: Bool
    let iconOnly: Bool
    let isInteractive: Bool
    /// The corners a split button squares off where its halves meet.
    var flatEdges: Edge.Set = []
    /// The state a split button's halves share, so both light up together.
    var sharedInteraction: ButtonInteraction?
    /// Told the state the pointer puts this button in, for a split button to share.
    var report: (@MainActor (ButtonInteraction) -> Void)?

    func makeBody(configuration: Configuration) -> some View {
        ButtonLookBody(look: self, configuration: configuration)
    }
}

/// Whether the pointer is over a button, or pressing it.
enum ButtonInteraction: Int, Comparable {
    case rest
    case hover
    case press

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

/// How a split button draws one of its halves.
struct ButtonSplit {
    var flatEdges: Edge.Set = []
    var sharedInteraction: ButtonInteraction?
    var report: (@MainActor (ButtonInteraction) -> Void)?
}

private struct ButtonLookBody: View {
    let look: ButtonLook
    let configuration: ButtonStyleConfiguration

    @State private var isHovered = false

    var body: some View {
        configuration.label
            .font(.app(size: look.size.fontSize, weight: .medium))
            .foregroundStyle(palette.ink)
            .padding(.horizontal, horizontalPadding)
            .frame(width: isSquare ? look.size.height : nil, height: look.size.height)
            .frame(maxWidth: look.block ? .infinity : nil)
            .background {
                outline.fill(palette.fill)
                outline.fill(palette.wash)
            }
            .overlay { border }
            .contentShape(outline)
            .opacity(look.isInteractive ? 1 : 0.5)
            .scaleEffect(configuration.isPressed && look.isInteractive ? 0.98 : 1)
            .animation(.spring(response: 0.18, dampingFraction: 0.75), value: configuration.isPressed)
            .animation(.timingCurve(0.32, 0.72, 0, 1, duration: 0.16), value: interaction)
            .onHover { isHovered = $0 }
            .onChange(of: ownInteraction) { _, state in look.report?(state) }
            .allowsHitTesting(look.isInteractive)
    }

    private var interaction: ButtonInteraction {
        look.sharedInteraction ?? ownInteraction
    }

    private var ownInteraction: ButtonInteraction {
        guard look.isInteractive else { return .rest }
        if configuration.isPressed { return .press }
        return isHovered ? .hover : .rest
    }

    private var palette: ButtonPalette {
        ButtonPalette(appearance: look.appearance, interaction: interaction)
    }

    private var isSquare: Bool {
        look.iconOnly || look.shape == .circle
    }

    private var horizontalPadding: CGFloat {
        isSquare || look.appearance.isFlush ? 0 : look.size.paddingInline
    }

    private var outline: UnevenRoundedRectangle {
        let radius: CGFloat = switch look.shape {
        case .default: look.size.cornerRadius
        case .circle, .round: look.size.height / 2
        }
        let leading = look.flatEdges.contains(.leading) ? 0 : radius
        let trailing = look.flatEdges.contains(.trailing) ? 0 : radius
        return UnevenRoundedRectangle(
            topLeadingRadius: leading,
            bottomLeadingRadius: leading,
            bottomTrailingRadius: trailing,
            topTrailingRadius: trailing,
            style: .continuous
        )
    }

    @ViewBuilder private var border: some View {
        let style = StrokeStyle(lineWidth: 1, dash: look.appearance.variant == .dashed ? [3, 3] : [])
        outline.strokeBorder(palette.border, style: style)
        outline.strokeBorder(palette.borderWash, style: style)
    }
}

/// The colours of one variant in one state.
///
/// Each is animated from state to state, and SwiftUI mixes a colour and its alpha apart: from clear,
/// which is black, or between an opaque and a translucent colour, it passes through a grey that
/// reads as a flash. So a colour absent at rest is there at no opacity, and a border grows stronger
/// by a wash over it.
struct ButtonPalette {
    let fill: Color
    /// A wash laid over the fill, as an outlined button's hover is laid over its surface.
    let wash: Color
    let border: Color
    /// A wash laid over the border, which strengthens it under the pointer.
    let borderWash: Color
    let ink: Color

    init(appearance: ButtonAppearance, interaction: ButtonInteraction) {
        let colors = appearance.danger
            ? Self.danger(appearance.variant, interaction)
            : Self.neutral(appearance.variant, interaction)
        fill = colors.fill
        wash = colors.wash
        border = colors.border
        borderWash = Color.textPrimary.opacity(Self.strengthensBorder(appearance) && interaction != .rest ? 0.08 : 0)
        ink = colors.ink
    }

    /// A red border grows stronger by its own opacity instead.
    private static func strengthensBorder(_ appearance: ButtonAppearance) -> Bool {
        !appearance.danger && (appearance.variant == .outline || appearance.variant == .dashed)
    }

    private typealias Colors = (fill: Color, wash: Color, border: Color, ink: Color)

    private static func neutral(_ variant: ButtonVariant, _ state: ButtonInteraction) -> Colors {
        switch variant {
        case .primary, .destructive:
            let fill: Color = pick(state, rest: .themed { $0.content.primary }, hover: .themed { $0.content.primaryHover }, press: .themed { $0.content.primaryActive })
            return (fill, .clear, .clear, .themed { $0.content.primaryText })
        case .secondary:
            return (pick(state, rest: .controlBackground, hover: .controlHover, press: .controlActive), .clear, .clear, .textPrimary)
        case .outline, .dashed:
            let wash: Color = pick(state, rest: .controlBackground.opacity(0), hover: .controlBackground, press: .controlHover)
            return (.surface, wash, .controlActive, .textPrimary)
        case .ghost:
            return (pick(state, rest: .controlHover.opacity(0), hover: .controlHover, press: .controlActive), .clear, .clear, .textPrimary)
        case .text:
            return (.clear, .clear, .clear, state == .rest ? .textSecondary : .textPrimary)
        case .link:
            return (.clear, .clear, .clear, state == .rest ? .themed { $0.status.link } : .themed { $0.status.linkHover })
        }
    }

    private static func danger(_ variant: ButtonVariant, _ state: ButtonInteraction) -> Colors {
        let error = Color.themed { $0.status.error }
        switch variant {
        case .primary, .destructive:
            let fill: Color = state == .press ? .themed { $0.status.errorActive } : error
            return (fill, .inkWhite.opacity(state == .hover ? 0.12 : 0), .clear, .themed { $0.window.background })
        case .secondary:
            return (error.opacity(pick(state, rest: 0.12, hover: 0.18, press: 0.22)), .clear, .clear, error)
        case .outline, .dashed:
            let wash = error.opacity(pick(state, rest: 0, hover: 0.08, press: 0.14))
            return (.surface, wash, error.opacity(state == .rest ? 0.4 : 0.65), error)
        case .ghost:
            return (error.opacity(pick(state, rest: 0, hover: 0.1, press: 0.16)), .clear, .clear, error)
        case .text, .link:
            return (.clear, .clear, .clear, state == .rest ? error : error.opacity(0.88))
        }
    }

    private static func pick<T>(_ state: ButtonInteraction, rest: T, hover: T, press: T) -> T {
        switch state {
        case .rest: rest
        case .hover: hover
        case .press: press
        }
    }
}

private extension Color {
    static let controlBackground = Color.themed { $0.content.controlBackground }
    static let controlHover = Color.themed { $0.content.controlHover }
    static let controlActive = Color.themed { $0.content.controlActive }
    static let surface = Color.themed { $0.content.surface }
}
