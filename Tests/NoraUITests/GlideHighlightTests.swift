import Foundation
import Testing
@testable import NoraUI

@MainActor
struct GlideHighlightTests {
    private let first = UUID()
    private let second = UUID()

    private func model() -> GlideHighlightModel {
        let model = GlideHighlightModel()
        model.animates = false
        model.update(first, frame: CGRect(x: 0, y: 0, width: 200, height: 30))
        model.update(second, frame: CGRect(x: 0, y: 32, width: 200, height: 30))
        return model
    }

    @Test func itLandsOnTheRowThePointerIsOnAndFollowsItToTheNext() {
        let model = model()
        model.enter(first, disabled: false)
        #expect(model.isVisible)
        #expect(model.box.minY == 0)
        model.enter(second, disabled: false)
        #expect(model.box.minY == 32)
    }

    @Test func aDisabledRowOrContainerPutsItAway() {
        let model = model()
        model.enter(first, disabled: false)
        model.enter(second, disabled: true)
        #expect(!model.isVisible)

        model.disabled = true
        model.enter(first, disabled: false)
        #expect(!model.isVisible)
    }

    @Test func itKeepsToItsRowWhenTheRowMoves() {
        let model = model()
        model.enter(first, disabled: false)
        model.update(first, frame: CGRect(x: 0, y: 10, width: 180, height: 30))
        #expect(model.box == CGRect(x: 0, y: 10, width: 180, height: 30))
        model.update(second, frame: CGRect(x: 0, y: 50, width: 180, height: 30))
        #expect(model.box.minY == 10)
    }

    @Test func itGoesWithTheRowItIsOn() {
        let model = model()
        model.enter(first, disabled: false)
        model.remove(first)
        #expect(!model.isVisible)
    }
}
