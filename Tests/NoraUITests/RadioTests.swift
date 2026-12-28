import Testing
@testable import NoraUI

struct RadioTests {
    @Test func indicatorIsSixAtDefaultAndThreeEighthsOtherwise() {
        #expect(RadioMetrics.indicator(size: 16) == 6)
        #expect(RadioMetrics.indicator(size: 20) == 8)
        #expect(RadioMetrics.indicator(size: 32) == 12)
    }

    @Test func labelGapIsHalfACustomSize() {
        #expect(RadioMetrics.gap(size: 16) == 8)
        #expect(RadioMetrics.gap(size: 21) == 10)
    }

    @Test func pillsAndCardsSitCloser() {
        #expect(RadioMetrics.groupGap(.list) == 12)
        #expect(RadioMetrics.groupGap(.pills) == 8)
        #expect(RadioMetrics.groupGap(.cards) == 8)
    }

    @Test func stringOptionIsItsOwnLabel() {
        let option: RadioGroupOption = "https"
        #expect(option.label == "https")
        #expect(option.description == nil)
    }
}
