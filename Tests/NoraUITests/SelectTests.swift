import Testing
@testable import NoraUI

struct SelectTagsTests {
    @Test func textWithoutASeparatorIsStillBeingTyped() {
        #expect(SelectTags.split("foo", separators: [","]) == nil)
    }

    @Test func eachSeparatorEndsATagAndKeepsWhatFollows() throws {
        let split = try #require(SelectTags.split("foo, bar;baz", separators: [",", ";"]))
        #expect(split.tags == ["foo", "bar"])
        #expect(split.rest == "baz")
    }

    @Test func emptyTagsBetweenSeparatorsAreDropped() throws {
        let split = try #require(SelectTags.split("a,,b, ", separators: [",", " "]))
        #expect(split.tags == ["a", "b"])
        #expect(split.rest == "")
    }
}

struct SelectFilterTests {
    private let orange = SelectOption("Orange", value: "orange")

    @Test func searchMatchesTheLabelIgnoringCase() {
        let filter: SelectFilterOption<String> = true
        #expect(filter.keeps(orange, for: "ORA"))
        #expect(!filter.keeps(orange, for: "zzz"))
    }

    @Test func turnedOffItKeepsEveryOption() {
        let filter: SelectFilterOption<String> = false
        #expect(filter.keeps(orange, for: "zzz"))
    }
}

@MainActor
struct SelectModelTests {
    private func model(search: String = "", selected: [String] = []) -> SelectModel<String> {
        let model = SelectModel<String>()
        model.options = [
            .group("Citrus", [SelectOption("Orange", value: "orange"), SelectOption("Lemon", value: "lemon")]),
            .group("Berry", disabled: true, [SelectOption("Strawberry", value: "strawberry")]),
            .option("Banana", value: "banana"),
        ]
        model.search = search
        model.selected = selected
        return model
    }

    @Test func aDisabledGroupDisablesItsOptions() {
        #expect(model().choosable == ["orange", "lemon", "banana"])
    }

    @Test func searchDropsGroupsLeftEmpty() {
        let rows = model(search: "ban").rows
        #expect(rows.count == 1)
        #expect(rows.first?.id == AnyHashable("banana"))
    }

    @Test func highlightStartsAtTheSelectedOption() {
        let model = model(selected: ["lemon"])
        model.resetHighlight()
        #expect(model.highlighted == "lemon")
    }

    @Test func highlightWrapsAroundTheChoosableOptions() {
        let model = model()
        model.highlighted = "banana"
        model.moveHighlight(by: 1)
        #expect(model.highlighted == "orange")
        model.moveHighlight(by: -1)
        #expect(model.highlighted == "banana")
    }
}
