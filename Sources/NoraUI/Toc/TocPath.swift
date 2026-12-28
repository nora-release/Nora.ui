import CoreGraphics
import Foundation

/// A row of a table of contents, as the rail is drawn beside it.
public struct TocPathRow: Hashable, Sendable {
    public var top: CGFloat
    public var bottom: CGFloat
    public var level: TocLevel

    public init(top: CGFloat, bottom: CGFloat, level: TocLevel) {
        self.top = top
        self.bottom = bottom
        self.level = level
    }
}

/// The outline rail of a table of contents, as LobeHub UI's: one line down the rows that steps
/// in beside nested ones, its bends rounded, with how long it is and where each row's stretch
/// of it starts and ends along it.
public struct TocPath: Equatable, Sendable {
    public enum Segment: Equatable, Sendable {
        case move(CGPoint)
        case line(CGPoint)
        case curve(to: CGPoint, control: CGPoint)
    }

    public var segments: [Segment]
    public var length: CGFloat
    public var ranges: [ClosedRange<CGFloat>]

    public static let empty = TocPath(segments: [], length: 0, ranges: [])

    public static let trackX: CGFloat = 1
    public static let nestedTrackX: CGFloat = 13
    static let rowInset: CGFloat = 6
    static let bendRadius: CGFloat = 5
    static let curveSamples = 16

    /// The rail beside `rows`.
    public static func build(_ rows: [TocPathRow]) -> TocPath {
        guard !rows.isEmpty else { return .empty }
        let points = rows.flatMap { row -> [CGPoint] in
            let x = row.level == .h3 ? nestedTrackX : trackX
            return [CGPoint(x: x, y: row.top + rowInset), CGPoint(x: x, y: row.bottom - rowInset)]
        }
        var segments: [Segment] = [.move(points[0])]
        var length: CGFloat = 0
        var cursor = points[0]
        var offsets: [CGFloat] = [0]
        for index in 1 ..< points.count {
            let point = points[index]
            let previous = points[index - 1]
            let next = index + 1 < points.count ? points[index + 1] : nil
            let inX = point.x - previous.x
            let inY = point.y - previous.y
            guard let next, (next.x - point.x) * inY - (next.y - point.y) * inX != 0 else {
                length += hypot(point.x - cursor.x, point.y - cursor.y)
                segments.append(.line(point))
                offsets.append(length)
                cursor = point
                continue
            }
            let inLength = hypot(inX, inY)
            let outX = next.x - point.x
            let outY = next.y - point.y
            let outLength = hypot(outX, outY)
            let radius = min(bendRadius, inLength / 2, outLength / 2)
            let entry = CGPoint(x: point.x - inX / inLength * radius, y: point.y - inY / inLength * radius)
            let exit = CGPoint(x: point.x + outX / outLength * radius, y: point.y + outY / outLength * radius)
            let curve = quadraticLength(entry, point, exit)
            length += hypot(entry.x - cursor.x, entry.y - cursor.y)
            segments.append(.line(round(entry)))
            segments.append(.curve(to: round(exit), control: point))
            offsets.append(length + curve / 2)
            length += curve
            cursor = exit
        }
        let ranges = rows.indices.map { round(offsets[$0 * 2]) ... round(offsets[$0 * 2 + 1]) }
        return TocPath(segments: segments, length: round(length), ranges: ranges)
    }

    /// The rail as SVG path data, as LobeHub UI writes it.
    public var svg: String {
        segments.map { segment in
            switch segment {
            case let .move(point): "M\(Self.text(point.x)) \(Self.text(point.y))"
            case let .line(point): "L\(Self.text(point.x)) \(Self.text(point.y))"
            case let .curve(to, control):
                "Q\(Self.text(control.x)) \(Self.text(control.y)) \(Self.text(to.x)) \(Self.text(to.y))"
            }
        }
        .joined(separator: " ")
    }

    /// The rail to draw.
    public var path: CGPath {
        let path = CGMutablePath()
        for segment in segments {
            switch segment {
            case let .move(point): path.move(to: point)
            case let .line(point): path.addLine(to: point)
            case let .curve(to, control): path.addQuadCurve(to: to, control: control)
            }
        }
        return path
    }

    private static func quadraticLength(_ from: CGPoint, _ control: CGPoint, _ to: CGPoint) -> CGFloat {
        var total: CGFloat = 0
        var previous = from
        for step in 1 ... curveSamples {
            let t = CGFloat(step) / CGFloat(curveSamples)
            let u = 1 - t
            let next = CGPoint(
                x: u * u * from.x + 2 * u * t * control.x + t * t * to.x,
                y: u * u * from.y + 2 * u * t * control.y + t * t * to.y
            )
            total += hypot(next.x - previous.x, next.y - previous.y)
            previous = next
        }
        return total
    }

    private static func round(_ value: CGFloat) -> CGFloat { (value * 100).rounded() / 100 }
    private static func round(_ point: CGPoint) -> CGPoint { CGPoint(x: round(point.x), y: round(point.y)) }

    private static func text(_ value: CGFloat) -> String {
        value == value.rounded() ? String(Int(value)) : String(Double(value))
    }
}
