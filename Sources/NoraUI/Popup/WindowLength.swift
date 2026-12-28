import CoreGraphics

/// A drawer's or modal's width or height: points, a fraction of the window, or points capped at a fraction.
public enum WindowLength: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case points(CGFloat)
    /// This much of the window: 1 fills it.
    case fraction(CGFloat)
    /// CSS's `min(points, fraction of the window)`.
    case capped(CGFloat, fraction: CGFloat)

    public init(integerLiteral value: Int) {
        self = .points(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .points(value)
    }

    /// The length in a window this long.
    func resolve(in available: CGFloat) -> CGFloat {
        switch self {
        case let .points(points): min(points, available)
        case let .fraction(fraction): available * min(1, max(0, fraction))
        case let .capped(points, fraction): min(points, available * fraction, available)
        }
    }

    /// It fills the window, so a drawer drops its radius, edge and shadow.
    var fills: Bool {
        switch self {
        case let .fraction(fraction): fraction >= 1
        case .points, .capped: false
        }
    }
}
