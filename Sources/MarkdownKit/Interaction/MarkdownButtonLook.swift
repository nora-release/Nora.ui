import AppKit
import ThemeKit

/// How a `MarkdownActionButton` stands out, as the UI library's button variants do.
public enum MarkdownButtonVariant: Sendable {
    case borderless
    case filled
    case outlined
    case primary
    /// A dark pill with a white label, for a button on a picture.
    case overlay
}

/// The UI library's two smaller button sizes.
@MainActor
public enum MarkdownButtonSize {
    case small
    case middle

    public var height: CGFloat { self == .small ? 24 : 32 }
    var padding: CGFloat { self == .small ? 8 : 14 }
    var titleFont: NSFont { .app(ofSize: self == .small ? 12 : 13, weight: .medium) }
    static let gap: CGFloat = 6

    /// How wide a button is that shows `title`, beside an icon that wide.
    public func width(title: String, icon: CGFloat = 0) -> CGFloat {
        let text = title.isEmpty ? 0 : ceil((title as NSString).size(withAttributes: [.font: titleFont]).width)
        return text + icon + (text > 0 && icon > 0 ? Self.gap : 0) + padding * 2
    }
}

enum MarkdownButtonState {
    case rest
    case hover
    case press

    func pick<T>(_ rest: T, _ hover: T, _ press: T) -> T {
        switch self {
        case .rest: rest
        case .hover: hover
        case .press: press
        }
    }
}

/// The colours of a button in one state, resolved in the current drawing appearance.
///
/// A colour absent at rest is there at no opacity rather than clear, which is black: mixed from
/// clear, a wash would pass through a grey that reads as a flash.
@MainActor
struct MarkdownButtonLook: Equatable {
    var fill: NSColor
    var border: NSColor
    var ink: NSColor
    var scale: CGFloat = 1

    static let transparent = MarkdownButtonLook(fill: .clear, border: .clear, ink: .clear)

    private init(fill: NSColor, border: NSColor, ink: NSColor, scale: CGFloat = 1) {
        self.fill = fill
        self.border = border
        self.ink = ink
        self.scale = scale
    }

    init(variant: MarkdownButtonVariant, state: MarkdownButtonState, isActive: Bool, isDestructive: Bool, showsTitle: Bool) {
        let background = MarkdownStyle.controlBackground
        let hover = MarkdownStyle.controlHover
        let press = MarkdownStyle.controlActive
        let text = NSColor.textPrimary
        let iconInk = isDestructive
            ? state.pick(.textTertiary, MarkdownStyle.error, MarkdownStyle.errorActive)
            : state.pick(.textTertiary, .textSecondary, text)
        let fill: NSColor
        var border = Self.faded(press, 0)
        var ink = !showsTitle ? iconInk : isDestructive ? MarkdownStyle.error : text
        switch variant {
        case .borderless:
            let base = state.pick(Self.faded(hover, 0), hover, press)
            fill = isActive ? Self.over(base, hover) : base
        case .filled:
            let base = state.pick(background, hover, press)
            fill = isActive ? Self.over(base, state.pick(hover, hover, press)) : base
        case .outlined:
            let wash = isActive ? state.pick(hover, press, press) : state.pick(Self.faded(background, 0), background, hover)
            fill = Self.over(MarkdownStyle.surface, wash)
            border = Self.over(press, Self.faded(text, state == .rest ? 0 : 0.08))
        case .primary:
            fill = state.pick(MarkdownStyle.primary, .themed { $0.content.primaryHover }, .themed { $0.content.primaryActive })
            ink = MarkdownStyle.primaryText
        case .overlay:
            fill = NSColor.inkBlack.withAlphaComponent(state.pick(0.6, 0.7, 0.8))
            ink = .inkWhite
        }
        self.init(fill: Self.sRGB(fill), border: Self.sRGB(border), ink: Self.sRGB(ink), scale: state == .press ? 0.98 : 1)
    }

    func mixed(with end: Self, amount: CGFloat) -> Self {
        Self(fill: Self.mix(fill, end.fill, amount), border: Self.mix(border, end.border, amount),
             ink: Self.mix(ink, end.ink, amount), scale: scale + (end.scale - scale) * amount)
    }

    private static func sRGB(_ color: NSColor) -> NSColor { color.usingColorSpace(.sRGB) ?? .clear }

    private static func faded(_ color: NSColor, _ opacity: CGFloat) -> NSColor {
        let color = sRGB(color)
        return color.withAlphaComponent(color.alphaComponent * opacity)
    }

    /// `top` laid over `bottom`, as one colour.
    private static func over(_ bottom: NSColor, _ top: NSColor) -> NSColor {
        let (bottom, top) = (sRGB(bottom), sRGB(top))
        let alpha = top.alphaComponent + bottom.alphaComponent * (1 - top.alphaComponent)
        guard alpha > 0 else { return bottom }
        func channel(_ top: CGFloat, _ bottom: CGFloat, _ topAlpha: CGFloat, _ bottomAlpha: CGFloat) -> CGFloat {
            (top * topAlpha + bottom * bottomAlpha * (1 - topAlpha)) / alpha
        }
        let alphas = (top.alphaComponent, bottom.alphaComponent)
        return NSColor(srgbRed: channel(top.redComponent, bottom.redComponent, alphas.0, alphas.1),
                       green: channel(top.greenComponent, bottom.greenComponent, alphas.0, alphas.1),
                       blue: channel(top.blueComponent, bottom.blueComponent, alphas.0, alphas.1), alpha: alpha)
    }

    private static func mix(_ start: NSColor, _ end: NSColor, _ amount: CGFloat) -> NSColor {
        NSColor(srgbRed: start.redComponent + (end.redComponent - start.redComponent) * amount,
                green: start.greenComponent + (end.greenComponent - start.greenComponent) * amount,
                blue: start.blueComponent + (end.blueComponent - start.blueComponent) * amount,
                alpha: start.alphaComponent + (end.alphaComponent - start.alphaComponent) * amount)
    }
}
