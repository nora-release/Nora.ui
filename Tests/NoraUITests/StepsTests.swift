import Testing
@testable import NoraUI

struct StepsTests {
    @Test func currentFinishesTheStepsBeforeItAndKeepsTheRestWaiting() {
        let item = StepItem(title: "Step")
        #expect(Steps.status(index: 0, current: 1, item: item) == .finish)
        #expect(Steps.status(index: 1, current: 1, item: item) == .process)
        #expect(Steps.status(index: 2, current: 1, item: item) == .wait)
    }

    @Test func anItemsOwnStatusWins() {
        #expect(Steps.status(index: 0, current: 1, item: StepItem(status: .error)) == .error)
        #expect(Steps.status(index: 3, current: nil, item: StepItem(status: .finish)) == .finish)
    }

    @Test func withoutCurrentEveryStepIsAGuideStep() {
        #expect(Steps.status(index: 0, current: nil, item: StepItem(title: "Step")) == nil)
    }

    @Test func enumsCarryLobesSpellings() {
        #expect(StepStatus.allCases.map(\.rawValue) == ["wait", "process", "finish", "error"])
        #expect(StepsVariant.allCases.map(\.rawValue) == ["default", "dot"])
    }
}
