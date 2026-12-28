import Hugeicons
import SwiftUI
import ThemeKit

// After LobeHub UI's Alert (MIT, see LICENSE): a neutral-first notice whose
// tone colours only its icon and a faint wash, with soft, outlined, plain and callout surfaces,
// an action, a close button and a compact disclosure of diagnostic detail. LobeHub UI's
// deprecated `message`, `filled` and `borderless` names are left out.

/// A notice: an icon in its tone, a title, a description, an action and a close button, and
/// diagnostic detail folded under it.
public struct Alert<Action: View, Extra: View>: View {
    static var radius: CGFloat { 8 }

    let title: String?
    let description: String?
    let type: AlertType
    let variant: AlertVariant
    let banner: Bool
    let closable: Bool
    let closeIcon: Hugeicon?
    let onClose: (() -> Void)?
    let afterClose: (() -> Void)?
    let colorfulText: Bool
    let extraIsolate: Bool
    let detailText: String
    let glass: Bool
    let icon: Hugeicon?
    let showIcon: Bool
    let action: Action
    let extra: Extra

    @State private var closed = false
    @State private var extraExpanded: Bool

    /// - Parameters:
    ///   - title: The notice.
    ///   - description: What it means, under the title.
    ///   - type: Its tone: success, info, warning, error or secondary.
    ///   - variant: soft, outlined, plain or callout.
    ///   - banner: Drops the corners, for a notice across the top of a page.
    ///   - closable: Shows a close button.
    ///   - closeIcon: The close button's icon.
    ///   - onClose: Called when the close button is clicked, before the alert goes.
    ///   - afterClose: Called once the alert has gone.
    ///   - colorfulText: The title takes the tone's colour.
    ///   - extraDefaultExpand: Whether the detail starts unfolded.
    ///   - extraIsolate: Shows the detail as a block of its own under the alert, not folded in it.
    ///   - detailText: The label of the disclosure that folds the detail.
    ///   - glass: Frosts what is behind the alert.
    ///   - icon: The icon in place of the tone's.
    ///   - showIcon: Shows the icon.
    ///   - action: A view at the end, such as an `AlertAction` or a small Button.
    ///   - extra: Diagnostic detail, folded under the alert.
    public init(
        title: String? = nil,
        description: String? = nil,
        type: AlertType = .info,
        variant: AlertVariant = .soft,
        banner: Bool = false,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClose: (() -> Void)? = nil,
        afterClose: (() -> Void)? = nil,
        colorfulText: Bool = false,
        extraDefaultExpand: Bool = false,
        extraIsolate: Bool = false,
        detailText: String = "Show Details",
        glass: Bool = false,
        icon: Hugeicon? = nil,
        showIcon: Bool = true,
        @ViewBuilder action: () -> Action,
        @ViewBuilder extra: () -> Extra
    ) {
        self.title = title
        self.description = description
        self.type = type
        self.variant = variant
        self.banner = banner
        self.closable = closable
        self.closeIcon = closeIcon
        self.onClose = onClose
        self.afterClose = afterClose
        self.colorfulText = colorfulText
        self.extraIsolate = extraIsolate
        self.detailText = detailText
        self.glass = glass
        self.icon = icon
        self.showIcon = showIcon
        self.action = action()
        self.extra = extra()
        _extraExpanded = State(initialValue: extraDefaultExpand)
    }

    /// An action or extra built with `if` is there only while its condition holds.
    var hasAction: Bool {
        Action.self != EmptyView.self && (action as? AlertOptionalView)?.isNone != true
    }

    var hasExtra: Bool {
        Extra.self != EmptyView.self && (extra as? AlertOptionalView)?.isNone != true
    }

    /// The detail is folded into the alert, which draws one surface around both.
    var integratedExtra: Bool {
        hasExtra && !extraIsolate
    }

    var hasDescription: Bool {
        description != nil
    }

    var radius: CGFloat {
        banner ? 0 : Self.radius
    }

