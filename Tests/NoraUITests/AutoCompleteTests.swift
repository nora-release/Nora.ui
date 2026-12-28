import Testing
@testable import NoraUI

@MainActor
struct AutoCompleteTests {
    private let options: [AutoCompleteOption] = [
        "claude-opus", "claude-sonnet", AutoCompleteOption("legacy", label: "Légacy", disabled: true), "gpt-5",
    ]

    @Test func filtersByValueOrLabelIgnoringCaseAndAccents() {
        #expect(AutoCompleteModel.filter(options, by: "").count == 4)
        #expect(AutoCompleteModel.filter(options, by: "CLAUDE").map(\.value) == ["claude-opus", "claude-sonnet"])
        #expect(AutoCompleteModel.filter(options, by: "lega").map(\.value) == ["legacy"])
        #expect(AutoCompleteModel.filter(options, by: "zzz").isEmpty)
    }

    @Test func arrowsSkipDisabledAndWrap() {
        let model = AutoCompleteModel()
        model.options = options
        model.move(by: 1)
        #expect(model.highlighted == 0)
        model.move(by: -1)
        #expect(model.highlighted == 3)
        model.move(by: -1)
        #expect(model.highlighted == 1)
        model.move(by: 1)
        #expect(model.highlighted == 3)
    }

    @Test func returnPicksOnlyAHighlightedMatch() {
        let model = AutoCompleteModel()
        model.options = options
        var picked: String?
        model.pick = { picked = $0.value }
        #expect(!model.pickHighlighted())
        model.query = "son"
        model.move(by: 1)
        #expect(model.pickHighlighted())
        #expect(picked == "claude-sonnet")
    }

    @Test func emptyListShowsOnlyWithEmptyText() {
        let model = AutoCompleteModel()
        model.options = options
        model.query = "zzz"
        #expect(!model.hasContent)
        model.emptyText = "No matching model"
        #expect(model.hasContent)
        #expect(model.popupHeight == 40)
    }
}
