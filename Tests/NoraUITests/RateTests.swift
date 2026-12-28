import Testing
@testable import NoraUI

struct RateTests {
    @Test func fillsAnyFractionOfAStar() {
        #expect((0 ..< 5).map { RateMath.fill(of: $0, value: 2.25) } == [1, 1, 0.25, 0, 0])
        #expect(RateMath.clamped(9, count: 5) == 5)
        #expect(RateMath.clamped(-1, count: 5) == 0)
    }

    @Test func aPointPicksTheStarUnderIt() {
        func at(_ x: Double, half: Bool = false) -> Double? {
            RateMath.value(at: x, size: 20, gap: 10, count: 5, allowHalf: half)
        }
        #expect(at(1) == 1)
        #expect(at(5, half: true) == 0.5)
        #expect(at(15, half: true) == 1)
        #expect(at(25) == nil)
        #expect(at(31) == 2)
        #expect(at(139) == 5)
        #expect(at(151) == nil)
        #expect(at(-1) == nil)
    }

    @Test func keysStepOntoWholeStepsAndStopAtTheEnds() {
        #expect(RateMath.stepped(3.5, by: 1, allowHalf: true, count: 5) == 4)
        #expect(RateMath.stepped(4.3, by: -1, allowHalf: false, count: 5) == 3)
        #expect(RateMath.stepped(5, by: 1, allowHalf: false, count: 5) == 5)
        #expect(RateMath.stepped(0, by: -1, allowHalf: true, count: 5) == 0)
    }

    @Test func saysItsValueInWords() {
        #expect(RateMath.spoken(4.3, count: 5) == "4.3 out of 5")
        #expect(RateMath.spoken(3, count: 5) == "3 out of 5")
        #expect(RateMath.reviews(1284) == "1,284 reviews")
        #expect(RateMath.reviews(1) == "1 review")
    }
}
