import Hugeicons
import SwiftUI
import ThemeKit

/// A small coloured label for a status or a category, after LobeHub UI's Tag.
public struct Tag<Label: View>: View {
    private let color: TagColor?
    private let variant: TagVariant
    private let size: TagSize
    private let shape: TagShape
    private let icon: Hugeicon?
    private let closable: Bool
    private let closeIcon: Hugeicon?
    private let onClick: (() -> Void)?
    private let onClose: (() -> Void)?
    private let label: Label

    @State private var visible = true
    @State private var closeHovered = false
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.self) private var environment

    public init(
        color: TagColor? = nil,
        variant: TagVariant = .filled,
        size: TagSize = .middle,
        shape: TagShape = .normal,
        icon: Hugeicon? = nil,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClick: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil,
        @ViewBuilder label: () -> Label
    ) {
        self.color = color
        self.variant = variant
        self.size = size
        self.shape = shape
        self.icon = icon
        self.closable = closable
        self.closeIcon = closeIcon
        self.onClick = onClick
        self.onClose = onClose
        self.label = label()
    }

    public var body: some View {
        if visible {
            let colors = colors
            let radius = shape == .round ? size.height / 2 : size.radius
            HStack(spacing: 4.8) {
                if let icon {
                    Icon(icon, size: 14)
                }
                label
                    .lineLimit(1)
                if closable {
                    closeButton
                }
            }
            .font(.app(size: 12))
            .foregroundStyle(colors.text)
            .padding(.horizontal, size.paddingInline(shape))
            .frame(height: size.height)
            .background(RoundedRectangle(cornerRadius: radius, style: .continuous).fill(colors.background))
            .overlay {
                if variant == .outlined {
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .strokeBorder(colors.border, lineWidth: 1)
                }
            }
            .fixedSize()
            .contentShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .onTapGesture { onClick?() }
            .onHover { inside in
                guard onClick != nil else { return }
                if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
            }
        }
    }

    private var closeButton: some View {
        SwiftUI.Button {
            onClose?()
            visible = false
        } label: {
            Icon(closeIcon ?? .cancel01, size: 10, color: closeHovered ? .textPrimary : .textTertiary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { closeHovered = $0 }
        .accessibilityLabel("Close")
    }

    private struct Colors {
        var text: Color
        var background: Color
        var border: Color
    }

    /// LobeHub UI's fillTertiary for a hue: a faint tint in light themes, a stronger one in dark.
    private var tint: Double {
        colorScheme == .dark ? 0.2 : 0.08
    }

    private var colors: Colors {
        guard let color else { return neutral }
        if let tone = color.tone {
            return tinted(tone)
        }
        guard case let .custom(custom) = color else { return neutral }
        return painted(custom)
    }

    private var neutral: Colors {
        let fill = Color.themed { $0.content.controlBackground }
        switch variant {
        case .filled, .solid:
            return Colors(text: .textSecondary, background: fill, border: .clear)
        case .outlined:
            return Colors(text: .textSecondary, background: Color.themed { $0.content.surface }, border: Color.themed { $0.content.border })
        case .borderless:
            return Colors(text: .textSecondary, background: .clear, border: .clear)
        }
    }

    private func tinted(_ tone: Color) -> Colors {
        switch variant {
        case .solid:
            Colors(text: readable(on: tone), background: tone, border: tone)
        case .borderless:
            Colors(text: tone, background: .clear, border: .clear)
        case .filled, .outlined:
            Colors(text: tone, background: tone.opacity(tint), border: tone.opacity(tint))
        }
    }

    private func painted(_ custom: Color) -> Colors {
        let border = Color.themed { $0.content.border }
        let onColor = Color.themed { $0.content.layoutBackground }
        switch variant {
        case .solid:
            return Colors(text: readable(on: custom), background: custom, border: custom)
        case .borderless:
            return Colors(text: custom, background: .clear, border: .clear)
        case .filled, .outlined:
            return Colors(text: onColor, background: custom, border: border)
        }
    }

    private func readable(on color: Color) -> Color {
        TagReadable.text(on: color, in: environment)
    }
}

public extension Tag where Label == SwiftUI.Text {
    /// A tag that reads a string.
    init(
        _ title: String,
        color: TagColor? = nil,
        variant: TagVariant = .filled,
        size: TagSize = .middle,
        shape: TagShape = .normal,
        icon: Hugeicon? = nil,
        closable: Bool = false,
        closeIcon: Hugeicon? = nil,
        onClick: (() -> Void)? = nil,
        onClose: (() -> Void)? = nil
    ) {
        self.init(
            color: color, variant: variant, size: size, shape: shape, icon: icon,
            closable: closable, closeIcon: closeIcon, onClick: onClick, onClose: onClose
        ) {
            SwiftUI.Text(title)
        }
    }
}
