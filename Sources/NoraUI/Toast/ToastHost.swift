import SwiftUI

/// Draws a ToastCenter's toasts over a window: a stack in each position, the newest in front and
/// the others peeking behind it, spread out while the pointer is over them.
public struct ToastHost: View {
    let center: ToastCenter
    let position: ToastPosition
    let duration: Duration
    let limit: Int
    let swipeDirection: [ToastSwipeDirection]

    /// - Parameters:
    ///   - center: The center whose toasts it draws.
    ///   - position: Where a toast shows unless it gives a placement.
    ///   - duration: How long a toast stays unless it gives a duration.
    ///   - limit: The most toasts a stack holds; older ones wait unseen.
    ///   - swipeDirection: The ways a toast may be swiped off.
    public init(
        center: ToastCenter = .shared,
        position: ToastPosition = .bottomRight,
        duration: Duration = .seconds(5),
        limit: Int = 5,
        swipeDirection: [ToastSwipeDirection] = [.down, .right]
    ) {
        self.center = center
        self.position = position
        self.duration = duration
        self.limit = limit
        self.swipeDirection = swipeDirection
    }

    public var body: some View {
        ZStack {
            ForEach(ToastPosition.allCases, id: \.self) { position in
                let dodge = position == .bottomRight ? center.dodge : .none
                ToastStack(center: center, position: position, limit: limit, swipeDirection: swipeDirection)
                    .frame(maxWidth: dodge.width)
                    .padding(ToastMetrics.edge)
                    .offset(x: -dodge.shiftX, y: -dodge.shiftY)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: position.alignment)
            }
        }
        .animation(ToastMetrics.dodgeMotion, value: center.dodge)
        .onAppear(perform: configure)
        .onChange(of: position) { configure() }
        .onChange(of: duration) { configure() }
    }

    private func configure() {
        center.position = position
        center.duration = duration
    }
}

extension View {
    /// Lays a ToastHost over this view and hands its center to the views inside as `\.toast`.
    public func toastHost(
        _ center: ToastCenter = .shared,
        position: ToastPosition = .bottomRight,
        duration: Duration = .seconds(5),
        limit: Int = 5,
        swipeDirection: [ToastSwipeDirection] = [.down, .right]
    ) -> some View {
        overlay {
            ToastHost(center: center, position: position, duration: duration, limit: limit, swipeDirection: swipeDirection)
        }
        .environment(\.toast, center)
    }
}

enum ToastMetrics {
    static let width: CGFloat = 360
    /// LobeHub UI's snappy spring, over about 600 ms, as the stack moves out of a panel's way.
    static let dodgeMotion = Animation.spring(duration: 0.6, bounce: 0.15)
    static let edge: CGFloat = 16
    static let gap: CGFloat = 12
    static let peek: CGFloat = 12
    /// LobeHub UI's cubic-bezier(0.22, 1, 0.36, 1) over 0.4 seconds.
    static let motion = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.4)

    /// How far a toast sits from the stack's edge, and how big it is drawn.
    static func placement(
        index: Int,
        expanded: Bool,
        heights: [CGFloat],
        frontHeight: CGFloat
    ) -> (offset: CGFloat, scale: CGFloat) {
        if expanded {
            let before = heights.prefix(index).reduce(0, +)
            return (before + CGFloat(index) * gap, 1)
        }
        let scale = 1 - CGFloat(index) * 0.05
        return (CGFloat(index) * peek + (1 - scale) * frontHeight, scale)
    }
}

/// One position's toasts.
private struct ToastStack: View {
    let center: ToastCenter
    let position: ToastPosition
    let limit: Int
    let swipeDirection: [ToastSwipeDirection]

    @State private var heights: [String: CGFloat] = [:]
    @State private var hovered = false

    private var items: [ToastItem] {
        center.stack(at: position)
    }

    /// The toasts still showing, newest first: the ones whose places count.
    private var showing: [ToastItem] {
        Array(items.filter { !$0.leaving }.prefix(limit))
    }

    private var frontHeight: CGFloat {
        showing.first.flatMap { heights[$0.id] } ?? 0
    }

    private var expanded: Bool {
        hovered && showing.count > 0
    }

    /// The stack's height: the front toast and the peeks, or every toast spread out.
    private var stackHeight: CGFloat {
        guard !showing.isEmpty else { return 0 }
        if expanded {
            return showing.map { heights[$0.id] ?? 0 }.reduce(0, +) + CGFloat(showing.count - 1) * ToastMetrics.gap
        }
        return frontHeight + CGFloat(showing.count - 1) * ToastMetrics.peek
    }

