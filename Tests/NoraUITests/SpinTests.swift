import CoreGraphics
import Testing
@testable import NoraUI

struct SpinTests {
    @Test func sizesAreLobeHubs() {
        #expect(SpinSize.small.side == 14)
        #expect(SpinSize.middle.side == 20)
        #expect(SpinSize.large.side == 32)
        #expect(SpinSize.points(48).side == 48)
    }

    @Test func aMarkLeavesTheLoaderRoundIt() {
        for side in [14, 20, 32] as [CGFloat] {
            let ring = side / 2 - SpinMetrics.orbitLine(side)
            // Even a square one's corners stay inside the ring.
            #expect(SpinMetrics.mark(side) / 2 * 1.414 < ring)
        }
    }

    @Test func percentStaysBetween0And100() {
        #expect(SpinMetrics.clamped(-5) == 0)
        #expect(SpinMetrics.clamped(140) == 100)
    }

    @Test func networkHasNineNodesAndEighteenLines() {
        #expect(SpinNetwork.nodes.count == 9)
        #expect(SpinNetwork.lines.count == 18)
    }

    @Test func smallGlyphsKeepNodesVisible() {
        #expect(SpinNetwork.minimum(6, side: 100, floor: 2) == 6)
        #expect(SpinNetwork.minimum(6, side: 14, floor: 2) > 14)
    }

    @Test func pulseGoesUpAndBack() {
        #expect(SpinNetwork.pulse(0, low: 0.3) == 0.3)
        #expect(abs(SpinNetwork.pulse(0.5, low: 0.3) - 1) < 0.0001)
        #expect(SpinNetwork.phase(2.5) == 0.25)
        #expect(SpinNetwork.phase(0, delay: 0.5) == 0.75)
    }
}
