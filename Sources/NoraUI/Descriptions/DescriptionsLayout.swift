import SwiftUI

/// Where a pair stands: its row, and the columns it takes.
struct DescriptionsPlace: Equatable {
    var row: Int
    var start: Int
    var span: Int

    /// Fills rows of `columns` pairs in order; one that does not fit what is left of a row starts
    /// the next.
    static func places(spans: [Int], columns: Int) -> [DescriptionsPlace] {
        var row = 0, cursor = 0
        return spans.map { span in
            let span = min(max(span, 1), columns)
            if cursor + span > columns { (row, cursor) = (row + 1, 0) }
            defer { cursor += span }
            return DescriptionsPlace(row: row, start: cursor, span: span)
        }
    }
}

/// Lays out label and value after label and value on a grid: each label column as wide as its
/// widest label, and what is left shared alike between the value columns.
struct DescriptionsLayout: Layout {
    let places: [DescriptionsPlace]
    let columns: Int
    var columnGap: CGFloat
    var rowGap: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let tracks = tracks(proposal.width, subviews)
        let heights = heights(tracks, subviews)
        return CGSize(width: tracks.width, height: heights.reduce(0, +) + rowGap * CGFloat(max(0, heights.count - 1)))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let tracks = tracks(bounds.width, subviews)
        let heights = heights(tracks, subviews)
        for (index, place) in places.enumerated() where index * 2 + 1 < subviews.count {
            let y = bounds.minY + heights[..<place.row].reduce(0) { $0 + $1 + rowGap }
            let label = tracks.label(place), value = tracks.value(place)
            for (subview, span) in [(subviews[index * 2], label), (subviews[index * 2 + 1], value)] {
                subview.place(
                    at: CGPoint(x: bounds.minX + span.x, y: y),
                    proposal: ProposedViewSize(width: span.width, height: heights[place.row])
                )
            }
        }
    }

    // MARK: - Columns

    /// How wide each column of labels is, and every column of values.
    private struct Tracks {
        var labels: [CGFloat]
        var value: CGFloat
        var gap: CGFloat

        var width: CGFloat {
            labels.reduce(0, +) + value * CGFloat(labels.count) + gap * CGFloat(labels.count * 2 - 1)
        }

        func label(_ place: DescriptionsPlace) -> (x: CGFloat, width: CGFloat) {
            (labels[..<place.start].reduce(0) { $0 + $1 + value + gap * 2 }, labels[place.start])
        }

        /// The value's own column, and all of the pairs its span goes on over.
        func value(_ place: DescriptionsPlace) -> (x: CGFloat, width: CGFloat) {
            let label = label(place)
            let more = labels[(place.start + 1) ..< (place.start + place.span)].reduce(0) { $0 + $1 + value + gap * 2 }
            return (label.x + label.width + gap, value + more)
        }
    }

    private func tracks(_ width: CGFloat?, _ subviews: Subviews) -> Tracks {
        var labels = [CGFloat](repeating: 0, count: columns)
        var value: CGFloat = 0
        for (index, place) in places.enumerated() where index * 2 + 1 < subviews.count {
            labels[place.start] = max(labels[place.start], subviews[index * 2].sizeThatFits(.unspecified).width)
            if place.span == 1 { value = max(value, subviews[index * 2 + 1].sizeThatFits(.unspecified).width) }
        }
        if let width, width.isFinite {
            let taken = labels.reduce(0, +) + columnGap * CGFloat(columns * 2 - 1)
            value = max(0, width - taken) / CGFloat(columns)
        }
        return Tracks(labels: labels, value: value, gap: columnGap)
    }

    private func heights(_ tracks: Tracks, _ subviews: Subviews) -> [CGFloat] {
        var heights = [CGFloat](repeating: 0, count: (places.last?.row ?? -1) + 1)
        for (index, place) in places.enumerated() where index * 2 + 1 < subviews.count {
            let label = subviews[index * 2].sizeThatFits(ProposedViewSize(width: tracks.label(place).width, height: nil))
            let value = subviews[index * 2 + 1].sizeThatFits(ProposedViewSize(width: tracks.value(place).width, height: nil))
            heights[place.row] = max(heights[place.row], label.height, value.height)
        }
        return heights
    }
}
