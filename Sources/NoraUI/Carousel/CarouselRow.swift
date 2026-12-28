import SwiftUI

/// Slides at their own width in a row that scrolls sideways, with an arrow at each end that has
/// more to show.
struct CarouselRow<Element, ID: Hashable, Slide: View, Arrow: View>: View {
    let slides: [CarouselSlide<Element, ID>]
    let gap: CGFloat
    let snap: CarouselSnap
    /// The slide it is told to be at, if it is told.
    let index: Int?
    let defaultIndex: Int
    let handle: CarouselHandle?
    /// Called with the slide nearest the start once the row has come to rest by another.
    let settled: (Int) -> Void
    let content: (Element) -> Slide
    let arrow: (CarouselDirection, _ disabled: Bool, @escaping () -> Void) -> Arrow

    /// The row in the scroll view.
    @State private var frame = CGRect.zero
    @State private var viewport: CGFloat = 0
    @State private var starts: [Int: CGFloat] = [:]
    @State private var last: Int?
    @State private var isReady = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far from an end still counts as being there.
    private static var edge: CGFloat { 4 }

    var body: some View {
        ScrollViewReader { proxy in
            let _ = connect(proxy)
            ScrollView(.horizontal, showsIndicators: false) {
                CarouselRowLayout(gap: gap, maxWidth: viewport) {
                    ForEach(slides, id: \.id) { slide in
                        content(slide.element)
                            .onGeometryChange(for: CGFloat.self) { $0.frame(in: .named(Space.row)).minX } action: { starts[slide.index] = $0 }
                            .accessibilityElement(children: .contain)
                            .accessibilityLabel("\(slide.index + 1) of \(slides.count)")
                    }
                }
                .coordinateSpace(.named(Space.row))
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .scrollView) } action: { frame = $0 }
            }
            .scrollTargetBehavior(CarouselSnapping(starts: places, snap: snap))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { viewport = $0 }
            .focusable(true, interactions: .activate)
            .onKeyPress(.leftArrow) { step(-1, proxy) }
            .onKeyPress(.rightArrow) { step(1, proxy) }
            .overlay { arrows(proxy) }
            .onAppear {
                last = defaultIndex
                // Once the row is laid out.
                DispatchQueue.main.async {
                    if defaultIndex > 0 { go(to: defaultIndex, proxy, animated: false) }
                    isReady = true
                }
            }
            .onChange(of: index) { _, index in
                if let index, index != nearest { go(to: index, proxy) }
            }
            .task(id: frame.minX) {
                try? await Task.sleep(for: .milliseconds(120))
                guard !Task.isCancelled, isReady, nearest != last else { return }
                last = nearest
                settled(nearest)
            }
        }
    }

    private enum Space { case row }

    private var offset: CGFloat { -frame.minX }
    private var places: [CGFloat] { slides.indices.compactMap { starts[$0] } }
    private var nearest: Int { CarouselMath.nearest(to: offset, starts: places) }

    @ViewBuilder private func arrows(_ proxy: ScrollViewProxy) -> some View {
        if slides.count > 1 {
            let isAtStart = offset <= Self.edge, isAtEnd = frame.maxX <= viewport + Self.edge
            HStack(spacing: 0) {
                arrow(.prev, isAtStart) { _ = step(-1, proxy) }
                Spacer(minLength: 0)
                arrow(.next, isAtEnd) { _ = step(1, proxy) }
            }
            .padding(.horizontal, 8)
            .animation(.easeOut(duration: 0.15), value: isAtStart)
            .animation(.easeOut(duration: 0.15), value: isAtEnd)
        }
    }

    private func connect(_ proxy: ScrollViewProxy) {
        handle?.go = { go(to: $0, proxy) }
        handle?.step = { _ = step($0, proxy) }
    }

    private func step(_ by: Int, _ proxy: ScrollViewProxy) -> KeyPress.Result {
        go(to: nearest + by, proxy)
        return .handled
    }

    private func go(to index: Int, _ proxy: ScrollViewProxy, animated: Bool = true) {
        guard !slides.isEmpty else { return }
        let slide = slides[CarouselMath.target(index, count: slides.count, loop: false)]
        withAnimation(animated && !reduceMotion ? .easeInOut(duration: 0.3) : nil) {
            proxy.scrollTo(slide.id, anchor: .leading)
        }
    }
}

/// The slides one after another, none wider than the row shows, all as tall as the tallest.
struct CarouselRowLayout: Layout {
    let gap: CGFloat
    /// None before the row is measured.
    let maxWidth: CGFloat

    func sizeThatFits(proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let sizes = subviews.map(size)
        let width = sizes.map(\.width).reduce(0, +) + gap * CGFloat(max(0, sizes.count - 1))
        return CGSize(width: width, height: sizes.map(\.height).max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        var x = bounds.minX
        for subview in subviews {
            let width = size(subview).width
            subview.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
            x += width + gap
        }
    }

    private func size(_ subview: LayoutSubview) -> CGSize {
        let ideal = subview.sizeThatFits(.unspecified)
        guard maxWidth > 0, ideal.width > maxWidth else { return ideal }
        return CGSize(width: maxWidth, height: subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil)).height)
    }
}

private struct CarouselSnapping: ScrollTargetBehavior {
    let starts: [CGFloat]
    let snap: CarouselSnap

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.x = CarouselMath.rest(
            target.rect.minX, starts: starts, snap: snap,
            viewport: context.containerSize.width, content: context.contentSize.width
        )
    }
}
