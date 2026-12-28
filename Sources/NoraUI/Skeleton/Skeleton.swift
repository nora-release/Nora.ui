import SwiftUI
import ThemeKit

/// A placeholder that stands in for content while it loads: one block of the size and radius
/// given, or a ready-made one.
public struct Skeleton: View {
    private let type: SkeletonType
    private let width: SkeletonLength?
    private let height: CGFloat?
    private let radius: CGFloat?
    private let animated: SkeletonAnimation?
    private let lines: Int

    /// - Parameters:
    ///   - type: One block, or a placeholder for text, a card or a chart.
    ///   - width: All the room it is given without one.
    ///   - height: A block is 14 points high without one, a chart 192, the others as high as they need.
    ///   - radius: A block's corners.
    ///   - animated: How it moves; nil holds it still, as the system's reduced motion does.
    ///   - lines: How many lines text has; the last one is 60 % wide.
    public init(
        type: SkeletonType = .block,
        width: SkeletonLength? = nil,
        height: CGFloat? = nil,
        radius: CGFloat? = nil,
        animated: SkeletonAnimation? = .fade,
        lines: Int = 3
    ) {
        self.type = type
        self.width = width
        self.height = height
        self.radius = radius
        self.animated = animated
        self.lines = max(1, lines)
    }

    public var body: some View {
        SkeletonWidth(width: width ?? .fraction(1)) {
            switch type {
            case .block: block(radius ?? SkeletonMetrics.radius).frame(height: height ?? 14)
            case .text: text.frame(height: height, alignment: .top)
            case .card: card
            case .chart: chart
            }
        }
        .accessibilityHidden(true)
    }

    private func block(_ radius: CGFloat) -> some View { SkeletonBlock(radius: radius, animation: animated) }

    private func line(_ width: CGFloat) -> some View {
        SkeletonWidth(width: .fraction(width)) { block(SkeletonMetrics.smallRadius).frame(height: 12) }
    }

    private var text: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(0 ..< lines, id: \.self) { line($0 == lines - 1 ? 0.6 : 1) }
        }
    }

    private var card: some View {
        HStack(alignment: .top, spacing: 12) {
            block(20).frame(width: 40, height: 40)
            VStack(alignment: .leading, spacing: 8) {
                ForEach(SkeletonMetrics.cardLines, id: \.self) { line($0) }
            }
            .padding(.top, 4)
        }
        .padding(16)
        .frame(height: height, alignment: .top)
        .overlay { edge }
    }

    private var chart: some View {
        GeometryReader { room in
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(SkeletonMetrics.chartBars, id: \.self) { bar in
                    block(SkeletonMetrics.smallRadius).frame(height: room.size.height * bar)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .padding(16)
        .frame(height: height ?? 192)
        .overlay { edge }
    }

    private var edge: some View {
        RoundedRectangle(cornerRadius: SkeletonMetrics.cardRadius, style: .continuous)
            .strokeBorder(Color.themed { $0.content.controlActive }, lineWidth: 1)
    }
}

/// Lines that take the room `NoraUI.Text` of the same size will, so nothing moves when it comes.
public struct SkeletonText: View {
    private let rows: Int
    private let fontSize: CGFloat
    private let lineHeight: CGFloat?
    private let widths: [SkeletonLength]
    private let gap: CGFloat?
    private let radius: CGFloat
    private let animated: SkeletonAnimation?

    /// - Parameters:
    ///   - rows: How many lines.
    ///   - fontSize: Of the text they stand in for.
    ///   - lineHeight: Of that text, in font sizes; the font's own without one.
    ///   - width: Each line's, the last one going for those after it. Without any they take all the
    ///     room, and the last of several 66 % of it.
    ///   - gap: The room between lines, in place of what the line height leaves.
    public init(
        rows: Int = 1,
        fontSize: CGFloat = 14,
        lineHeight: CGFloat? = nil,
        width: SkeletonLength...,
        gap: CGFloat? = nil,
        radius: CGFloat = 8,
        animated: SkeletonAnimation? = .fade
    ) {
        self.rows = max(1, rows)
        self.fontSize = fontSize
        self.lineHeight = lineHeight
        widths = width
        self.gap = gap
        self.radius = radius
        self.animated = animated
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: gap ?? 0) {
            ForEach(0 ..< rows, id: \.self) { row in
                SkeletonWidth(width: SkeletonMetrics.width(of: row, rows: rows, given: widths)) { line }
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder private var line: some View {
        let bar = SkeletonBlock(radius: radius, animation: animated)
        if let lineHeight {
            let line = SkeletonMetrics.line(fontSize: fontSize, lineHeight: lineHeight)
            bar.frame(height: line.bar).padding(.vertical, gap == nil ? line.margin : 0)
        } else {
            // A line of the text itself says how high one is, whatever font the person picked.
            let margin = (fontSize * 0.15).rounded()
            SwiftUI.Text(verbatim: " ").font(.app(size: fontSize)).hidden()
                .frame(maxWidth: .infinity)
                .overlay { bar.padding(.vertical, margin) }
                .padding(.vertical, gap == nil ? 0 : -margin)
        }
    }
}

/// Stands in for an `Avatar` of the same size and shape.
public struct SkeletonAvatar: View {
    private let size: CGFloat
    private let shape: AvatarShape
    private let animated: SkeletonAnimation?

    public init(size: CGFloat = 40, shape: AvatarShape = .square, animated: SkeletonAnimation? = .fade) {
        self.size = size
        self.shape = shape
        self.animated = animated
    }

    public var body: some View {
        SkeletonBlock(radius: AvatarMetrics.radius(size: size, shape: shape), animation: animated)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// Gives what is in it a part of the room there is.
struct SkeletonWidth: Layout {
    let width: SkeletonLength

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        // With no room named there is nothing to take a part of; a line of about this length does.
        let room = proposal.width.flatMap { $0.isFinite ? $0 : nil } ?? 160
        let width = max(0, width.resolve(in: room))
        let height = subviews.first?.sizeThatFits(ProposedViewSize(width: width, height: proposal.height)).height ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
