import Testing
@testable import NoraUI

struct SegmentedTests {
    private let entries = [
        SegmentedEntry(value: "a", disabled: false),
        SegmentedEntry(value: "b", disabled: true),
        SegmentedEntry(value: "c", disabled: false),
    ]

    @Test func arrowsSkipDisabledAndWrap() {
        #expect(SegmentedLogic.step(from: "a", by: 1, in: entries) == AnyHashable("c"))
        #expect(SegmentedLogic.step(from: "c", by: 1, in: entries) == AnyHashable("a"))
        #expect(SegmentedLogic.step(from: "a", by: -1, in: entries) == AnyHashable("c"))
    }

    @Test func fromNothingStartsAtAnEnd() {
        #expect(SegmentedLogic.step(from: nil, by: 1, in: entries) == AnyHashable("a"))
        #expect(SegmentedLogic.step(from: nil, by: -1, in: entries) == AnyHashable("c"))
        #expect(SegmentedLogic.step(from: nil, by: 1, in: []) == nil)
    }

    @Test func stringOptionIsItsOwnLabel() {
        let options: [SegmentedOption<String>] = ["Light", "Dark"]
        #expect(options.map(\.label) == ["Light", "Dark"])
        #expect(options.map(\.value) == ["Light", "Dark"])
    }
}
