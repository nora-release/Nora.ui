import CoreGraphics
import Testing
@testable import NoraUI

@Suite struct ScrollShadowTests {
    private let viewport = CGSize(width: 300, height: 200)

    @Test func edgesShowPastTheOffset() {
        let atTop = ScrollShadowEdges.overflow(content: CGRect(x: 0, y: -4, width: 300, height: 600), viewport: viewport, orientation: .vertical, offset: 8)
        #expect(atTop == ScrollShadowEdges(bottom: true))
        let scrolled = ScrollShadowEdges.overflow(content: CGRect(x: 0, y: -100, width: 300, height: 600), viewport: viewport, orientation: .vertical, offset: 8)
        #expect(scrolled == ScrollShadowEdges(top: true, bottom: true))
    }

    @Test func contentThatFitsShowsNone() {
        let fits = ScrollShadowEdges.overflow(content: CGRect(x: 0, y: 0, width: 300, height: 120), viewport: viewport, orientation: .vertical, offset: 0)
        #expect(fits == ScrollShadowEdges())
    }

    @Test func horizontalWatchesLeftAndRight() {
        let edges = ScrollShadowEdges.overflow(content: CGRect(x: -500, y: 0, width: 800, height: 600), viewport: viewport, orientation: .horizontal, offset: 8)
        #expect(edges == ScrollShadowEdges(left: true))
    }
}
