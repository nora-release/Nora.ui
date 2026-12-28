import CoreGraphics

/// Where a popup (a tooltip, a dropdown menu) sits against its trigger, as LobeHub UI's
/// placements name it: the side, then the end of that side it lines up with.
public enum Placement: String, CaseIterable, Sendable {
    case top
    case topLeft
    case topRight
    case bottom
    case bottomLeft
    case bottomRight
    case left
    case leftTop
    case leftBottom
    case right
    case rightTop
    case rightBottom

    public enum Side: Sendable {
        case top, bottom, left, right

        var opposite: Side {
            switch self {
            case .top: .bottom
            case .bottom: .top
            case .left: .right
            case .right: .left
            }
        }

        var isVertical: Bool { self == .top || self == .bottom }
    }

    public enum Align: Sendable {
        case start, center, end
    }

    public var side: Side {
        switch self {
        case .top, .topLeft, .topRight: .top
        case .bottom, .bottomLeft, .bottomRight: .bottom
        case .left, .leftTop, .leftBottom: .left
        case .right, .rightTop, .rightBottom: .right
        }
    }

    public var align: Align {
        switch self {
        case .top, .bottom, .left, .right: .center
        case .topLeft, .bottomLeft, .leftTop, .rightTop: .start
        case .topRight, .bottomRight, .leftBottom, .rightBottom: .end
        }
    }
}

/// Where a popup's card goes: the side it ended on after flipping away from the screen's edge,
/// and how far along that side its trigger's middle is, which an arrow points at.
struct PopupLayout: Equatable {
    var card: CGRect
    var side: Placement.Side
    var arrowOffset: CGFloat

    /// The room kept between a card and the screen's edge.
    static let screenPadding: CGFloat = 8

    /// Lays a card of `size` `gap` points from `trigger`, both in screen points (y up), inside `screen`.
    static func place(
        _ size: CGSize,
        against trigger: CGRect,
        placement: Placement,
        gap: CGFloat,
        arrowInset: CGFloat = 0,
        in screen: CGRect
    ) -> PopupLayout {
        var side = placement.side
        if !fits(size, side: side, trigger: trigger, gap: gap, screen: screen),
           fits(size, side: side.opposite, trigger: trigger, gap: gap, screen: screen) {
            side = side.opposite
        }
        var origin = CGPoint.zero
        switch side {
        case .top: origin.y = trigger.maxY + gap
        case .bottom: origin.y = trigger.minY - gap - size.height
        case .left: origin.x = trigger.minX - gap - size.width
        case .right: origin.x = trigger.maxX + gap
        }
        let padding = screenPadding
        if side.isVertical {
            switch placement.align {
            case .start: origin.x = trigger.minX
            case .center: origin.x = trigger.midX - size.width / 2
            case .end: origin.x = trigger.maxX - size.width
            }
            origin.x = min(max(origin.x, screen.minX + padding), screen.maxX - padding - size.width)
        } else {
            switch placement.align {
            case .start: origin.y = trigger.maxY - size.height
            case .center: origin.y = trigger.midY - size.height / 2
            case .end: origin.y = trigger.minY
            }
            origin.y = min(max(origin.y, screen.minY + padding), screen.maxY - padding - size.height)
        }
        let card = CGRect(origin: origin, size: size)
        let arrowOffset = side.isVertical
            ? min(max(trigger.midX - card.minX, arrowInset), size.width - arrowInset)
            : min(max(card.maxY - trigger.midY, arrowInset), size.height - arrowInset)
        return PopupLayout(card: card, side: side, arrowOffset: arrowOffset)
    }

    private static func fits(_ size: CGSize, side: Placement.Side, trigger: CGRect, gap: CGFloat, screen: CGRect) -> Bool {
        switch side {
        case .top: trigger.maxY + gap + size.height <= screen.maxY
        case .bottom: trigger.minY - gap - size.height >= screen.minY
        case .left: trigger.minX - gap - size.width >= screen.minX
        case .right: trigger.maxX + gap + size.width <= screen.maxX
        }
    }
}