    var body: some View {
        ZStack(alignment: position.isTop ? .top : .bottom) {
            ForEach(items) { item in
                ToastSlot(
                    item: item,
                    index: showing.firstIndex { $0.id == item.id },
                    expanded: expanded,
                    heights: showing.map { heights[$0.id] ?? 0 },
                    frontHeight: frontHeight,
                    fromTop: position.isTop,
                    swipeDirection: swipeDirection,
                    center: center
                )
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { heights[item.id] = $0 }
                .zIndex(Double(1000 - (showing.firstIndex { $0.id == item.id } ?? 0)))
            }
        }
        .frame(height: stackHeight, alignment: position.isTop ? .top : .bottom)
        .contentShape(Rectangle())
        .onHover { inside in
            hovered = inside
            center.setPaused(inside, at: position)
        }
        .onChange(of: showing.isEmpty) { _, empty in
            if empty { hovered = false; center.setPaused(false, at: position) }
        }
        .animation(ToastMetrics.motion, value: expanded)
        .animation(ToastMetrics.motion, value: showing.map(\.id))
    }
}

/// A toast in its stack: placed by its index, sliding in and out, swiped off with the pointer.
private struct ToastSlot: View {
    let item: ToastItem
    /// Nil once it is leaving or beyond the limit.
    let index: Int?
    let expanded: Bool
    let heights: [CGFloat]
    let frontHeight: CGFloat
    let fromTop: Bool
    let swipeDirection: [ToastSwipeDirection]
    let center: ToastCenter

    @State private var appeared = false
    @State private var drag: CGSize = .zero
    @State private var ownHeight: CGFloat = 0

    private var sign: CGFloat {
        fromTop ? 1 : -1
    }

    var body: some View {
        let place = index.map {
            ToastMetrics.placement(index: $0, expanded: expanded, heights: heights, frontHeight: frontHeight)
        } ?? (offset: 0, scale: 1)
        let behind = (index ?? 0) > 0 && !expanded
        ToastCard(options: item.options) { center.close(item.id) }
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { ownHeight = $0 }
            .opacity(behind ? 0 : 1)
            .allowsHitTesting(!behind && !item.leaving)
            .frame(height: behind && frontHeight > 0 ? frontHeight : nil, alignment: fromTop ? .bottom : .top)
            .background(behind ? ToastBehindCard() : nil)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .scaleEffect(place.scale, anchor: fromTop ? .top : .bottom)
            .offset(y: sign * place.offset)
            .offset(enterOffset)
            .offset(drag)
            .opacity(visible ? 1 : 0)
            .gesture(swipe)
            .onAppear {
                withAnimation(ToastMetrics.motion) { appeared = true }
            }
            .animation(ToastMetrics.motion, value: item.leaving)
    }

    /// Hidden before it slides in, once it is leaving, and while it waits beyond the limit.
    private var visible: Bool {
        appeared && !item.leaving && index != nil
    }

    /// Where it slides in from and out to: past the stack's edge, or the way it was swiped.
    private var enterOffset: CGSize {
        guard appeared, !item.leaving else {
            return CGSize(width: 0, height: -sign * max(ownHeight, 60) * 1.5)
        }
        return .zero
    }

    private var swipe: some Gesture {
        DragGesture(minimumDistance: 4)
            .onChanged { value in
                drag = allowed(value.translation)
            }
            .onEnded { value in
                let moved = allowed(value.translation)
                if let direction = direction(of: moved), abs(moved.width) > 40 || abs(moved.height) > 40 {
                    withAnimation(ToastMetrics.motion) {
                        drag = CGSize(width: moved.width * 4, height: moved.height * 4)
                    }
                    center.close(item.id, towards: direction)
                } else {
                    withAnimation(.spring(duration: 0.3)) { drag = .zero }
                }
            }
    }

    /// The drag, held back to a tenth in the ways the toast may not be swiped.
    private func allowed(_ translation: CGSize) -> CGSize {
        let width = translation.width > 0
            ? (swipeDirection.contains(.right) ? translation.width : translation.width * 0.1)
            : (swipeDirection.contains(.left) ? translation.width : translation.width * 0.1)
        let height = translation.height > 0
            ? (swipeDirection.contains(.down) ? translation.height : translation.height * 0.1)
            : (swipeDirection.contains(.up) ? translation.height : translation.height * 0.1)
        return CGSize(width: width, height: height)
    }

    private func direction(of moved: CGSize) -> ToastSwipeDirection? {
        if abs(moved.width) > abs(moved.height) {
            let direction: ToastSwipeDirection = moved.width > 0 ? .right : .left
            return swipeDirection.contains(direction) ? direction : nil
        }
        let direction: ToastSwipeDirection = moved.height > 0 ? .down : .up
        return swipeDirection.contains(direction) ? direction : nil
    }
}

/// The surface a toast behind the front one shows while its content is hidden.
private struct ToastBehindCard: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(Color.themed { $0.window.toastBackground })
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1)
            )
            .shadow(color: Color.themed { $0.ink.black }.opacity(0.08), radius: 8, y: 4)
    }
}
