import Hugeicons
import SwiftUI

/// A predefined icon size, or a size of its own, as LobeHub UI's IconSize takes them.
public enum IconSize: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    /// 14 pt.
    case small
    /// 20 pt.
    case middle
    /// 24 pt.
    case large
    /// A side of this many points, with the default stroke.
    case points(CGFloat)
    /// A side and a stroke width in the icon's 24-unit grid; an absolute stroke width is in
    /// points at any side.
    case custom(size: CGFloat = 24, strokeWidth: CGFloat = IconSize.defaultStrokeWidth, absoluteStrokeWidth: Bool = false)

    /// The stroke Hugeicons are drawn with, on their 24-unit grid.
    public static let defaultStrokeWidth: CGFloat = 1.5

    public init(integerLiteral value: Int) {
        self = .points(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .points(CGFloat(value))
    }

    /// The icon's side in points.
    public var side: CGFloat {
        switch self {
        case .small: 14
        case .middle: 20
        case .large: 24
        case let .points(side): side
        case let .custom(size, _, _): size
        }
    }

    /// How much thicker than the collection's own the strokes are drawn.
    var strokeScale: CGFloat {
        guard case let .custom(_, strokeWidth, false) = self else { return 1 }
        return strokeWidth / Self.defaultStrokeWidth
    }

    /// The usual stroke's width in points at any side, when it is absolute.
    var absoluteStrokeWidth: CGFloat? {
        guard case let .custom(_, strokeWidth, true) = self else { return nil }
        return strokeWidth
    }

    /// The usual stroke on the icon's 24-unit grid.
    var gridStrokeWidth: CGFloat { lineWidth * 24 / side }

    /// The usual stroke in points at `side`.
    public var lineWidth: CGFloat {
        switch self {
        case let .custom(_, strokeWidth, true): strokeWidth
        case let .custom(size, strokeWidth, false): strokeWidth * size / 24
        default: Self.defaultStrokeWidth * side / 24
        }
    }
}

/// What every icon inside an `IconProvider` takes unless it says otherwise.
public struct IconConfig: Sendable {
    public var size: IconSize?
    public var color: Color?
    public var fill: Color?
    public var spin: Bool?

    public init(size: IconSize? = nil, color: Color? = nil, fill: Color? = nil, spin: Bool? = nil) {
        self.size = size
        self.color = color
        self.fill = fill
        self.spin = spin
    }
}

extension EnvironmentValues {
    @Entry var iconConfig = IconConfig()
}

/// Gives every `Icon` inside it the config's size, colour, fill and spin.
public struct IconProvider<Content: View>: View {
    private let config: IconConfig
    private let content: Content

    public init(config: IconConfig = IconConfig(), @ViewBuilder content: () -> Content) {
        self.config = config
        self.content = content()
    }

    public var body: some View {
        content.environment(\.iconConfig, config)
    }
}

/// A Hugeicon, sized and stroked as LobeHub UI's Icon draws Lucide's, in the foreground colour
/// unless given one.
public struct Icon: View {
    private let icon: Hugeicon
    private let size: IconSize?
    private let color: Color?
    private let fill: Color?
    private let spin: Bool?

    @Environment(\.iconConfig) private var config

    public init(_ icon: Hugeicon, size: IconSize? = nil, color: Color? = nil, fill: Color? = nil, spin: Bool? = nil) {
        self.icon = icon
        self.size = size
        self.color = color
        self.fill = fill
        self.spin = spin
    }

    public var body: some View {
        let size = size ?? config.size ?? .middle
        let ink = color ?? config.color
        HugeiconView(
            icon,
            ink: ink.map(AnyShapeStyle.init),
            fill: (fill ?? config.fill).map(AnyShapeStyle.init),
            strokeScale: size.strokeScale,
            strokeWidth: size.absoluteStrokeWidth
        )
        .frame(width: size.side, height: size.side)
        .modifier(IconSpin(isOn: spin ?? config.spin ?? false))
    }
}

/// A turn every second while on, as LobeHub UI's `spin`.
struct IconSpin: ViewModifier {
    let isOn: Bool

    @State private var turning = false

    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(turning ? 360 : 0))
            .animation(turning ? .linear(duration: 1).repeatForever(autoreverses: false) : .default, value: turning)
            .onAppear { turning = isOn }
            .onChange(of: isOn) { _, isOn in turning = isOn }
    }
}
