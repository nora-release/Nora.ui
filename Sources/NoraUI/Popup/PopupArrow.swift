import SwiftUI

/// A popup card's 12 by 6 point arrow, its point on the trigger's middle, drawn over the card's
/// border so the two read as one; tooltips and popovers both wear it.
struct PopupArrow: View {
    static let size = CGSize(width: 12, height: 6)

    let side: Placement.Side
    /// How far along the card's side the point is, from its leading or top end.
    let offset: CGFloat
    /// The card's size, which the offset is measured along.
    let cardSize: CGSize
    let fill: Color
    let stroke: Color

    var body: some View {
        let size = Self.size
        let rotation: Angle = switch side {
        case .top: .degrees(180)
        case .bottom: .zero
        case .left: .degrees(90)
        case .right: .degrees(-90)
        }
        let along = offset - (side.isVertical ? cardSize.width : cardSize.height) / 2
        ZStack {
            Triangle(closed: true).fill(fill)
            Triangle(closed: false).stroke(stroke, lineWidth: 1)
        }
        .frame(width: size.width, height: size.height)
        .rotationEffect(rotation)
        .offset(shift(along))
    }

    /// Where the arrow sits on the card, for `.overlay(alignment:)`.
    static func alignment(_ side: Placement.Side) -> Alignment {
        switch side {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
    }

    private func shift(_ along: CGFloat) -> CGSize {
        let size = Self.size
        // Its base lies over the card's border, which its fill covers.
        let out = size.height - 1
        // Turned on its side, the 12 by 6 frame still lays out 12 wide, so it sits 3 pt further in.
        let sideways = out + (size.width - size.height) / 2
        switch side {
        case .top: return CGSize(width: along, height: out)
        case .bottom: return CGSize(width: along, height: -out)
        case .left: return CGSize(width: sideways, height: along)
        case .right: return CGSize(width: -sideways, height: along)
        }
    }

    /// A triangle pointing up, its base along the bottom; open, it is only the two slanted sides.
    private struct Triangle: Shape {
        let closed: Bool

        func path(in rect: CGRect) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addLine(to: CGPoint(x: rect.midX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            if closed { path.closeSubpath() }
            return path
        }
    }
}
