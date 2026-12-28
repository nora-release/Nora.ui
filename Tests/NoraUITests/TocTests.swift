import CoreGraphics
import Testing
@testable import NoraUI

struct TocTests {
    private func row(_ index: Int, _ level: TocLevel, height: CGFloat = 30) -> TocPathRow {
        TocPathRow(top: CGFloat(index) * height, bottom: CGFloat(index) * height + height, level: level)
    }

    @Test func noRowsMakeAnEmptyPath() {
        #expect(TocPath.build([]) == .empty)
    }

    @Test func rowsOfOneLevelMakeOneStraightTrack() {
        let path = TocPath.build([row(0, .h2), row(1, .h2)])
        #expect(path.svg == "M1 6 L1 24 L1 36 L1 54")
        #expect(path.length == 48)
        #expect(path.ranges == [0 ... 18, 30 ... 48])
    }

    @Test func theBendsWhereTheLevelChangesAreRounded() {
        let path = TocPath.build([row(0, .h2), row(1, .h3), row(2, .h2)])
        #expect(path.svg.components(separatedBy: "Q").count - 1 == 4)
        #expect(path.svg.hasPrefix("M1 6"))
        #expect(path.svg.contains("Q13 36"))
    }

    @Test func everyRowsRangeIsInsideThePathAndInOrder() {
        let path = TocPath.build([row(0, .h2), row(1, .h3), row(2, .h3), row(3, .h2)])
        for (index, range) in path.ranges.enumerated() {
            #expect(range.upperBound > range.lowerBound)
            #expect(range.upperBound <= path.length)
            if index > 0 { #expect(range.lowerBound >= path.ranges[index - 1].upperBound) }
        }
    }

    @Test func flatItemsAreKeyedFromOneAndNeedAnIdAndATitle() {
        let rows = TocItems.flatten([
            TocItem(href: "#intro", title: "Intro"),
            TocItem(href: "#", title: "No id"),
            TocItem(href: "setup", level: .h3, title: "Setup"),
            TocItem(href: "#empty", title: ""),
        ])
        #expect(rows.map(\.id) == ["intro", "setup"])
        #expect(rows.map(\.key) == ["1", "3"])
        #expect(rows.map(\.href) == ["#intro", "#setup"])
        #expect(rows.map(\.level) == [.h2, .h3])
    }

    @Test func anAnchorTreeMakesSectionsAndNestedRows() {
        let rows = TocItems.flatten([
            AnchorItem(key: "a", href: "#a", title: "A", children: [AnchorItem(key: "a1", href: "/docs#a%201", title: "A 1")]),
            AnchorItem(key: "b", href: "#b", title: "B"),
        ])
        #expect(rows.map(\.id) == ["a", "a 1", "b"])
        #expect(rows.map(\.level) == [.h2, .h3, .h2])
    }

    @Test func theActiveRowIsTheLastPastTheOffsetElseTheFirst() {
        let rows = TocItems.flatten([TocItem(href: "#a", title: "A"), TocItem(href: "#b", title: "B"), TocItem(href: "#c", title: "C")])
        #expect(TocItems.activeId(rows, tops: ["a": -300, "b": 5, "c": 200], offset: 8) == "b")
        #expect(TocItems.activeId(rows, tops: ["a": 40, "b": 300, "c": 600], offset: 8) == "a")
        #expect(TocItems.activeId(rows, tops: [:], offset: 8) == "a")
    }

    @Test func aNestedActiveRowMarksItsSection() {
        let rows = TocItems.flatten([
            TocItem(href: "#a", title: "A"), TocItem(href: "#a1", level: .h3, title: "A 1"), TocItem(href: "#b", title: "B"),
        ])
        #expect(TocItems.parentId(of: "a1", in: rows) == "a")
        #expect(TocItems.parentId(of: "b", in: rows) == nil)
    }
}
