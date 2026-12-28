import Testing
import NoraUI

@MainActor
struct TabsTests {
    private let items = [
        TabsItem(key: "unavailable", label: "Unavailable", disabled: true),
        TabsItem(key: "arguments", label: "Arguments"),
        TabsItem(key: "response", label: "Response"),
    ]

    @Test func startsAtTheFirstEnabledTabWithoutADefault() {
        #expect(Tabs.initialKey(items: items, defaultActiveKey: nil) == "arguments")
    }

    @Test func startsAtTheDefaultKeyWhenGiven() {
        #expect(Tabs.initialKey(items: items, defaultActiveKey: "response") == "response")
    }

    @Test func startsAtNothingWhenEveryTabIsDisabled() {
        let disabled = [TabsItem(key: "a", label: "A", disabled: true)]
        #expect(Tabs.initialKey(items: disabled, defaultActiveKey: nil) == nil)
    }
}
