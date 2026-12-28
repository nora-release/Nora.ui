import CoreGraphics

/// A spinner's side, after LobeHub UI's SpinSize: 14, 20 or 32 points, or any.
public enum SpinSize: Hashable, Sendable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case small
    case middle
    case large
    case points(CGFloat)

    public init(integerLiteral value: Int) {
        self = .points(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .points(CGFloat(value))
    }

    public var side: CGFloat {
        switch self {
        case .small: 14
        case .middle: 20
        case .large: 32
        case let .points(points): points
        }
    }
}

/// What a spinner draws: the turning loader, or the network for waiting on a model or agent.
public enum SpinVariant: String, CaseIterable, Sendable {
    case `default`
    /// Nodes in three layers pulse, and particles flow between them.
    case network
}

enum SpinMetrics {
    /// The progress ring on a 24-point grid: radius 9, stroke 2.5.
    static func ring(_ side: CGFloat) -> (radius: CGFloat, line: CGFloat) {
        (side * 9 / 24, side * 2.5 / 24)
    }

    /// The line of the loader that turns round a mark, and the mark's side.
    static func orbitLine(_ side: CGFloat) -> CGFloat { side * 1.5 / 20 }
    static func mark(_ side: CGFloat) -> CGFloat { side * 11 / 20 }

    static func clamped(_ percent: Double) -> Double {
        min(100, max(0, percent))
    }
}

/// The network glyph on its 100-unit grid, and where each part is at a moment.
enum SpinNetwork {
    static let unit: CGFloat = 25
    static let cycle = 2.0

    /// Nine nodes, three layers of three.
    static let nodes: [CGPoint] = (0 ..< 3).flatMap { layer in
        (0 ..< 3).map { row in CGPoint(x: unit + CGFloat(layer) * unit, y: unit + CGFloat(row) * unit) }
    }

    /// Every node joined to every node of the next layer.
    static let lines: [(CGPoint, CGPoint)] = (0 ..< 2).flatMap { layer in
        (0 ..< 3).flatMap { from in
            (0 ..< 3).map { to in
                (CGPoint(x: unit + CGFloat(layer) * unit, y: unit + CGFloat(from) * unit),
                 CGPoint(x: unit + CGFloat(layer + 1) * unit, y: unit + CGFloat(to) * unit))
            }
        }
    }

    /// A node or particle never draws smaller than `floor` points, however small the glyph.
    static func minimum(_ units: CGFloat, side: CGFloat, floor: CGFloat) -> CGFloat {
        max(units, floor * 100 / side)
    }

    /// How far through its loop a part is that starts `delay` seconds late, 0 to 1.
    static func phase(_ time: Double, delay: Double = 0, cycle: Double = cycle) -> Double {
        let t = (time - delay).truncatingRemainder(dividingBy: cycle)
        return (t < 0 ? t + cycle : t) / cycle
    }

    /// Up from `low` to 1 and back again over one loop, eased as CSS's `ease`.
    static func pulse(_ phase: Double, low: Double) -> Double {
        let half = phase < 0.5 ? phase * 2 : (1 - phase) * 2
        return low + (1 - low) * ease(half)
    }

    /// CSS's `ease`, cubic-bezier(0.25, 0.1, 0.25, 1).
    static func ease(_ x: Double) -> Double {
        var t = x
        for _ in 0 ..< 8 {
            let bx = bezier(t, 0.25, 0.25) - x
            let d = derivative(t, 0.25, 0.25)
            if abs(d) < 1e-6 { break }
            t -= bx / d
        }
        return bezier(min(1, max(0, t)), 0.1, 1)
    }

    private static func bezier(_ t: Double, _ p1: Double, _ p2: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t
    }

    private static func derivative(_ t: Double, _ p1: Double, _ p2: Double) -> Double {
        let u = 1 - t
        return 3 * u * u * p1 + 6 * u * t * (p2 - p1) + 3 * t * t * (1 - p2)
    }
}
