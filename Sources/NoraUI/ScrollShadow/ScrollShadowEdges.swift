import CoreGraphics

/// The way a scroll shadow scrolls, as LobeHub UI's `orientation`.
public enum ScrollShadowOrientation: String, CaseIterable, Sendable {
    case vertical, horizontal
}

/// When a scroll shadow shows its shadows, as LobeHub UI's `visibility`.
public enum ScrollShadowVisibility: String, CaseIterable, Sendable {
    /// On the edges with content beyond them.
    case auto
    /// On both edges.
    case always
    /// On neither.
    case never
}

/// Which edges show a shadow, as LobeHub UI's `onVisibilityChange` reports them.
public struct ScrollShadowEdges: Equatable, Sendable {
    public var top = false
    public var bottom = false
    public var left = false
    public var right = false

    public init(top: Bool = false, bottom: Bool = false, left: Bool = false, right: Bool = false) {
        self.top = top
        self.bottom = bottom
        self.left = left
        self.right = right
    }

    /// LobeHub UI's `useScrollOverflow`: an edge shows once the content lies more than `offset`
    /// beyond it, along `orientation` only.
    nonisolated static func overflow(
        content: CGRect,
        viewport: CGSize,
        orientation: ScrollShadowOrientation,
        offset: CGFloat
    ) -> ScrollShadowEdges {
        switch orientation {
        case .vertical:
            guard content.height > viewport.height else { return ScrollShadowEdges() }
            return ScrollShadowEdges(top: -content.minY > offset, bottom: content.maxY - viewport.height > offset)
        case .horizontal:
            guard content.width > viewport.width else { return ScrollShadowEdges() }
            return ScrollShadowEdges(left: -content.minX > offset, right: content.maxX - viewport.width > offset)
        }
    }

    /// The edges at the start and end of `orientation`.
    func ends(_ orientation: ScrollShadowOrientation) -> (start: Bool, end: Bool) {
        orientation == .vertical ? (top, bottom) : (left, right)
    }
}
