import SwiftUI
import ThemeKit

/// The panel's edge: its line, the strip along it that takes a drag, and the arrow that folds the
/// panel. Laid out as thick as the line; what is wider lies half over the panel and half over what
/// is beside it.
struct DraggablePanelEdge: View {
    let model: DraggablePanelModel
    let placement: DraggablePanelPlacement
    let isExpanded: Bool
    let expandable: Bool
    let showBorder: Bool
    let showsArrowWhenFolded: Bool
    let reach: CGFloat

    var body: some View {
        let showsArrow = expandable && !model.isDragging
            && (model.isPointed || model.isEdgeFocused || !isExpanded && showsArrowWhenFolded)
        Color.clear
            .overlay {
                if showBorder {
                    DraggablePanelLine(model: model, placement: placement, isOpen: showsArrow)
                }
            }
            .overlay {
                if isExpanded {
                    DraggablePanelHandle(model: model, placement: placement, gap: expandable ? SeamArrow.button.height : 0)
                        .padding(placement.isVertical ? .vertical : .horizontal, -reach)
                        .transition(.identity)
                }
            }
            .overlay {
                if expandable {
                    DraggablePanelToggle(
                        model: model, placement: placement, isExpanded: isExpanded, showBorder: showBorder, isShown: showsArrow
                    )
                    .fixedSize()
                }
            }
    }
}

/// The hairline along the edge: a shade stronger under the pointer, in the primary colour while it
/// is dragged. It opens in the middle for the arrow.
private struct DraggablePanelLine: View {
    let model: DraggablePanelModel
    let placement: DraggablePanelPlacement
    let isOpen: Bool

    var body: some View {
        SeamLine(gap: isOpen ? SeamArrow.reach : 0, isAcross: placement.isVertical)
            .fill(tone)
            .animation(DraggablePanelMotion.gap, value: isOpen)
            .animation(DraggablePanelMotion.tone, value: model.isEdgePointed)
            .animation(DraggablePanelMotion.tone, value: model.isDragging)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var tone: Color {
        if model.isDragging { return .themed { $0.content.primary } }
        return model.isEdgePointed ? .themed { $0.content.strongBorder } : .themed { $0.content.border }
    }
}

/// A line the length of the edge, in two halves that draw apart.
private struct SeamLine: Shape {
    var gap: CGFloat
    let isAcross: Bool

    nonisolated var animatableData: CGFloat {
        get { gap }
        set { gap = newValue }
    }

    nonisolated func path(in rect: CGRect) -> Path {
        let length = isAcross ? rect.width : rect.height
        let half = max(length / 2 - gap, 0)
        var path = Path()
        for start in [0, length - half] {
            path.addRect(
                isAcross
                    ? CGRect(x: rect.minX + start, y: rect.minY, width: half, height: rect.height)
                    : CGRect(x: rect.minX, y: rect.minY + start, width: rect.width, height: half)
            )
        }
        return path
    }
}

/// The arrow in the middle of the edge. The line itself bends the way a click moves the panel.
private struct DraggablePanelToggle: View {
    let model: DraggablePanelModel
    let placement: DraggablePanelPlacement
    let isExpanded: Bool
    let showBorder: Bool
    let isShown: Bool

    @State private var isHovered = false

    var body: some View {
        SwiftUI.Button(action: model.toggle) {
            SeamArrow(bend: isShown ? bend : 0)
                .stroke(shading, style: StrokeStyle(lineWidth: SeamArrow.stroke, lineCap: .round, lineJoin: .round))
                .frame(width: SeamArrow.box, height: SeamArrow.box)
                .rotationEffect(.degrees(placement.isVertical ? 90 : 0))
                .opacity(isShown ? 1 : 0)
                .animation(DraggablePanelMotion.bend, value: isShown ? bend : 0)
                .animation(DraggablePanelMotion.tone, value: isHovered)
                .frame(width: size.width, height: size.height)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .overlay { DraggablePanelHand() }
        .accessibilityLabel(isExpanded ? "Collapse panel" : "Expand panel")
    }

    private var size: CGSize {
        placement.isVertical ? CGSize(width: SeamArrow.button.height, height: SeamArrow.button.width) : SeamArrow.button
    }

    /// The arrow is drawn pointing left, which rotated points up: the way a left or a top panel folds.
    private var bend: CGFloat { placement.growth * (isExpanded ? 1 : -1) }

    /// Its ends run into the line and its tip stands out of it.
    private var shading: LinearGradient {
        let end = Color.themed { $0.content.border }.opacity(isExpanded && showBorder ? 1 : 0)
        let tip: Color = isHovered ? .textSecondary : .textTertiary
        return LinearGradient(
            stops: [
                .init(color: end, location: 0), .init(color: tip, location: 0.3),
                .init(color: tip, location: 0.7), .init(color: end, location: 1),
            ],
            startPoint: .top, endPoint: .bottom
        )
    }
}

/// LobeHub UI's seam arrow: a stretch of the line that bends out to a point and back.
struct SeamArrow: Shape {
    /// 0 for a straight line, 1 for a point to the left, -1 for one to the right.
    var bend: CGFloat

    nonisolated private static let depth: CGFloat = 6.5
    nonisolated private static let half: CGFloat = 11
    nonisolated private static let lead: CGFloat = 6
    nonisolated private static let rounding: CGFloat = 0.12
    static let stroke: CGFloat = 1.25
    static let reach = half + lead
    static let box = reach * 2
    static let button = CGSize(width: 26, height: 40)

    nonisolated var animatableData: CGFloat {
        get { bend }
        set { bend = newValue }
    }

    nonisolated func path(in rect: CGRect) -> Path {
        let (half, lead, rounding) = (Self.half, Self.lead, Self.rounding)
        func point(_ out: CGFloat, _ down: CGFloat) -> CGPoint {
            CGPoint(x: rect.midX - out * Self.depth * bend, y: rect.midY + down)
        }
        var path = Path()
        path.move(to: point(0, -half - lead))
        path.addQuadCurve(to: point(rounding, -half + half * rounding), control: point(0, -half))
        path.addLine(to: point(1 - rounding, -half * rounding))
        path.addQuadCurve(to: point(1 - rounding, half * rounding), control: point(1, 0))
        path.addLine(to: point(rounding, half - half * rounding))
        path.addQuadCurve(to: point(0, half + lead), control: point(0, half))
        return path
    }
}
