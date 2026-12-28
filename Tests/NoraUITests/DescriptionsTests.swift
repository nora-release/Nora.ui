import SwiftUI
import Testing
@testable import NoraUI

struct DescriptionsTests {
    private func places(_ spans: [Int], _ columns: Int) -> [[Int]] {
        DescriptionsPlace.places(spans: spans, columns: columns).map { [$0.row, $0.start, $0.span] }
    }

    @Test func pairsFillRowsInOrder() {
        #expect(places([1, 1, 1], 2) == [[0, 0, 1], [0, 1, 1], [1, 0, 1]])
        #expect(places([1, 1], 1) == [[0, 0, 1], [1, 0, 1]])
    }

    @Test func aSpanIsNoMoreThanARow() {
        #expect(places([5], 2) == [[0, 0, 2]])
        #expect(places([0, 1], 2) == [[0, 0, 1], [0, 1, 1]])
    }

    @Test func aSpanThatDoesNotFitStartsTheNextRow() {
        #expect(places([1, 2, 1], 2) == [[0, 0, 1], [1, 0, 2], [2, 0, 1]])
        #expect(places([1, 2, 1], 3) == [[0, 0, 1], [0, 1, 2], [1, 0, 1]])
    }

    @MainActor @Test func labelsTakeTheirWidestAndValuesShareTheRest() {
        var frames: [Int: CGRect] = [:]
        let widths: [CGFloat] = [40, 60, 30, 20]
        let grid = DescriptionsLayout(places: DescriptionsPlace.places(spans: [1, 1, 2, 1], columns: 2), columns: 2, columnGap: 10, rowGap: 5) {
            ForEach(0 ..< 4, id: \.self) { index in
                Color.clear.frame(width: widths[index], height: 20)
                Color.clear.frame(minHeight: index == 2 ? 50 : 10)
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("grid")) } action: { frames[index] = $0 }
            }
        }
        let host = NSHostingView(rootView: grid.coordinateSpace(.named("grid")).frame(width: 330))
        host.frame = NSRect(x: 0, y: 0, width: 330, height: 200)
        host.layoutSubtreeIfNeeded()
        // 330 less labels of 40 and 60 and three gaps of 10, halved.
        #expect(frames[0] == CGRect(x: 50, y: 0, width: 100, height: 20))
        #expect(frames[1] == CGRect(x: 230, y: 0, width: 100, height: 20))
        #expect(frames[2] == CGRect(x: 50, y: 25, width: 280, height: 50))
        #expect(frames[3]?.minY == 80)
    }
}