    public var body: some View {
        if !closed {
            if !hasExtra {
                root.background { surface(glass: glass) }
            } else if extraIsolate {
                VStack(alignment: .leading, spacing: 8) {
                    root.background { surface(glass: glass) }
                    extra
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    root
                    AlertDetail(label: detailText, plain: variant == .plain, banner: banner, expanded: $extraExpanded) { extra }
                }
                .background { surface(glass: glass, extraPlain: variant == .plain) }
                .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
        }
    }

    // MARK: - Root

    private var root: some View {
        HStack(alignment: hasDescription && variant != .callout ? .top : .center, spacing: variant == .callout ? 12 : 10) {
            if showIcon { iconView }
            content
                .frame(minWidth: variant == .callout ? 160 : 0, maxWidth: .infinity, alignment: .leading)
                .layoutPriority(1)
            if hasAction {
                action
                    .fixedSize()
                    .frame(minHeight: 32)
            }
            if closable { closeButton }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, padding.vertical)
        .padding(.horizontal, padding.horizontal)
    }

    private var padding: (vertical: CGFloat, horizontal: CGFloat) {
        switch variant {
        case .plain: (2, 0)
        case .callout: (14, 16)
        case .soft, .outlined: hasDescription ? (12, 14) : (10, 12)
        }
    }

    private var iconView: some View {
        let size: IconSize = hasDescription && variant != .callout ? 18 : 16
        return Icon(icon ?? (variant == .callout ? .idea01 : type.icon), size: size, color: type.accent)
            .frame(width: variant == .callout ? 32 : nil, height: variant == .callout ? 32 : 20)
            .background {
                if variant == .callout {
                    RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                        .fill(Color.themed { $0.content.controlHover })
                }
            }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                SwiftUI.Text(title)
                    .font(.app(size: 14, weight: .medium))
                    .foregroundStyle(colorfulText ? type.accent : .textPrimary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let description {
                SwiftUI.Text(description)
                    .font(.app(size: 13))
                    .foregroundStyle(.textSecondary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var closeButton: some View {
        AlertCloseButton(icon: closeIcon) {
            onClose?()
            closed = true
            afterClose?()
        }
    }

    // MARK: - Surface

    @ViewBuilder private func surface(glass: Bool, extraPlain: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            if glass { shape.fill(.ultraThinMaterial) }
            switch variant {
            case .soft:
                shape.fill(Color.themed { $0.content.surface })
                shape.fill(type.accent.opacity(type.washOpacity))
                shape.strokeBorder(type.accent.opacity(type.borderOpacity), lineWidth: 1)
            case .outlined:
                shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            case .plain:
                EmptyView()
            case .callout:
                shape.fill(LinearGradient(
                    stops: [
                        .init(color: Color.themed { $0.content.controlBackground }, location: 0),
                        .init(color: Color.themed { $0.content.controlBackground }.opacity(0.5), location: 0.5),
                        .init(color: .clear, location: 1),
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
                shape.strokeBorder(Color.themed { $0.content.border }, lineWidth: 1)
            }
        }
    }
}

extension Alert where Action == EmptyView {
    /// An Alert with no action.
    public init(
        title: String? = nil,
        description: String? = nil,
        type: AlertType = .info,
        variant: AlertVariant = .soft,
        banner: Bool = false,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClose: (() -> Void)? = nil,
        afterClose: (() -> Void)? = nil,
        colorfulText: Bool = false,
        extraDefaultExpand: Bool = false,
        extraIsolate: Bool = false,
        detailText: String = "Show Details",
        glass: Bool = false,
        icon: Hugeicon? = nil,
        showIcon: Bool = true,
        @ViewBuilder extra: () -> Extra
    ) {
        self.init(
            title: title, description: description, type: type, variant: variant, banner: banner,
            closable: closable, closeIcon: closeIcon, onClose: onClose, afterClose: afterClose,
            colorfulText: colorfulText, extraDefaultExpand: extraDefaultExpand, extraIsolate: extraIsolate,
            detailText: detailText, glass: glass, icon: icon, showIcon: showIcon,
            action: { EmptyView() }, extra: extra
        )
    }
}

extension Alert where Extra == EmptyView {
    /// An Alert with no detail.
    public init(
        title: String? = nil,
        description: String? = nil,
        type: AlertType = .info,
        variant: AlertVariant = .soft,
        banner: Bool = false,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClose: (() -> Void)? = nil,
        afterClose: (() -> Void)? = nil,
        colorfulText: Bool = false,
        glass: Bool = false,
        icon: Hugeicon? = nil,
        showIcon: Bool = true,
        @ViewBuilder action: () -> Action
    ) {
        self.init(
            title: title, description: description, type: type, variant: variant, banner: banner,
            closable: closable, closeIcon: closeIcon, onClose: onClose, afterClose: afterClose,
            colorfulText: colorfulText, glass: glass, icon: icon, showIcon: showIcon,
            action: action, extra: { EmptyView() }
        )
    }
}

extension Alert where Action == EmptyView, Extra == EmptyView {
    /// An Alert with no action and no detail.
    public init(
        title: String? = nil,
        description: String? = nil,
        type: AlertType = .info,
        variant: AlertVariant = .soft,
        banner: Bool = false,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClose: (() -> Void)? = nil,
        afterClose: (() -> Void)? = nil,
        colorfulText: Bool = false,
        glass: Bool = false,
        icon: Hugeicon? = nil,
        showIcon: Bool = true
    ) {
        self.init(
            title: title, description: description, type: type, variant: variant, banner: banner,
            closable: closable, closeIcon: closeIcon, onClose: onClose, afterClose: afterClose,
            colorfulText: colorfulText, glass: glass, icon: icon, showIcon: showIcon,
            action: { EmptyView() }, extra: { EmptyView() }
        )
    }
}

/// A view a builder's `if` made, which may hold nothing.
protocol AlertOptionalView {
    var isNone: Bool { get }
}

extension Optional: AlertOptionalView {
    var isNone: Bool {
        self == nil
    }
}
