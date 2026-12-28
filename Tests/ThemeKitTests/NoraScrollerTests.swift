#if canImport(AppKit)
import AppKit
import Testing
@testable import ThemeKit

@MainActor
@Suite("Nora's scroll bar")
struct NoraScrollerTests {
    @Test("the thumb is at least 32pt and at most 40% of the track")
    func capsThumbLength() {
        let scroller = NoraScroller(frame: NSRect(x: 0, y: 0, width: 16, height: 406))
        scroller.knobProportion = 0.9
        #expect(scroller.targetLength(trackLength: 400) == 160)
        scroller.knobProportion = 0.25
        #expect(scroller.targetLength(trackLength: 400) == 100)
        scroller.knobProportion = 0.01
        #expect(scroller.targetLength(trackLength: 400) == 32)
        #expect(scroller.targetLength(trackLength: 20) == 20)
    }

    @Test("the bar takes 16pt over the edge and no layout width")
    func liesOverTheContent() throws {
        let scroll = makeScrollView(contentHeight: 2000)
        let scroller = try #require(scroll.verticalScroller as? NoraScroller)
        #expect(NoraScroller.scrollerWidth(for: .regular, scrollerStyle: .overlay) == 16)
        #expect(scroll.scrollerStyle == .overlay)
        #expect(scroll.contentView.frame.width == scroll.bounds.width)
        #expect(scroller.trackRect.width == 4)
        #expect(scroller.frame.maxX - scroller.convert(scroller.trackRect, to: scroll).maxX == 3)
    }

    @Test("classic bars stay shown; overlay bars show on scroll and fade after")
    func followsTheSystemSetting() throws {
        let scroll = makeScrollView(contentHeight: 2000)
        let scroller = try #require(scroll.verticalScroller as? NoraScroller)
        scroller.reducesMotion = { false }
        scroller.showsAlways = { true }
        #expect(scroller.visibility == 1)
        #expect(abs(scroller.thumbOpacity - 0.40) < 0.0001)

        scroller.showsAlways = { false }
        scroller.reset()
        #expect(scroller.visibility == 0)
        scroll.nora_scroll(toFraction: 0.5, vertical: true, animated: false)
        #expect(scroller.visibility == 1)
        #expect(abs(scroller.thumbOpacity - 0.30) < 0.0001)
        let now = CACurrentMediaTime()
        scroller.advance(by: 0.016, now: now + 0.9)
        scroller.advance(by: 0.25, now: now + 1.2)
        #expect(scroller.visibility == 0)
    }

    @Test("pointing at the bar widens the thumb over a track")
    func widensWhenPointedAt() throws {
        let scroll = makeScrollView(contentHeight: 2000)
        let scroller = try #require(scroll.verticalScroller as? NoraScroller)
        scroller.reducesMotion = { true }
        scroller.setHovered(true)
        #expect(scroller.trackRect.width == 8)
        #expect(abs(scroller.thumbOpacity - 0.50) < 0.0001)
    }

    @Test("a view with nothing to scroll leaves its edge to the content")
    func passesClicksWhenNothingScrolls() throws {
        let scroll = makeScrollView(contentHeight: 100)
        let scroller = try #require(scroll.verticalScroller as? NoraScroller)
        scroller.knobProportion = 1
        #expect(scroller.hitTest(NSPoint(x: scroller.frame.midX, y: scroller.frame.midY)) == nil)
    }

    @Test("a hidden overlay click only reveals the bar, it does not scroll")
    func hiddenOverlayDoesNotHandleClicks() throws {
        let scroll = makeScrollView(contentHeight: 2000)
        let scroller = try #require(scroll.verticalScroller as? NoraScroller)
        scroller.showsAlways = { false }
        scroller.reset()
        #expect(scroller.visibility == 0)
        #expect(!scroller.shouldHandlePointerDown)
        scroller.setHovered(true)
        #expect(scroller.shouldHandlePointerDown)
    }

    @Test("scrolling by fraction reaches both ends, top first")
    func scrollsByFraction() {
        let scroll = makeScrollView(contentHeight: 2000)
        scroll.nora_scroll(toFraction: 1, vertical: true, animated: false)
        #expect(scroll.contentView.bounds.minY == 1700)
        scroll.nora_scroll(toFraction: 0, vertical: true, animated: false)
        #expect(scroll.contentView.bounds.minY == 0)
        #expect(scroll.nora_scrollRange(vertical: true) == 1700)
    }

    private func makeScrollView(contentHeight: CGFloat) -> NSScrollView {
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 300, height: 300))
        scroll.hasVerticalScroller = true
        scroll.documentView = FlippedView(frame: NSRect(x: 0, y: 0, width: 300, height: contentHeight))
        scroll.adoptNoraScrollers()
        scroll.tile()
        scroll.reflectScrolledClipView(scroll.contentView)
        return scroll
    }
}

private final class FlippedView: NSView {
    override var isFlipped: Bool {
        true
    }
}
#endif
