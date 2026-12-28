import SwiftUI

// After LobeHub UI's Skeleton (MIT, see LICENSE).

/// How a placeholder moves while it waits.
public enum SkeletonAnimation: String, CaseIterable, Sendable {
    /// Fades to half and back.
    case fade
    /// A light runs across it.
    case sweep
}

/// What a placeholder stands in for.
public enum SkeletonType: String, CaseIterable, Sendable {
    /// One block.
    case block
    /// Lines of text, the last one shorter.
    case text
    /// A picture and three lines in a card.
    case card
    /// Seven bars in a card.
    case chart
}

/// A placeholder's width: points, or a part of the room it is given.
public enum SkeletonLength: Hashable, Sendable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case points(CGFloat)
    /// 1 takes all of it.
    case fraction(CGFloat)

    public init(integerLiteral value: Int) { self = .points(CGFloat(value)) }
    public init(floatLiteral value: Double) { self = .points(CGFloat(value)) }

    func resolve(in room: CGFloat) -> CGFloat {
        switch self {
        case let .points(points): points
        case let .fraction(fraction): room * fraction
        }
    }
}

enum SkeletonMetrics {
    static let radius: CGFloat = 8
    static let smallRadius: CGFloat = 6
    static let cardRadius: CGFloat = 12
    static let cardLines: [CGFloat] = [1.0 / 3, 1, 0.8]
    static let chartBars: [CGFloat] = [0.4, 0.65, 0.5, 0.8, 0.58, 0.9, 0.72]

    /// The width of a line of text: its own, the last one given, or all the room but for a last
    /// line, which is shorter.
    static func width(of row: Int, rows: Int, given: [SkeletonLength]) -> SkeletonLength {
        if let last = given.last { return row < given.count ? given[row] : last }
        return rows > 1 && row == rows - 1 ? .fraction(0.66) : .fraction(1)
    }

    /// A line's height and what is left clear over and under its bar, when a line height is asked for.
    static func line(fontSize: CGFloat, lineHeight: CGFloat) -> (bar: CGFloat, margin: CGFloat) {
        let extra = lineHeight - 1
        return ((fontSize * (1 + extra * 0.5)).rounded(), (fontSize * extra * 0.25).rounded())
    }
}
