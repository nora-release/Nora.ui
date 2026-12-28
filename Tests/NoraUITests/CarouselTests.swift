import SwiftUI
import Testing
@testable import NoraUI

struct CarouselTests {
    @Test func pastEitherEndItGoesRoundOrStops() {
        #expect(CarouselMath.target(3, count: 3, loop: true) == 0)
        #expect(CarouselMath.target(-1, count: 3, loop: true) == 2)
        #expect(CarouselMath.target(3, count: 3, loop: false) == 2)
        #expect(CarouselMath.target(-1, count: 3, loop: false) == 0)
        #expect(CarouselMath.target(5, count: 0, loop: true) == 0)
    }

    @Test func theNearestSlideIsTheOneWhoseStartIs() {
        #expect(CarouselMath.nearest(to: 90, starts: [0, 100, 200]) == 1)
        #expect(CarouselMath.nearest(to: 40, starts: [0, 100, 200]) == 0)
        #expect(CarouselMath.nearest(to: 40, starts: []) == 0)
    }

    @Test func aRowRestsOnASlideNearEnough() {
        func rest(_ offset: CGFloat, _ snap: CarouselSnap) -> CGFloat {
            CarouselMath.rest(offset, starts: [0, 200, 400, 600], snap: snap, viewport: 240, content: 790)
        }
        #expect(rest(230, .proximity) == 200)
        #expect(rest(295, .proximity) == 295)
        #expect(rest(295, .mandatory) == 200)
        #expect(rest(230, .none) == 230)
        // Its last slide cannot come to the start, so the row's end is where it rests.
        #expect(rest(545, .mandatory) == 550)
    }

    @Test func oneSwipeTurnsOneSlide() {
        var swipe = CarouselSwipe()
        swipe.begin()
        #expect(swipe.move(x: -15, y: 3) == nil)
        #expect(swipe.isSideways)
        #expect(swipe.move(x: -30, y: 0) == .next)
        #expect(swipe.move(x: -200, y: 0) == nil)
        swipe.begin()
        #expect(swipe.move(x: 50, y: 0) == .prev)
    }

    @Test func aSwipeUpOrDownIsNotTheCarousels() {
        var swipe = CarouselSwipe()
        #expect(swipe.move(x: 2, y: -9) == nil)
        #expect(swipe.move(x: -300, y: 0) == nil)
        #expect(!swipe.isSideways)
    }

    @MainActor @Test func itIsAsTallAsItsTallestSlideOrTheOneThatShows() {
        func height(_ index: Int, adaptive: Bool) -> CGFloat {
            NSHostingController(rootView: CarouselTrack(index: index, isAdaptive: adaptive) {
                Color.clear.frame(height: 160)
                Color.clear.frame(height: 220)
            }).sizeThatFits(in: CGSize(width: 300, height: 1000)).height
        }
        #expect(height(0, adaptive: false) == 220)
        #expect(height(0, adaptive: true) == 160)
        #expect(height(1, adaptive: true) == 220)
    }

    @MainActor @Test func aSwipeOverItIsKeptAndTurnsIt() {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 200, height: 200), styleMask: .borderless, backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        let reader = CarouselSwipeReader.Reader(frame: NSRect(x: 0, y: 0, width: 100, height: 100))
        window.contentView?.addSubview(reader)
        var turned: [CarouselDirection] = []
        reader.turn = { turned.append($0) }
        defer { reader.stop() }

        func swipe(at x: CGFloat, by delta: CGFloat) -> [Bool] {
            [(NSEvent.Phase.began, 0), (.changed, delta), (.changed, delta), (.ended, 0)].map { phase, delta in
                reader.read(Swipe(phase: phase, x: delta, at: NSPoint(x: x, y: 50), in: window))
            }
        }
        #expect(swipe(at: 50, by: -30) == [false, true, true, true])
        #expect(turned == [.next])
        // Beside it, and with a wheel, it stays out of the way.
        #expect(swipe(at: 150, by: -30) == [false, false, false, false])
        #expect(!reader.read(Swipe(phase: [], x: -90, at: NSPoint(x: 50, y: 50), in: window)))
        #expect(turned == [.next])
    }
}

private final class Swipe: NSEvent {
    private var fake: (phase: NSEvent.Phase, x: CGFloat, at: NSPoint, window: NSWindow)?

    convenience init(phase: NSEvent.Phase, x: CGFloat, at: NSPoint, in window: NSWindow) {
        self.init()
        fake = (phase, x, at, window)
    }

    override var phase: NSEvent.Phase { fake?.phase ?? [] }
    override var momentumPhase: NSEvent.Phase { [] }
    override var scrollingDeltaX: CGFloat { fake?.x ?? 0 }
    override var scrollingDeltaY: CGFloat { 0 }
    override var locationInWindow: NSPoint { fake?.at ?? .zero }
    override var window: NSWindow? { fake?.window }
}
