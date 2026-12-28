import Testing
@testable import NoraUI

struct FollowUpTests {
    @Test func aStringIsBothTheLabelAndTheMessage() {
        let item: FollowUpItem = "Export as CSV"
        #expect(item.label == "Export as CSV")
        #expect(item.sends == "Export as CSV")
    }

    @Test func anItemCanSendMoreThanItsLabel() {
        let item = FollowUpItem(label: "Explain", message: "Explain it step by step.")
        #expect(item.sends == "Explain it step by step.")
        #expect(FollowUpItem(label: "Explain").sends == "Explain")
    }
}
