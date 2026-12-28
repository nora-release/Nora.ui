import Testing
@testable import NoraUI

struct SliderTests {
    @Test func valuesPastTheEndsStayAtThem() {
        #expect(SliderMath.fraction(30, min: 0, max: 100) == 0.3)
        #expect(SliderMath.fraction(140, min: 0, max: 100) == 1)
        #expect(SliderMath.fraction(-5, min: 0, max: 100) == 0)
        #expect(SliderMath.fraction(5, min: 5, max: 5) == 0)
    }

    @Test func pointsLandOnSteps() {
        #expect(SliderMath.value(at: 73, width: 200, min: 0, max: 100, step: 1) == 37)
        #expect(SliderMath.value(at: 73, width: 200, min: 0, max: 100, step: 10) == 40)
        #expect(SliderMath.value(at: -20, width: 200, min: 0, max: 100, step: 1) == 0)
        #expect(SliderMath.value(at: 500, width: 200, min: 0, max: 100, step: 1) == 100)
        #expect(SliderMath.value(at: 50, width: 0, min: 2, max: 100, step: 1) == 2)
    }

    @Test func stepsCountFromMinWithoutRoundingNoise() {
        #expect(SliderMath.snapped(0.31, min: 0, max: 1, step: 0.1) == 0.3)
        #expect(SliderMath.snapped(6, min: 1, max: 10, step: 3) == 7)
        #expect(SliderMath.snapped(0.33, min: 0, max: 1, step: 0) == 0.33)
        #expect(SliderMath.snapped(10, min: 0, max: 10, step: 4) == 10)
    }
}
