import SwiftUI
import ThemeKit

/// A bar or a ring.
public enum ProgressType: String, CaseIterable, Sendable {
    case line
    case circle
}

/// The shape of a line progress.
public enum ProgressVariant: String, CaseIterable, Sendable {
    /// A label and value row above a thin track, an optional caption under it.
    case line
    /// Independent cells, as many as `segments`.
    case segments
    /// A meter: a filled pill and a remaining pill split by a small gap.
    case inset
}

/// The bar's colour; success and exception show a check or a cross, active shimmers.
public enum ProgressStatus: String, CaseIterable, Sendable {
    case normal
    case active
    case success
    case exception

    var color: Color {
        switch self {
        case .normal: .themed { $0.content.primary }
        case .active: .hueBlue
        case .success: .themed { $0.status.success }
        case .exception: .themed { $0.status.error }
        }
    }
}

/// A preset size, or points: the track height of a line, the diameter of a circle.
public enum ProgressSize: Sendable, Hashable, ExpressibleByIntegerLiteral, ExpressibleByFloatLiteral {
    case small
    case middle
    case large
    case points(CGFloat)

    public init(integerLiteral value: Int) {
        self = .points(CGFloat(value))
    }

    public init(floatLiteral value: Double) {
        self = .points(value)
    }

    /// The thin track of the line variant: 2, 4 or 6 points.
    var lineHeight: CGFloat {
        switch self {
        case .small: 2
        case .middle: 4
        case .large: 6
        case let .points(points): points
        }
    }

    /// The segments and inset tracks: 4, 8 or 12 points.
    var blockHeight: CGFloat {
        switch self {
        case .small: 4
        case .middle: 8
        case .large: 12
        case let .points(points): points
        }
    }

    /// A ring's diameter: 20, 40 or 72 points.
    var diameter: CGFloat {
        switch self {
        case .small: 20
        case .middle: 40
        case .large: 72
        case let .points(points): points
        }
    }

    /// A ring's thickness when none is given: 2, 3 or 4 points, 3/40 of a given diameter.
    var defaultStroke: CGFloat {
        switch self {
        case .small: 2
        case .middle: 3
        case .large: 4
        case let .points(points): max(2, (points * 3 / 40).rounded())
        }
    }

    /// The size of the percent in a ring: nothing under 40 points.
    var circleInfoFontSize: CGFloat? {
        switch self {
        case .small: nil
        case .middle: 12
        case .large: 17
        case let .points(points): points >= 40 ? (points * 0.15 + 6).rounded() : nil
        }
    }
}

/// The numbers a Progress draws from its percent.
enum ProgressMath {
    static func clamp(_ percent: Double) -> Double {
        min(100, max(0, percent))
    }

    /// LobeHub UI's `${percent}%`: no trailing zeros.
    static func defaultFormat(_ percent: Double) -> String {
        let rounded = (percent * 100).rounded() / 100
        return rounded == rounded.rounded() ? "\(Int(rounded))%" : "\(rounded)%"
    }

    static func filledSegments(_ segments: Int, percent: Double) -> Int {
        Int((Double(segments) * percent / 100).rounded())
    }

    /// A ring's radius: half a stroke inside the edge when it has the default stroke, at the edge
    /// when it was given one.
    static func ringRadius(diameter: CGFloat, stroke: CGFloat, strokeGiven: Bool) -> CGFloat {
        strokeGiven ? (diameter - stroke) / 2 : diameter / 2 - stroke
    }
}
