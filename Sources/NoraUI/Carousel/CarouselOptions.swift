import SwiftUI

// After LobeHub UI's Carousel (MIT, see LICENSE).

public enum CarouselLayout: String, CaseIterable, Sendable {
    /// One slide at a time, as wide as the carousel.
    case slide
    /// A row of slides at their own width that scrolls sideways.
    case scroll
}

/// How a scrolling row comes to rest.
public enum CarouselSnap: String, CaseIterable, Sendable {
    case none
    /// On the start of a slide when one is near.
    case proximity
    /// Always on the start of a slide.
    case mandatory
}

public enum CarouselDirection: String, CaseIterable, Sendable {
    case prev
    case next
}

/// What an arrow of your own is given.
public struct CarouselArrow {
    public let direction: CarouselDirection
    /// It cannot go this way: at either end without `loop`, or a scrolling row at its edge.
    public let disabled: Bool
    /// "Previous slide" or "Next slide".
    public let label: String
    public let action: () -> Void
}

/// Moves a carousel from outside it. Keep one in `@State` and give it to the carousel.
@MainActor
public final class CarouselHandle {
    var go: (Int) -> Void = { _ in }
    var step: (Int) -> Void = { _ in }

    public init() {}

    public func goTo(_ index: Int) { go(index) }
    public func next() { step(1) }
    public func prev() { step(-1) }
}

/// Where a carousel goes.
enum CarouselMath {
    /// The slide asked for: past either end it goes round, or stops there.
    static func target(_ index: Int, count: Int, loop: Bool) -> Int {
        guard count > 0 else { return 0 }
        return loop ? ((index % count) + count) % count : min(max(index, 0), count - 1)
    }

    /// The slide whose start is nearest the row's.
    static func nearest(to offset: CGFloat, starts: [CGFloat]) -> Int {
        starts.indices.min { abs(starts[$0] - offset) < abs(starts[$1] - offset) } ?? 0
    }

    /// Where a scroll that would end at `offset` ends.
    static func rest(_ offset: CGFloat, starts: [CGFloat], snap: CarouselSnap, viewport: CGFloat, content: CGFloat) -> CGFloat {
        guard snap != .none, !starts.isEmpty else { return offset }
        let end = max(0, content - viewport)
        // The end of the row is a place to rest too: its last slides cannot come to the start.
        let places = starts.filter { $0 < end } + [end]
        let place = places[nearest(to: offset, starts: places)]
        return snap == .mandatory || abs(place - offset) < viewport / 3 ? place : offset
    }
}

/// Reads a two-finger swipe: which way it goes is settled by its first move, and one swipe turns
/// one slide.
struct CarouselSwipe {
    static let threshold: CGFloat = 40

    private enum Course { case unsettled, sideways, other }
    private var course = Course.unsettled
    private var travelled: CGFloat = 0
    private var isSpent = false

    /// Whether the carousel keeps the swipe from what is around it.
    var isSideways: Bool { course == .sideways }

    mutating func begin() { self = CarouselSwipe() }

    /// The slide to turn to, once the fingers have gone far enough.
    mutating func move(x: CGFloat, y: CGFloat) -> CarouselDirection? {
        if course == .unsettled, x != 0 || y != 0 { course = abs(x) > abs(y) ? .sideways : .other }
        guard course == .sideways, !isSpent else { return nil }
        travelled += x
        guard abs(travelled) >= Self.threshold else { return nil }
        isSpent = true
        return travelled < 0 ? .next : .prev
    }
}
