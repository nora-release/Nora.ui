#if canImport(AppKit)
import AppKit
import Testing
@testable import ThemeKit

/// SplitMix64: the same views from the same seed, on every machine.
private struct Seeded: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

@MainActor
@Suite("Nora's scroll bar in any view")
struct NoraScrollerPropertyTests {
    private final class Document: NSView {
        var runsDown = true
        override var isFlipped: Bool { runsDown }
    }

    private func scrollView(size: NSSize, content: NSSize, flipped: Bool) -> NSScrollView {
        let scroll = NSScrollView(frame: NSRect(origin: .zero, size: size))
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = true
        let document = Document(frame: NSRect(origin: .zero, size: content))
        document.runsDown = flipped
        scroll.documentView = document
        scroll.adoptNoraScrollers()
        scroll.tile()
        scroll.reflectScrolledClipView(scroll.contentView)
        return scroll
    }

    /// The thumb stands in its track where the reader stands in the content, whichever way the
    /// content's coordinates run, and stays there while its length and width change.
    @Test("puts the thumb where the reader is")
    func followsTheReader() throws {
        var random = Seeded(state: 1)
        for _ in 0 ..< 400 {
            let size = NSSize(width: .random(in: 60 ... 900, using: &random), height: .random(in: 60 ... 900, using: &random))
            let content = NSSize(width: size.width * .random(in: 1.01 ... 40, using: &random), height: size.height * .random(in: 1.01 ... 40, using: &random))
            let flipped = Bool.random(using: &random)
            let scroll = scrollView(size: size, content: content, flipped: flipped)
            for vertical in [true, false] {
                let scroller = try #require((vertical ? scroll.verticalScroller : scroll.horizontalScroller) as? NoraScroller)
                let stills = Bool.random(using: &random)
                scroller.reducesMotion = { stills }
                /// The start of the thumb from the start of the content, and how far it can go.
                func place() -> (start: CGFloat, travel: CGFloat) {
                    let (track, thumb) = (scroller.trackRect, scroller.thumbRect)
                    #expect(track.insetBy(dx: -0.01, dy: -0.01).contains(thumb), "\(thumb) leaves \(track)")
                    #expect(scroller.bounds.contains(track))
                    let shown = (track: scroller.convert(track, to: scroll), thumb: scroller.convert(thumb, to: scroll))
                    guard vertical else { return (shown.thumb.minX - shown.track.minX, track.width - thumb.width) }
                    return (scroll.isFlipped ? shown.thumb.minY - shown.track.minY : shown.track.maxY - shown.thumb.maxY, track.height - thumb.height)
                }
                var fractions = (0 ..< 6).map { _ in Double.random(in: 0 ... 1, using: &random) } + [0, 1]
                fractions.shuffle(using: &random)
                for fraction in fractions {
                    if Bool.random(using: &random) { scroller.setHovered(.random(using: &random)) }
                    scroll.nora_scroll(toFraction: fraction, vertical: vertical, animated: false)
                    let range = scroll.nora_scrollRange(vertical: vertical)
                    let clip = scroll.contentView
                    let read = vertical ? (clip.isFlipped ? clip.bounds.minY : range - clip.bounds.minY) : clip.bounds.minX
                    #expect(abs(read - range * fraction) <= 1)
                    let (start, travel) = place()
                    // The clip view rests on whole points, so the thumb may stand a point's worth away.
                    #expect(abs(start - travel * fraction) <= travel / range + 0.01, "at \(fraction) the thumb is at \(start) of \(travel)")
                    scroller.advance(by: .random(in: 0 ... 0.3, using: &random), now: CACurrentMediaTime())
                    _ = place()
                }
                scroller.setHovered(false)
                for _ in 0 ..< 200 { scroller.advance(by: 0.016, now: CACurrentMediaTime()) }
                let length = scroller.trackLength - place().travel
                #expect(length >= min(NoraScroller.Metrics.minimumLength, scroller.trackLength) - 0.01)
                #expect(length <= max(NoraScroller.Metrics.minimumLength, scroller.trackLength * NoraScroller.Metrics.maximumShare) + 0.01)
            }
        }
    }

