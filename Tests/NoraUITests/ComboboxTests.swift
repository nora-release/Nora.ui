import CoreGraphics
import Testing
@testable import NoraUI

@MainActor
struct ComboboxTests {
    private func model() -> ComboboxModel {
        let model = ComboboxModel()
        model.options = [
            ComboboxOption("America/Los_Angeles", label: "Pacific Time, Los Angeles", disabled: true),
            ComboboxOption("Europe/London", label: "London"),
            ComboboxOption("Asia/Kolkata", label: "Kolkata", keywords: "india"),
            "São Paulo",
        ]
        model.open(at: .zero)
        return model
    }

    @Test func searchReadsTheLabelTheValueAndTheKeywords() {
        let model = model()
        for (query, found) in [("london", "Europe/London"), ("asia", "Asia/Kolkata"), (" INDIA ", "Asia/Kolkata"), ("sao", "São Paulo")] {
            model.query = query
            #expect(model.visible.map(\.value) == [found])
        }
        model.query = " "
        #expect(model.visible.count == 4)
    }

    @Test func returnPicksTheFirstMatchThatCanBePicked() {
        let model = model()
        var picked: [String] = []
        model.pick = { picked.append($0.value) }
        #expect(model.handleKey(36))
        model.query = "o"
        #expect(model.handleKey(36))
        model.query = "india"
        #expect(model.handleKey(36))
        model.query = "zzz"
        #expect(model.handleKey(36))
        #expect(picked == ["Europe/London", "Europe/London", "Asia/Kolkata"])
    }

    @Test func arrowsWrapRoundAndPassOverDisabledChoices() {
        let model = model()
        #expect(model.handleKey(126))
        #expect(model.active == "São Paulo")
        #expect(model.handleKey(125))
        #expect(model.active == "Europe/London")
        #expect(!model.handleKey(0))
    }

    @Test func onlyAPointerThatMovesTakesTheHighlight() {
        let model = model()
        let kolkata = model.options[2]
        model.pointed(at: kolkata, pointer: .zero)
        #expect(model.active == "Europe/London")
        model.pointed(at: kolkata, pointer: CGPoint(x: 1, y: 0))
        #expect(model.active == "Asia/Kolkata")
        model.pointed(at: model.options[0], pointer: CGPoint(x: 2, y: 0))
        #expect(model.active == "Asia/Kolkata")
    }

    @Test func theCardHasRoomForTheEmptyTextUnderAShortList() {
        let model = model()
        let full = model.room.height
        model.query = "zzz"
        #expect(model.room.height == full)
        model.options = ["One"]
        #expect(model.room.height == ComboboxMetrics.search + ComboboxMetrics.empty + ComboboxMetrics.padding * 3)
    }
}
