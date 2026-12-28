import Testing
@testable import NoraUI

struct ToggleGroupTests {
    private let days = ["mon", "tue", "wed"]

    @Test func oneChoiceCannotBeLetGo() {
        #expect(ToggleGroupLogic.pressed("mon", on: ["mon"], multiple: false, order: days) == ["mon"])
        #expect(ToggleGroupLogic.pressed("tue", on: ["mon"], multiple: false, order: days) == ["tue"])
    }

    @Test func anyNumberToggleAndKeepTheOptionsOrder() {
        #expect(ToggleGroupLogic.pressed("mon", on: ["wed"], multiple: true, order: days) == ["mon", "wed"])
        #expect(ToggleGroupLogic.pressed("wed", on: ["wed"], multiple: true, order: days) == [])
    }

    @Test func pillsMeasureAsSegmentedDoes() {
        #expect(ToggleGroupMetrics(size: .middle, variant: .segmented).height == SegmentedSize.middle.height)
        #expect(ToggleGroupMetrics(size: .small, variant: .segmented).height == SegmentedSize.small.height)
        #expect(ToggleGroupMetrics(size: .middle, variant: .outlined).height == 28)
    }
}