    /// Dragging the thumb takes the content with the pointer, and a press beside it turns a page
    /// that way, whichever way the content's coordinates run.
    @Test("scrolls by a drag of the thumb and by a press beside it")
    func scrollsByPointer() throws {
        var random = Seeded(state: 3)
        for _ in 0 ..< 200 {
            let size = NSSize(width: .random(in: 120 ... 900, using: &random), height: .random(in: 120 ... 900, using: &random))
            let content = NSSize(width: size.width * .random(in: 1.2 ... 30, using: &random), height: size.height * .random(in: 1.2 ... 30, using: &random))
            let scroll = scrollView(size: size, content: content, flipped: .random(using: &random))
            let window = NSWindow(contentRect: scroll.frame, styleMask: .borderless, backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            defer { window.close() }
            window.contentView = scroll
            let vertical = Bool.random(using: &random)
            let scroller = try #require((vertical ? scroll.verticalScroller : scroll.horizontalScroller) as? NoraScroller)
            scroller.reducesMotion = { true }
            scroller.showsAlways = { true }
            scroller.usesSystemBar = { false }
            scroll.nora_scroll(toFraction: .random(in: 0 ... 1, using: &random), vertical: vertical, animated: false)

            func along(_ value: CGFloat) -> NSPoint { vertical ? NSPoint(x: scroller.bounds.midX, y: value) : NSPoint(x: value, y: scroller.bounds.midY) }
            func event(_ type: NSEvent.EventType, at place: CGFloat) throws -> NSEvent {
                try #require(NSEvent.mouseEvent(with: type, location: scroller.convert(along(place), to: nil), modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                                windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
            }
            let (track, thumb, range) = (scroller.trackRect, scroller.thumbRect, scroll.nora_scrollRange(vertical: vertical))
            let (start, end) = vertical ? (thumb.minY, thumb.maxY) : (thumb.minX, thumb.maxX)
            let (first, last) = vertical ? (track.minY, track.maxY) : (track.minX, track.maxX)
            let before = scroller.doubleValue
            let grab = CGFloat.random(in: start ... end, using: &random)
            let place = CGFloat.random(in: first - 40 ... last + 40, using: &random)
            var moves = [try event(.leftMouseDragged, at: .random(in: first ... last, using: &random)), try event(.leftMouseDragged, at: place), try event(.leftMouseUp, at: place)]
            scroller.nextDragEvent = { moves.isEmpty ? nil : moves.removeFirst() }
            scroller.mouseDown(with: try event(.leftMouseDown, at: grab))
            #expect(moves.isEmpty && !scroller.isDragging)
            let travel = Double(last - first - (end - start))
            #expect(abs(scroller.doubleValue - min(1, max(0, before + Double(place - grab) / travel))) <= 1 / Double(range) + 0.001)

            let (from, now) = (scroller.doubleValue, scroller.thumbRect)
            let beside = [vertical ? now.minY : now.minX, vertical ? now.maxY : now.maxX]
            let press = Bool.random(using: &random) ? (first + beside[0]) / 2 : (last + beside[1]) / 2
            guard press < beside[0] - 0.5 || press > beside[1] + 0.5 else { continue }
            scroller.mouseDown(with: try event(.leftMouseDown, at: press))
            let page = Double((vertical ? size.height : size.width) * NoraScroller.Metrics.pageShare / range) * (press > beside[1] ? 1 : -1)
            #expect(abs(scroller.doubleValue - min(1, max(0, from + page))) <= 1 / Double(range) + 0.001)
        }
    }

    /// The bar shows while the reader scrolls or points at it and leaves a moment after. Until it
    /// shows, a press on its edge is not taken for one on the bar.
    @Test("shows while it is used and takes no press while it is hidden")
    func showsWhileUsed() throws {
        var random = Seeded(state: 2)
        for _ in 0 ..< 200 {
            let scroll = scrollView(size: NSSize(width: 300, height: 300), content: NSSize(width: 300, height: 3000), flipped: true)
            let scroller = try #require(scroll.verticalScroller as? NoraScroller)
            let (always, stills) = (Int.random(in: 0 ..< 4, using: &random) == 0, Bool.random(using: &random))
            scroller.showsAlways = { always }
            scroller.reducesMotion = { stills }
            scroller.usesSystemBar = { false }
            scroller.reset()
            var idle: CFTimeInterval = 10
            for _ in 0 ..< 30 {
                switch Int.random(in: 0 ..< 5, using: &random) {
                case 0:
                    scroll.nora_scroll(toFraction: scroller.doubleValue < 0.5 ? 1 : 0, vertical: true, animated: false)
                    idle = 0
                case 1, 2:
                    let points = Bool.random(using: &random)
                    if scroller.isHovered != points { idle = 0 }
                    scroller.setHovered(points)
                default:
                    let step = CFTimeInterval.random(in: 0.01 ... 0.6, using: &random)
                    idle += step
                    scroller.advance(by: step, now: CACurrentMediaTime() + idle)
                }
                let visibility = scroller.visibility
                if always || scroller.isHovered || idle < NoraScroller.Metrics.hideDelay {
                    #expect(visibility == 1, "gone \(idle)s after it was used")
                }
                #expect((0 ... 1).contains(visibility))
                #expect(scroller.shouldHandlePointerDown == (visibility > 0 || scroller.isHovered))
                #expect((NoraScroller.Metrics.restThickness ... NoraScroller.Metrics.hoverThickness).contains(scroller.trackRect.width))
                #expect((NoraScroller.Opacity.overlay ... NoraScroller.Opacity.dragged).contains(scroller.thumbOpacity))
            }
            scroller.setHovered(false)
            for step in 1 ... 6 { scroller.advance(by: 0.5, now: CACurrentMediaTime() + Double(step) * 0.5) }
            #expect(scroller.visibility == (always ? 1 : 0))
        }
    }
}
#endif
