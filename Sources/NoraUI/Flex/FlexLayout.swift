import SwiftUI

/// Which way a `Flexbox` lays out its views, as LobeHub UI's `FlexDirection`.
public enum FlexDirection: String, CaseIterable, Sendable {
    case vertical
    case verticalReverse = "vertical-reverse"
    case horizontal
    case horizontalReverse = "horizontal-reverse"

    var isHorizontal: Bool { self == .horizontal || self == .horizontalReverse }
    var isReversed: Bool { self == .verticalReverse || self == .horizontalReverse }
}

/// Where a `Flexbox` puts its views across its axis, as LobeHub UI's `ContentPosition`.
public enum FlexAlign: String, CaseIterable, Sendable {
    case start
    case center
    case end
    /// Each view takes the whole width (or height) across the axis, when it can grow.
    case stretch
    /// Views in a row line up on their first line's baseline.
    case baseline
}

/// How a `Flexbox` spreads its views along its axis, as CSS's `justify-content`.
public enum FlexJustify: String, CaseIterable, Sendable {
    case start
    case center
    case end
    case spaceBetween = "space-between"
    case spaceAround = "space-around"
    case spaceEvenly = "space-evenly"
}

/// Whether a `Flexbox` starts another line when its views do not fit, as CSS's `flex-wrap`.
public enum FlexWrap: String, CaseIterable, Sendable {
    case noWrap = "nowrap"
    case wrap
    /// Lines run the other way: the first at the end across the axis.
    case wrapReverse = "wrap-reverse"
}

/// How much of a `Flexbox`'s room a view takes beyond its own size, as CSS's `flex` grow factor.
struct FlexGrow: LayoutValueKey {
    static let defaultValue: CGFloat = 0
}

public extension View {
    /// Takes a share of the room its `Flexbox` has left, as CSS's `flex: <grow>`: views with
    /// `flex(1)` split it evenly, a view with `flex(2)` takes twice as much.
    func flex(_ grow: CGFloat) -> some View {
        layoutValue(key: FlexGrow.self, value: grow)
    }
}

/// CSS's flexbox, as a SwiftUI layout: views go along the main axis at their own size, `gap`
/// apart, shrinking when they do not fit and growing by their `flex`, onto more lines when it
/// wraps, spread by `justify` and placed across by `align`.
struct FlexLayout: Layout {
    var direction: FlexDirection = .vertical
    var align: FlexAlign = .stretch
    var justify: FlexJustify = .start
    var wrap: FlexWrap = .noWrap
    var gap: CGFloat = 0
    /// Its width, `.infinity` for all that is offered; with none it takes all the width offered,
    /// as a block does, and its views' width when asked how wide it would like to be.
    var width: CGFloat?
    /// Its height, `.infinity` for all that is offered; with none, its views' height.
    var height: CGFloat?
    /// Whether it is only as wide as its lines when more is offered, as CSS's `inline-flex`.
    var hugs = false

    /// What rounding may add to views that fit.
    private static let slack: CGFloat = 0.01

    struct Item {
        var index: Int
        var main: CGFloat
        var cross: CGFloat
        var baseline: CGFloat
    }

    struct Line {
        var items: [Item]
        var cross: CGFloat
    }

