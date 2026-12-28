import SwiftUI

/// How a grid shares out its width, as LobeHub UI's CSS does: columns are at least
/// `maxItemWidth` wide (but no wider than the grid), never more than `rows` of them across, as
/// many as fit, and they split what is left evenly.
public enum GridMath {
    /// How many columns fit across `width`.
    public static func columns(width: CGFloat, gap: CGFloat, maxItemWidth: CGFloat, rows: Int) -> Int {
        let across = CGFloat(max(rows, 1))
        let least = max(min(maxItemWidth, width), (width - gap * (across - 1)) / across)
        guard least > 0 else { return 1 }
        let fit = Int(((width + gap) / (least + gap) + 0.0001).rounded(.down))
        return max(fit, 1)
    }

    /// Each column's width, `columns` of them across `width`.
    public static func columnWidth(width: CGFloat, gap: CGFloat, columns: Int) -> CGFloat {
        max((width - gap * CGFloat(columns - 1)) / CGFloat(columns), 0)
    }
}

/// A grid that fills its width with as many columns as fit, as LobeHub UI's Grid: columns at
/// least `maxItemWidth` wide and at most `rows` across (LobeHub UI's name for it), `gap` apart
/// both ways. Each view fills its cell's width, and the views of a row share its tallest
/// height. Not SwiftUI's Grid: inside a module that imports UI, SwiftUI's is SwiftUI.Grid.
public struct Grid<Content: View>: View {
    private let layout: GridLayout
    private let padding: EdgeInsets
    private let width: CGFloat?
    private let height: CGFloat?
    private let visible: Bool
    private let content: Content

    public init(
        gap: CGFloat = 14,
        maxItemWidth: CGFloat = 240,
        rows: Int = 3,
        width: CGFloat? = nil,
        height: CGFloat? = nil,
        padding: CGFloat = 0,
        paddingInline: CGFloat? = nil,
        paddingBlock: CGFloat? = nil,
        visible: Bool = true,
        @ViewBuilder content: () -> Content
    ) {
        layout = GridLayout(gap: gap, maxItemWidth: maxItemWidth, rows: rows)
        let inline = paddingInline ?? padding
        let block = paddingBlock ?? padding
        self.padding = EdgeInsets(top: block, leading: inline, bottom: block, trailing: inline)
        self.width = width
        self.height = height
        self.visible = visible
        self.content = content()
    }

    public var body: some View {
        if visible {
            layout { content }
                .padding(padding)
                .frame(width: width, height: height, alignment: .topLeading)
        }
    }
}

/// The arranging behind `Grid`.
struct GridLayout: Layout {
    let gap: CGFloat
    let maxItemWidth: CGFloat
    let rows: Int

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        arrange(width: resolvedWidth(proposal), subviews: subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let arrangement = arrange(width: bounds.width, subviews: subviews)
        for (index, frame) in arrangement.frames.enumerated() {
            subviews[index].place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(frame.size)
            )
        }
    }

    /// The width offered, or, with none, `rows` columns of `maxItemWidth`.
    private func resolvedWidth(_ proposal: ProposedViewSize) -> CGFloat {
        if let width = proposal.width, width.isFinite { return width }
        let across = CGFloat(max(rows, 1))
        return maxItemWidth * across + gap * (across - 1)
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> (size: CGSize, frames: [CGRect]) {
        guard !subviews.isEmpty else { return (CGSize(width: width, height: 0), []) }
        let columns = GridMath.columns(width: width, gap: gap, maxItemWidth: maxItemWidth, rows: rows)
        let cell = GridMath.columnWidth(width: width, gap: gap, columns: columns)
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: cell, height: nil)).height }
        var frames: [CGRect] = []
        var top: CGFloat = 0
        for start in stride(from: 0, to: subviews.count, by: columns) {
            let row = start ..< min(start + columns, subviews.count)
            let rowHeight = row.map { heights[$0] }.max() ?? 0
            for index in row {
                let column = CGFloat(index - start)
                frames.append(CGRect(x: column * (cell + gap), y: top, width: cell, height: rowHeight))
            }
            top += rowHeight + gap
        }
        return (CGSize(width: width, height: max(top - gap, 0)), frames)
    }
}
