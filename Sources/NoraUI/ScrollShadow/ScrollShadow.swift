import SwiftUI
import ThemeKit

/// A scroll container whose edges fade while there is content beyond them, after LobeHub UI's
/// ScrollShadow. Its content is laid out as a Flexbox, across for a horizontal one.
public struct ScrollShadow<Content: View>: View {
    private let orientation: ScrollShadowOrientation
    private let hideScrollBar: Bool
    private let size: CGFloat
    private let offset: CGFloat
    private let visibility: ScrollShadowVisibility
    private let isEnabled: Bool
    private let gap: CGFloat
    private let padding: CGFloat
    private let onVisibilityChange: ((ScrollShadowEdges) -> Void)?
    private let content: Content

    @State private var viewport: CGSize = .zero
    @State private var frame: CGRect = .zero

    /// - Parameters:
    ///   - orientation: The way it scrolls.
    ///   - hideScrollBar: Hides the scroll bar.
    ///   - size: How deep a shadow is, in percent of the visible length.
    ///   - offset: How far content must lie beyond an edge before its shadow shows.
    ///   - visibility: Whether shadows follow the overflow, always show or never do.
    ///   - isEnabled: Whether `.auto` watches the overflow; off, no shadow shows.
    ///   - gap: Space between the content's views.
    ///   - padding: Space around the content, inside the scrolling area.
    ///   - onVisibilityChange: Called with the edges that show a shadow when they change.
    public init(
        orientation: ScrollShadowOrientation = .vertical,
        hideScrollBar: Bool = false,
        size: CGFloat = 16,
        offset: CGFloat = 8,
        visibility: ScrollShadowVisibility = .auto,
        isEnabled: Bool = true,
        gap: CGFloat = 0,
        padding: CGFloat = 0,
        onVisibilityChange: ((ScrollShadowEdges) -> Void)? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.orientation = orientation
        self.hideScrollBar = hideScrollBar
        self.size = size
        self.offset = offset
        self.visibility = visibility
        self.isEnabled = isEnabled
        self.gap = gap
        self.padding = padding
        self.onVisibilityChange = onVisibilityChange
        self.content = content()
    }

    public var body: some View {
        ScrollView(orientation == .vertical ? .vertical : .horizontal) {
            Flexbox(horizontal: orientation == .horizontal, gap: gap, padding: padding) {
                content
            }
            .background(NoraScrollerAdopter())
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView) } action: { frame = $0 }
        }
        .scrollIndicators(hideScrollBar ? .hidden : .automatic)
        .onGeometryChange(for: CGSize.self) { $0.size } action: { viewport = $0 }
        .mask { mask }
        .onChange(of: edges) { _, edges in onVisibilityChange?(edges) }
    }

    private var edges: ScrollShadowEdges {
        switch visibility {
        case .always:
            ScrollShadowEdges(top: true, bottom: true, left: true, right: true)
        case .never:
            ScrollShadowEdges()
        case .auto:
            isEnabled
                ? ScrollShadowEdges.overflow(content: frame, viewport: viewport, orientation: orientation, offset: offset)
                : ScrollShadowEdges()
        }
    }

    private var mask: LinearGradient {
        let ends = edges.ends(orientation)
        let depth = min(max(size, 0), 50) / 100
        let (from, to): (UnitPoint, UnitPoint) = orientation == .vertical ? (.top, .bottom) : (.leading, .trailing)
        return LinearGradient(
            stops: [
                .init(color: ends.start ? .clear : .black, location: 0),
                .init(color: .black, location: ends.start ? depth : 0),
                .init(color: .black, location: ends.end ? 1 - depth : 1),
                .init(color: ends.end ? .clear : .black, location: 1),
            ],
            startPoint: from,
            endPoint: to
        )
    }
}
