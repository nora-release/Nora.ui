import AppKit
import SwiftUI

/// Lays the slides side by side, each as wide as it is, with the one that shows in place. It is
/// told only which that is: SwiftUI moves the slides and the height from one to the next.
struct CarouselTrack: Layout {
    let index: Int
    /// As tall as the slide that shows, else as the tallest, which the others stretch to.
    let isAdaptive: Bool

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let width = width(proposal, subviews)
        return CGSize(width: width, height: height(width, subviews))
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        let height = isAdaptive ? nil : height(bounds.width, subviews)
        for (place, slide) in subviews.enumerated() {
            slide.place(
                at: CGPoint(x: bounds.minX + CGFloat(place - index) * bounds.width, y: bounds.minY),
                proposal: ProposedViewSize(width: bounds.width, height: height)
            )
        }
    }

    private func width(_ proposal: ProposedViewSize, _ subviews: Subviews) -> CGFloat {
        if let width = proposal.width, width.isFinite { return width }
        return subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
    }

    private func height(_ width: CGFloat, _ subviews: Subviews) -> CGFloat {
        let heights = subviews.map { $0.sizeThatFits(ProposedViewSize(width: width, height: nil)).height }
        if isAdaptive, heights.indices.contains(index) { return heights[index] }
        return heights.max() ?? 0
    }
}

/// Turns the slides with a two-finger swipe over the view it lies behind.
struct CarouselSwipeReader: NSViewRepresentable {
    let turn: (CarouselDirection) -> Void

    func makeNSView(context _: Context) -> Reader { Reader() }

    func updateNSView(_ reader: Reader, context _: Context) { reader.turn = turn }

    static func dismantleNSView(_ reader: Reader, coordinator _: ()) { reader.stop() }

    final class Reader: NSView {
        var turn: (CarouselDirection) -> Void = { _ in }
        private var monitor: Any?
        private var swipe = CarouselSwipe()
        private var isOver = false

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            stop()
            guard window != nil else { return }
            monitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
                MainActor.assumeIsolated { self?.read(event) == true } ? nil : event
            }
        }

        override func hitTest(_: NSPoint) -> NSView? { nil }

        func stop() {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }

        /// Whether the carousel took the event. A wheel, which has no phases, is left alone.
        func read(_ event: NSEvent) -> Bool {
            if event.phase.contains(.began) {
                swipe.begin()
                let place = convert(event.locationInWindow, from: nil)
                // What is visible of a view that does not clip can reach past its bounds.
                isOver = event.window === window && bounds.contains(place) && visibleRect.contains(place)
            }
            guard isOver, event.phase != [] || event.momentumPhase != [] else { return false }
            if event.phase != [], let direction = swipe.move(x: event.scrollingDeltaX, y: event.scrollingDeltaY) { turn(direction) }
            return swipe.isSideways
        }
    }
}
