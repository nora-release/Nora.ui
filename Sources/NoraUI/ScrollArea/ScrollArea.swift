import AppKit
import SwiftUI
import ThemeKit

/// A scroll container with Nora's scroll bars and a fade on the edges that have more to show,
/// after LobeHub UI's ScrollArea.
///
/// Its bars are `NoraScroller`s: thin thumbs over the content that widen while pointed at and
/// follow the system's "Show scroll bars" setting. The fade is a mask on the content, so it shows
/// whatever lies behind the scroll area, a gradient as well as a plain colour.
public struct ScrollArea<Content: View>: View {
    private let axes: Axis.Set
    private let scrollFade: ScrollAreaFade
    private let corner: Bool
    private let content: Content

    /// Kept in place of where the content is and how large the area is, which change with every
    /// step of a scroll or a resize; these change only near an end.
    @State private var fades = ScrollAreaEdges()

    /// - Parameters:
    ///   - axes: The directions it scrolls, each with its bar.
    ///   - scrollFade: Which edges fade while there is more beyond them.
    ///   - corner: Fills the corner where the two bars meet.
    public init(
        _ axes: Axis.Set = .vertical,
        scrollFade: ScrollAreaFade = .none,
        corner: Bool = false,
        @ViewBuilder content: () -> Content
    ) {
        self.axes = axes
        self.scrollFade = scrollFade
        self.corner = corner
        self.content = content()
    }

    public var body: some View {
        ScrollView(axes) {
            content
                .background(NoraScrollerAdopter())
                .onGeometryChange(for: ScrollAreaEdges.self) { [scrollFade] proxy in
                    ScrollAreaEdges.fades(
                        content: proxy.frame(in: .scrollView),
                        viewport: proxy.bounds(of: .scrollView)?.size ?? .zero
                    ).only(scrollFade)
                } action: { fades = $0 }
        }
        .mask { ScrollAreaMask(fades: fades) }
        .overlay(alignment: .bottomTrailing) {
            if corner, axes == [.horizontal, .vertical] {
                Rectangle()
                    .fill(Color.themed { $0.content.controlHover })
                    .frame(width: 12, height: 12)
                    .allowsHitTesting(false)
            }
        }
    }
}

/// What the area shows of its content: all of it, fading out towards the edges with more beyond them.
private struct ScrollAreaMask: View {
    let fades: ScrollAreaEdges

    var body: some View {
        GeometryReader { proxy in
            Self.ramp(start: fades.top, end: fades.bottom, length: proxy.size.height, from: .top, to: .bottom)
                .mask(Self.ramp(start: fades.leading, end: fades.trailing, length: proxy.size.width, from: .leading, to: .trailing))
        }
    }

    /// Clear at both ends, opaque between, ramping over `start` and `end`.
    private static func ramp(start: CGFloat, end: CGFloat, length: CGFloat, from: UnitPoint, to: UnitPoint) -> LinearGradient {
        guard length > 0 else { return LinearGradient(colors: [.black], startPoint: from, endPoint: to) }
        let head = min(start / length, 0.5)
        let tail = max(1 - end / length, 0.5)
        return LinearGradient(
            stops: [
                .init(color: start > 0 ? .clear : .black, location: 0),
                .init(color: .black, location: head),
                .init(color: .black, location: tail),
                .init(color: end > 0 ? .clear : .black, location: 1),
            ],
            startPoint: from,
            endPoint: to
        )
    }
}
