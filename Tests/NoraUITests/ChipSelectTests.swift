import Testing
@testable import NoraUI

struct ChipSelectTests {
    private let order = ["deploys", "incidents", "billing"]

    @Test func picksKeepTheOptionsOrder() {
        #expect(ChipSelectLogic.toggled(["billing"], value: "deploys", order: order) == ["deploys", "billing"])
        #expect(ChipSelectLogic.toggled(["deploys", "billing"], value: "deploys", order: order) == ["billing"])
    }

    @Test func counterShowsOnlyWhileSomethingIsPicked() {
        #expect(ChipSelectLogic.count(0, text: "{count} selected") == nil)
        #expect(ChipSelectLogic.count(2, text: "{count} selected") == "2 selected")
        #expect(ChipSelectLogic.count(3, text: "Picked {count}") == "Picked 3")
    }
}
