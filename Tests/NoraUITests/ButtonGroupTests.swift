import Testing
@testable import NoraUI

struct ButtonGroupTests {
    @Test func arrowsWrapThroughEnabledChoices() {
        let enabled = ["monthly", "quarterly", "yearly"]
        #expect(ButtonGroupLogic.step(from: "yearly", by: 1, in: enabled) == "monthly")
        #expect(ButtonGroupLogic.step(from: "monthly", by: -1, in: enabled) == "yearly")
        #expect(ButtonGroupLogic.step(from: "monthly", by: 1, in: enabled) == "quarterly")
    }

    @Test func fromNothingStartsAtAnEnd() {
        #expect(ButtonGroupLogic.step(from: nil, by: 1, in: ["a", "b"]) == "a")
        #expect(ButtonGroupLogic.step(from: "gone", by: -1, in: ["a", "b"]) == "b")
        #expect(ButtonGroupLogic.step(from: "a", by: 1, in: []) == nil)
    }
}
