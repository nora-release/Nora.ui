import Testing
@testable import NoraUI

struct SwitchTests {
    @Test func thumbTravelsAcrossTheTrack() {
        let metrics = SwitchMetrics(size: .default, stretchOnPress: true)
        #expect(metrics.thumbOffset(checked: false, pressed: false, trackWidth: 36) == 0)
        #expect(metrics.thumbOffset(checked: true, pressed: false, trackWidth: 36) == 14)
        #expect(metrics.thumbOffset(checked: true, pressed: true, trackWidth: 36) == 10)
        #expect(metrics.thumbOffset(checked: true, pressed: false, trackWidth: 50) == 28)
    }

    @Test func smallSwitchMatchesLobe() {
        let metrics = SwitchMetrics(size: .small, stretchOnPress: true)
        #expect(metrics.thumbOffset(checked: true, pressed: false, trackWidth: 28) == 12)
        #expect(metrics.thumbOffset(checked: true, pressed: true, trackWidth: 28) == 8)
        #expect(metrics.thumbWidth(pressed: true) == 16)
    }

    @Test func thumbStaysPutWithoutStretch() {
        let metrics = SwitchMetrics(size: .default, stretchOnPress: false)
        #expect(metrics.thumbWidth(pressed: true) == 18)
        #expect(metrics.thumbOffset(checked: true, pressed: true, trackWidth: 36) == 14)
    }
}
