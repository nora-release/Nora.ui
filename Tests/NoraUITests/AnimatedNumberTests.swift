import Foundation
import Testing
@testable import NoraUI

struct AnimatedNumberTests {
    private let start = Date(timeIntervalSinceReferenceDate: 1000)

    private func after(_ seconds: Double) -> Date { start.addingTimeInterval(seconds) }

    @Test func itShowsItsFirstValueAtOnce() {
        #expect(NumberCount(at: 12480).value(at: start) == 12480)
    }

    @Test func itEasesToANewValueAndLandsExactlyOnIt() {
        let count = NumberCount(from: 0, to: 1000, start: start, duration: 0.5)
        #expect(count.value(at: start) == 0)
        #expect(count.value(at: after(0.25)) == 875)
        #expect(count.value(at: after(0.5)) == 1000)
        #expect(count.value(at: after(9)) == 1000)
        // A frame timed before the change does not go back past the start.
        #expect(count.value(at: after(-0.01)) == 0)
    }

    @Test func aChangeOnTheWayGoesOnFromTheNumberOnScreen() {
        let first = NumberCount(from: 0, to: 1000, start: start, duration: 0.5)
        let second = NumberCount(from: first.value(at: after(0.25)), to: 0, start: after(0.25), duration: 0.5)
        #expect(second.value(at: after(0.25)) == 875)
        #expect(second.value(at: after(0.75)) == 0)
    }

    @Test func withNoTimeItIsThereAtOnce() {
        #expect(NumberCount(from: 1, to: 50, start: start, duration: 0).value(at: start) == 50)
    }

    @Test func itIsRoundedUnlessWrittenAnotherWay() {
        #expect(NumberCount.text(12480.4) == 12480.formatted())
        #expect(NumberCount.text(-0.3) == "0")
    }
}