    struct Arrangement {
        var size: CGSize
        var frames: [CGRect]
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        arrange(proposal, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let arrangement = arrange(ProposedViewSize(bounds.size), subviews, fixed: bounds.size)
        for (index, frame) in arrangement.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    // MARK: Arranging

    private var horizontal: Bool { direction.isHorizontal }

    private func main(_ size: CGSize) -> CGFloat { horizontal ? size.width : size.height }
    private func cross(_ size: CGSize) -> CGFloat { horizontal ? size.height : size.width }

    private func proposal(main: CGFloat?, cross: CGFloat?) -> ProposedViewSize {
        horizontal ? ProposedViewSize(width: main, height: cross) : ProposedViewSize(width: cross, height: main)
    }

    private func finite(_ value: CGFloat?) -> CGFloat? {
        guard let value, value.isFinite else { return nil }
        return value
    }

    /// Lays the views out in `proposal`, or in exactly `fixed` when placing them.
    func arrange(_ proposal: ProposedViewSize, _ subviews: Subviews, fixed: CGSize? = nil) -> Arrangement {
        let own = ownSize(proposal)
        let target = fixed ?? CGSize(width: own.width ?? .nan, height: own.height ?? .nan)
        let offeredMain = finite(main(target))
        let offeredCross = finite(cross(target))

        var lines = breakLines(subviews, room: offeredMain, crossRoom: offeredCross)
        for index in lines.indices {
            lines[index] = fit(lines[index], subviews, room: offeredMain, crossRoom: offeredCross)
        }

        let contentMain = lines.map { lineMain($0) }.max() ?? 0
        let contentCross = lines.map(\.cross).reduce(0, +) + gap * CGFloat(max(lines.count - 1, 0))
        let content = horizontal
            ? CGSize(width: contentMain, height: contentCross)
            : CGSize(width: contentCross, height: contentMain)
        let width = hugs ? content.width : own.width ?? content.width
        let size = fixed ?? CGSize(width: width, height: own.height ?? content.height)
        return Arrangement(size: size, frames: place(lines, in: size))
    }

    /// The size it takes whatever its views need, in each direction that has one.
    func ownSize(_ proposal: ProposedViewSize) -> (width: CGFloat?, height: CGFloat?) {
        let offeredWidth = finite(proposal.width)
        let offeredHeight = finite(proposal.height)
        let width: CGFloat? = switch width {
        case let .some(value) where value.isInfinite: offeredWidth
        case let .some(value): value
        case nil: offeredWidth
        }
        let height: CGFloat? = switch height {
        case let .some(value) where value.isInfinite: offeredHeight
        case let .some(value): value
        case nil: nil
        }
        return (width, height)
    }

    /// The views in order, measured at their own size along the main axis and broken into lines
    /// where they would not fit when the layout wraps.
    private func breakLines(_ subviews: Subviews, room: CGFloat?, crossRoom: CGFloat?) -> [Line] {
        var lines: [Line] = []
        var current: [Item] = []
        var used: CGFloat = 0
        for index in subviews.indices {
            let item = measure(subviews[index], index: index, main: nil, crossRoom: crossRoom)
            let needed = current.isEmpty ? item.main : used + gap + item.main
            if wrap != .noWrap, let room, !current.isEmpty, needed > room + Self.slack {
                lines.append(Line(items: current, cross: 0))
                current = [item]
                used = item.main
            } else {
                current.append(item)
                used = needed
            }
        }
        if !current.isEmpty { lines.append(Line(items: current, cross: 0)) }
        if wrap == .wrapReverse { lines.reverse() }
        return lines
    }

    /// A view's size across the axis: all the room when it stretches, else its own, but no more
    /// than the room, as CSS shrinks an item to fit.
    private func measure(_ subview: LayoutSubview, index: Int, main: CGFloat?, crossRoom: CGFloat?) -> Item {
        var dimensions = subview.dimensions(in: proposal(main: main, cross: align == .stretch ? crossRoom : nil))
        if align != .stretch, let crossRoom, cross(CGSize(width: dimensions.width, height: dimensions.height)) > crossRoom {
            dimensions = subview.dimensions(in: proposal(main: main, cross: crossRoom))
        }
        let size = CGSize(width: dimensions.width, height: dimensions.height)
        let baseline = horizontal ? dimensions[VerticalAlignment.firstTextBaseline] : 0
        return Item(index: index, main: self.main(size), cross: cross(size), baseline: baseline)
    }

    private func lineMain(_ line: Line) -> CGFloat {
        line.items.map(\.main).reduce(0, +) + gap * CGFloat(max(line.items.count - 1, 0))
    }

    /// Grows the views that take a share of the room left, or shrinks them all in step when
    /// they do not fit, then measures each again at the size it got: one that will not grow or
    /// shrink that far keeps its own size, and the line runs past its end, as in CSS.
    private func fit(_ line: Line, _ subviews: Subviews, room: CGFloat?, crossRoom: CGFloat?) -> Line {
        var items = line.items
        let grows = items.map { subviews[$0.index][FlexGrow.self] }
        let totalGrow = grows.reduce(0, +)
        if let room {
            let gaps = gap * CGFloat(max(items.count - 1, 0))
            if totalGrow > 0 {
                let fixedMain = zip(items, grows).filter { $0.1 == 0 }.map(\.0.main).reduce(0, +)
                let free = max(room - gaps - fixedMain, 0)
                for index in items.indices where grows[index] > 0 {
                    items[index].main = free * grows[index] / totalGrow
                }
            } else {
                let total = items.map(\.main).reduce(0, +)
                let over = total + gaps - room
                if over > Self.slack, total > 0 {
                    for index in items.indices {
                        items[index].main = max(items[index].main - over * items[index].main / total, 0)
                    }
                }
            }
        }
        for index in items.indices {
            let measured = measure(subviews[items[index].index], index: items[index].index, main: items[index].main, crossRoom: crossRoom)
            items[index].main = measured.main
            items[index].cross = measured.cross
            items[index].baseline = measured.baseline
        }
        let ascent = items.map(\.baseline).max() ?? 0
        let cross = align == .baseline
            ? items.map { ascent - $0.baseline + $0.cross }.max() ?? 0
            : items.map(\.cross).max() ?? 0
        return Line(items: items, cross: cross)
    }

    private func place(_ lines: [Line], in size: CGSize) -> [CGRect] {
        var frames = Array(repeating: CGRect.zero, count: lines.reduce(0) { $0 + $1.items.count })
        let containerMain = main(size)
        let containerCross = cross(size)
        var lineStart: CGFloat = 0
        let singleLine = lines.count == 1
        for line in lines {
            let lineCross = singleLine ? max(line.cross, containerCross) : line.cross
            let (start, spacing) = spread(line, in: containerMain)
            var position = start
            let ascent = line.items.map(\.baseline).max() ?? 0
            for item in line.items {
                let itemCross = align == .stretch ? lineCross : item.cross
                let crossOffset: CGFloat = switch align {
                case .start, .stretch: 0
                case .center: (lineCross - item.cross) / 2
                case .end: lineCross - item.cross
                case .baseline: ascent - item.baseline
                }
                var mainPosition = position
                if direction.isReversed { mainPosition = containerMain - position - item.main }
                let origin = horizontal
                    ? CGPoint(x: mainPosition, y: lineStart + crossOffset)
                    : CGPoint(x: lineStart + crossOffset, y: mainPosition)
                let itemSize = horizontal
                    ? CGSize(width: item.main, height: itemCross)
                    : CGSize(width: itemCross, height: item.main)
                frames[item.index] = CGRect(origin: origin, size: itemSize)
                position += item.main + spacing
            }
            lineStart += lineCross + gap
        }
        return frames
    }

    /// Where a line's first view starts and how far apart its views are.
    private func spread(_ line: Line, in room: CGFloat) -> (start: CGFloat, spacing: CGFloat) {
        let free = max(room - lineMain(line), 0)
        let count = CGFloat(line.items.count)
        switch justify {
        case .start: return (0, gap)
        case .center: return (free / 2, gap)
        case .end: return (free, gap)
        case .spaceBetween: return count > 1 ? (0, gap + free / (count - 1)) : (0, gap)
        case .spaceAround: return (free / count / 2, gap + free / count)
        case .spaceEvenly: return (free / (count + 1), gap + free / (count + 1))
        }
    }
}
