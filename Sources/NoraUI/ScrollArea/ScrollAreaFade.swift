import CoreGraphics

/// Which edges of a scroll area fade, as LobeHub UI's `scrollFade`; `true` is `.vertical`.
public enum ScrollAreaFade: String, CaseIterable, Sendable, ExpressibleByBooleanLiteral {
    case none, vertical, horizontal, both

    public init(booleanLiteral value: Bool) {
        self = value ? .vertical : .none
    }

    var fadesVertically: Bool {
        self == .vertical || self == .both
    }

    var fadesHorizontally: Bool {
        self == .horizontal || self == .both
    }
}

/// How deep each edge fades: LobeHub UI's `min(fade size, overflow on that side)`, so an edge
/// with nothing beyond it stays sharp and the fade grows in as the content scrolls away from it.
struct ScrollAreaEdges: Equatable {
    var top: CGFloat = 0
    var bottom: CGFloat = 0
    var leading: CGFloat = 0
    var trailing: CGFloat = 0

    static let fadeSize: CGFloat = 40

    /// These depths on the edges `fade` names, none on the others.
    nonisolated func only(_ fade: ScrollAreaFade) -> ScrollAreaEdges {
        ScrollAreaEdges(
            top: fade.fadesVertically ? top : 0,
            bottom: fade.fadesVertically ? bottom : 0,
            leading: fade.fadesHorizontally ? leading : 0,
            trailing: fade.fadesHorizontally ? trailing : 0
        )
    }

    /// - Parameters:
    ///   - content: The content's frame in the viewport's space.
    ///   - viewport: The viewport's size.
    nonisolated static func fades(content: CGRect, viewport: CGSize, size: CGFloat = fadeSize) -> ScrollAreaEdges {
        func depth(_ overflow: CGFloat) -> CGFloat {
            min(size, max(overflow, 0))
        }
        return ScrollAreaEdges(
            top: depth(-content.minY),
            bottom: depth(content.maxY - viewport.height),
            leading: depth(-content.minX),
            trailing: depth(content.maxX - viewport.width)
        )
    }
}
