import SwiftUI
import ThemeKit

/// Fades the edge of an overflowing area with a blur that ramps from sharp to blurred, plus a
/// tinted gradient for text contrast, after LobeHub UI's ProgressiveBlur.
///
/// It makes its content scrollable and blurs the content's edge as it scrolls under it. SwiftUI
/// cannot blur what lies behind a view, so where LobeHub UI lays an overlay beside the scroller,
/// put `.progressiveBlur()` on the scroll view's content instead.
public struct ProgressiveBlur<Content: View>: View {
    private let style: ProgressiveBlurStyle
    private let content: Content

    /// - Parameters:
    ///   - position: The edge the blur sits on; it ramps from none to `maxBlur` toward it.
    ///   - height: The band's size along the blur: its height at the top or bottom, its width
    ///     at the left or right.
    ///   - layers: How many blur layers are stacked, 1 to 8, each doubling the blur before it.
    ///   - maxBlur: The blur at the very edge, 0 to 12.
    ///   - mode: Whether to blur, or draw the gradient alone.
    ///   - color: The gradient's tint; the layout background unless given.
    ///   - gradientOpacity: The gradient's opacity, 0 to 1, doubled when it is drawn alone.
    public init(
        position: ProgressiveBlurPosition = .bottom,
        height: CGFloat = 64,
        layers: Int = 3,
        maxBlur: CGFloat = 12,
        mode: ProgressiveBlurMode = .auto,
        color: Color? = nil,
        gradientOpacity: Double = 0.5,
        @ViewBuilder content: () -> Content
    ) {
        style = ProgressiveBlurStyle(
            position: position, height: height, layers: layers, maxBlur: maxBlur,
            mode: mode, color: color, gradientOpacity: gradientOpacity
        )
        self.content = content()
    }

    public var body: some View {
        ScrollView(style.position.isHorizontal ? .horizontal : .vertical) {
            content.modifier(ProgressiveBlurEffect(style: style))
        }
    }
}

public extension View {
    /// Blurs this view's edge where it meets the scroll view it is in, or its own edge outside
    /// one, as LobeHub UI's ProgressiveBlur laid beside a scroller. Put it on the scroll view's
    /// content: the band stays on the visible edge while the content scrolls under it.
    func progressiveBlur(
        position: ProgressiveBlurPosition = .bottom,
        height: CGFloat = 64,
        layers: Int = 3,
        maxBlur: CGFloat = 12,
        mode: ProgressiveBlurMode = .auto,
        color: Color? = nil,
        gradientOpacity: Double = 0.5
    ) -> some View {
        modifier(ProgressiveBlurEffect(style: ProgressiveBlurStyle(
            position: position, height: height, layers: layers, maxBlur: maxBlur,
            mode: mode, color: color, gradientOpacity: gradientOpacity
        )))
    }
}

struct ProgressiveBlurStyle {
    var position: ProgressiveBlurPosition
    var height: CGFloat
    var layers: Int
    var maxBlur: CGFloat
    var mode: ProgressiveBlurMode
    var color: Color?
    var gradientOpacity: Double
}

/// The band over a view: its blur drawn in one Metal pass from the visible part of the view,
/// and its gradient laid over that part's edge.
struct ProgressiveBlurEffect: ViewModifier {
    let style: ProgressiveBlurStyle

    @State private var viewport: CGRect?
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private static let library = ShaderLibrary.bundle(.module)

    private var blurred: Bool {
        switch style.mode {
        case .auto: !reduceTransparency
        case .blur: true
        case .gradient: false
        }
    }

    func body(content: Content) -> some View {
        blur(content)
            .overlay(alignment: .topLeading) { gradient }
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.bounds(of: .scrollView) ?? CGRect(origin: .zero, size: proxy.size)
            } action: { viewport = $0 }
    }

    @ViewBuilder
    private func blur(_ content: Content) -> some View {
        let layers = ProgressiveBlurMath.layers(count: style.layers, maxBlur: style.maxBlur)
        let reach = ProgressiveBlurMath.reach(layers)
        if blurred, reach > 0 {
            let side = Float(ProgressiveBlurPosition.allCases.firstIndex(of: style.position) ?? 1)
            let height = Float(max(style.height, 0))
            let count = Float(layers.count)
            let maxBlur = Float(layers.last?.blur ?? 0)
            content.visualEffect { effect, proxy in
                let viewport = proxy.bounds(of: .scrollView) ?? CGRect(origin: .zero, size: proxy.size)
                return effect.layerEffect(
                    Self.library.progressiveBlur(
                        .float4(viewport.minX, viewport.minY, viewport.width, viewport.height),
                        .float(side),
                        .float(height),
                        .float(count),
                        .float(maxBlur)
                    ),
                    maxSampleOffset: CGSize(width: reach, height: reach)
                )
            }
        } else {
            content
        }
    }

    @ViewBuilder
    private var gradient: some View {
        if let viewport {
            let band = ProgressiveBlurMath.band(in: viewport, position: style.position, height: style.height)
            LinearGradient(
                colors: [.clear, style.color ?? Color.themed { $0.content.layoutBackground }],
                startPoint: Self.inner(style.position),
                endPoint: Self.edge(style.position)
            )
            .opacity(ProgressiveBlurMath.gradientOpacity(style.gradientOpacity, blurred: blurred))
            .frame(width: band.width, height: band.height)
            .offset(x: band.minX, y: band.minY)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private static func edge(_ position: ProgressiveBlurPosition) -> UnitPoint {
        switch position {
        case .top: .top
        case .bottom: .bottom
        case .left: .leading
        case .right: .trailing
        }
    }

    private static func inner(_ position: ProgressiveBlurPosition) -> UnitPoint {
        switch position {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
    }
}
