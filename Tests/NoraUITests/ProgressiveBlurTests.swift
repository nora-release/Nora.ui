import CoreGraphics
import Testing
@testable import NoraUI

@Suite struct ProgressiveBlurTests {
    @Test func layersDoubleTowardTheEdge() {
        let layers = ProgressiveBlurMath.layers(count: 3, maxBlur: 12)
        #expect(layers.map(\.blur) == [3, 6, 12])
        #expect(layers.map(\.start) == [0, 0.33333, 0.66667])
        #expect(layers.map(\.end) == [0.33333, 0.66667, 1])
    }

    @Test func layersAndBlurAreClamped() {
        #expect(ProgressiveBlurMath.layers(count: 0, maxBlur: 12).count == 1)
        #expect(ProgressiveBlurMath.layers(count: 20, maxBlur: 12).count == 8)
        #expect(ProgressiveBlurMath.layers(count: 1, maxBlur: 40).map(\.blur) == [12])
        #expect(ProgressiveBlurMath.layers(count: 2, maxBlur: -3).map(\.blur) == [0, 0])
    }

    @Test func gradientAloneDoublesItsOpacity() {
        #expect(ProgressiveBlurMath.gradientOpacity(0.5, blurred: true) == 0.5)
        #expect(ProgressiveBlurMath.gradientOpacity(0.3, blurred: false) == 0.6)
        #expect(ProgressiveBlurMath.gradientOpacity(0.8, blurred: false) == 1)
    }
}

@Suite struct ProgressiveBlurBandTests {
    private let viewport = CGRect(x: 0, y: 300, width: 200, height: 100)

    @Test func bandSitsOnTheVisibleEdge() {
        #expect(ProgressiveBlurMath.band(in: viewport, position: .bottom, height: 40) == CGRect(x: 0, y: 360, width: 200, height: 40))
        #expect(ProgressiveBlurMath.band(in: viewport, position: .top, height: 40) == CGRect(x: 0, y: 300, width: 200, height: 40))
        #expect(ProgressiveBlurMath.band(in: viewport, position: .right, height: 40) == CGRect(x: 160, y: 300, width: 40, height: 100))
    }

    @Test func bandIsNoDeeperThanTheViewport() {
        #expect(ProgressiveBlurMath.band(in: viewport, position: .bottom, height: 400).height == 100)
    }
}
