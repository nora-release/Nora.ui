import Testing
@testable import NoraUI

struct CheckboxTests {
    @Test func radiusFollowsSize() {
        #expect(CheckboxMetrics.radius(size: 16, shape: .square) == 4)
        #expect(CheckboxMetrics.radius(size: 20, shape: .square) == 5)
        #expect(CheckboxMetrics.radius(size: 12, shape: .square) == 4)
        #expect(CheckboxMetrics.radius(size: 20, shape: .circle) == 10)
    }

    @Test func gapIsHalfACustomSize() {
        #expect(CheckboxMetrics.gap(size: 16) == 8)
        #expect(CheckboxMetrics.gap(size: 21) == 10)
    }

    @Test func markScalesByShape() {
        #expect(CheckboxMetrics.mark(size: 16, shape: .square) == 12)
        #expect(CheckboxMetrics.mark(size: 50, shape: .circle) == 33)
    }

    @Test func groupKeepsTheOptionsOrder() {
        let order = ["apple", "banana", "cherry"]
        #expect(CheckboxMetrics.toggled(["cherry"], value: "apple", on: true, order: order) == ["apple", "cherry"])
        #expect(CheckboxMetrics.toggled(["apple", "cherry"], value: "apple", on: false, order: order) == ["cherry"])
        #expect(CheckboxMetrics.toggled(["kiwi"], value: "banana", on: true, order: order) == ["banana", "kiwi"])
    }

    @Test func aStringIsAnOption() {
        let option: CheckboxGroupOption = "apple"
        #expect(option.value == "apple")
        #expect(option.label == "apple")
        #expect(option.description == nil)
        #expect(!option.disabled)
    }
}
