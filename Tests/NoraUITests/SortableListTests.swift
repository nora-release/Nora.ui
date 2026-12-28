import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct SortableListTests {
    /// Rows 20, 40 and 20 high, 10 apart.
    private let frames = [
        CGRect(x: 0, y: 0, width: 100, height: 20),
        CGRect(x: 0, y: 30, width: 100, height: 40),
        CGRect(x: 0, y: 80, width: 100, height: 20),
    ]

    private func shifts(_ from: Int, _ to: Int) -> [CGFloat] {
        (0 ..< 3).map { SortableMath.shift($0, from: from, to: to, frames: frames, gap: 10) }
    }

    @Test func rowsMakeRoomForTheOneMoved() {
        #expect(shifts(0, 2) == [80, -30, -30])
        #expect(shifts(2, 0) == [30, 30, -80])
        #expect(shifts(1, 1) == [0, 0, 0])
        // Each row, shifted, stands where the new order puts it.
        #expect(shifts(1, 0) == [50, -30, 0])
    }

    @Test func itGoesToTheRowWhoseMiddleIsNearest() {
        #expect(SortableMath.over(middle: 12, frames: frames) == 0)
        #expect(SortableMath.over(middle: 31, frames: frames) == 1)
        #expect(SortableMath.over(middle: 500, frames: frames) == 2)
    }

    @Test func movedTakesOneOutAndPutsItBackIn() {
        #expect(SortableMath.moved([1, 2, 3, 4], from: 0, to: 2) == [2, 3, 1, 4])
        #expect(SortableMath.moved([1, 2, 3, 4], from: 3, to: 0) == [4, 1, 2, 3])
    }

    @Test func itScrollsByAnEdgeOnlyWhileThereIsMore() {
        func step(_ y: CGFloat, _ visible: ClosedRange<CGFloat>) -> CGFloat { SortableMath.scroll(y: y, visible: visible, length: 1000) }
        #expect(step(300, 200 ... 500) == 0)
        #expect(step(490, 200 ... 500) == 10)
        #expect(step(210, 200 ... 500) == -10)
        #expect(step(5, 0 ... 300) == 0)
        #expect(step(995, 700 ... 1000) == 0)
        #expect(step(996, 697 ... 997) == 3)
    }

    private func model() -> (SortableModel, () -> [[Int]]) {
        let model = SortableModel()
        final class Log { var moves: [[Int]] = [] }
        let log = Log()
        model.ids = ["a", "b", "c"]
        model.gap = 10
        for (id, frame) in zip(model.ids, frames) { model.frames[id] = frame }
        model.move = { log.moves.append([$0, $1]) }
        return (model, { log.moves })
    }

    @Test func aDragMovesARowOnceItIsDropped() {
        let (model, moves) = model()
        model.drag("a", start: 8, y: 9)
        #expect(model.active == AnyHashable("a") && model.top == 1 && model.to == 0)
        model.drag("a", start: 8, y: 90)
        #expect(model.top == 82 && model.to == 2 && moves().isEmpty)
        model.drop()
        #expect(moves() == [[0, 2]] && model.shift(0) == 0 && !model.isMoving)
    }

    @Test func aDragPutBackChangesNothing() {
        let (model, moves) = model()
        model.drag("a", start: 8, y: 90)
        model.cancel()
        #expect(moves().isEmpty && model.shift(1) == 0 && !model.isMoving)
        model.drag("b", start: 40, y: 41)
        model.drop()
        #expect(moves().isEmpty)
    }

    @Test func aRowsPlaceIsItsOwnWhereverItStandsForNow() async throws {
        struct Entry: Identifiable { let id: String }
        final class Caught { var model: SortableModel? }
        struct Catch: View {
            let caught: Caught
            @Environment(\.sortableTarget) private var target
            var body: some View {
                let _ = { if let target { caught.model = target.model } }()
                Color.clear.frame(height: 20)
            }
        }
        let caught = Caught()
        let list = SortableList(.constant(["a", "b", "c"].map(Entry.init)), gap: 10) { _ in Catch(caught: caught) }
        let host = NSHostingView(rootView: list.frame(width: 100))
        host.frame = NSRect(x: 0, y: 0, width: 100, height: 200)
        host.layoutSubtreeIfNeeded()
        let model = try #require(caught.model)
        #expect(["a", "b", "c"].map { model.frames[$0]?.minY } == [0, 30, 60])
        model.reduceMotion = true
        model.drag("a", start: 5, y: 66)
        #expect(model.to == 2)
        host.layoutSubtreeIfNeeded()
        #expect(["a", "b", "c"].map { model.frames[$0]?.minY } == [0, 30, 60])
        model.cancel()
    }

    @Test func theKeysCarryARow() {
        let (model, moves) = model()
        #expect(!model.carry(by: 1))
        model.toggleCarried("c")
        #expect(model.carry(by: -1) && model.carry(by: -1) && model.carry(by: -1))
        #expect(model.to == 0)
        model.toggleCarried("c")
        #expect(moves() == [[2, 0]])
    }
}
