import CoreGraphics
import Testing
@testable import NoraUI

@Suite struct ScrollAreaTests {
    private let viewport = CGSize(width: 300, height: 200)

    @Test func atTheTopOnlyTheBottomFades() {
        let fades = ScrollAreaEdges.fades(content: CGRect(x: 0, y: 0, width: 300, height: 600), viewport: viewport)
        #expect(fades == ScrollAreaEdges(top: 0, bottom: 40, leading: 0, trailing: 0))
    }

    @Test func fadeGrowsWithTheDistanceScrolled() {
        let fades = ScrollAreaEdges.fades(content: CGRect(x: 0, y: -12, width: 300, height: 600), viewport: viewport)
        #expect(fades.top == 12)
        #expect(fades.bottom == 40)
    }

    @Test func atTheEndOnlyTheStartFades() {
        let fades = ScrollAreaEdges.fades(content: CGRect(x: -500, y: 0, width: 800, height: 200), viewport: viewport)
        #expect(fades == ScrollAreaEdges(top: 0, bottom: 0, leading: 40, trailing: 0))
    }

    @Test func onlyTheEdgesAskedForFade() {
        let fades = ScrollAreaEdges(top: 12, bottom: 40, leading: 30, trailing: 40)
        #expect(fades.only(.vertical) == ScrollAreaEdges(top: 12, bottom: 40, leading: 0, trailing: 0))
        #expect(fades.only(.horizontal) == ScrollAreaEdges(top: 0, bottom: 0, leading: 30, trailing: 40))
        #expect(fades.only(.both) == fades)
        #expect(fades.only(.none) == ScrollAreaEdges())
    }

    @Test func trueMeansVertical() {
        let fade: ScrollAreaFade = true
        #expect(fade == .vertical)
    }
}
