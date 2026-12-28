import Foundation
import Testing
@testable import NoraUI

private struct Person: Identifiable {
    let id: Int
    let name: String
    let age: Int
    var children: [Person]?
}

@MainActor
struct TableTests {
    private let people = [
        Person(id: 1, name: "John", age: 32), Person(id: 2, name: "Jim", age: 42),
        Person(id: 3, name: "Joe", age: 32), Person(id: 4, name: "Ann", age: 20),
    ]
    private let family = [
        Person(id: 1, name: "Top", age: 60, children: [
            Person(id: 11, name: "Bee", age: 30), Person(id: 12, name: "Ant", age: 20, children: [Person(id: 121, name: "Cat", age: 2)]),
        ]),
        Person(id: 2, name: "Alone", age: 10),
    ]

    private func nodes(_ rows: [Person]) -> [TableNode<Person, Int>] {
        TableNode.nodes(rows, id: \.id, children: \.children)
    }

    // MARK: Rows

    @Test func sortsByTheHighestPriorityFirstAndKeepsEqualRowsInOrder() {
        let columns: [TableColumnType<Person>] = [
            .init("Name", value: \.name).sorter(by: \.name, multiple: 1), .init("Age", value: \.age).sorter(by: \.age, multiple: 2),
        ]
        let byAge = TableMath.sorted(nodes(people), columns: columns, sorts: [.init("Age", .ascend)])
        #expect(byAge.map(\.id) == [4, 1, 3, 2])
        let down = TableMath.sorted(nodes(people), columns: columns, sorts: [.init("Age", .descend)])
        #expect(down.map(\.id) == [2, 1, 3, 4])
        let both = TableMath.sorted(nodes(people), columns: columns, sorts: [.init("Name", .ascend), .init("Age", .ascend)])
        #expect(both.map(\.id) == [4, 3, 1, 2])
    }

    @Test func sortsEveryLevelAndLeavesAServersRowsAlone() {
        let byAge: [TableColumnType<Person>] = [.init("Age", value: \.age).sorter(by: \.age)]
        let sorted = TableMath.sorted(nodes(family), columns: byAge, sorts: [.init("Age", .ascend)])
        #expect(TableMath.rows(sorted, expanded: [1, 12]).map(\.id) == [2, 1, 12, 121, 11])
        let server: [TableColumnType<Person>] = [.init("Age", value: \.age).sorter()]
        #expect(TableMath.sorted(nodes(people), columns: server, sorts: [.init("Age", .ascend)]).map(\.id) == [1, 2, 3, 4])
    }

    @Test func aClickGoesThroughTheDirectionsAndColumnsSortTogetherOnlyWithPriorities() {
        let alone = TableColumnType<Person>("A", value: \.age).sorter(by: \.age)
        let down = TableColumnType<Person>("B", value: \.age).sorter(by: \.age, directions: [.descend])
        let columns = [alone, down]
        var sorts = TableMath.sorts([], clicking: alone, columns: columns)
        #expect(sorts == [.init("A", .ascend)])
        sorts = TableMath.sorts(sorts, clicking: alone, columns: columns)
        #expect(sorts == [.init("A", .descend)])
        #expect(TableMath.sorts(sorts, clicking: alone, columns: columns).isEmpty)
        sorts = TableMath.sorts(sorts, clicking: down, columns: columns)
        #expect(sorts == [.init("B", .descend)])
        #expect(TableMath.sorts(sorts, clicking: down, columns: columns).isEmpty)

        let first = TableColumnType<Person>("A", value: \.age).sorter(by: \.age, multiple: 2)
        let second = TableColumnType<Person>("B", value: \.age).sorter(by: \.age, multiple: 1)
        #expect(TableMath.sorts([.init("A", .ascend)], clicking: second, columns: [first, second]) == [.init("A", .ascend), .init("B", .ascend)])
    }

    @Test func aParentStaysWhileARowUnderItPasses() {
        let columns = [TableColumnType<Person>("Name", value: \.name).filters([.init("Cat")]) { $1.name == $0 }]
        let kept = TableMath.filtered(nodes(family), columns: columns, filters: ["Name": ["Cat"]])
        #expect(TableMath.rows(kept, expanded: [1, 12]).map(\.id) == [1, 12, 121])
        #expect(TableMath.filtered(nodes(family), columns: columns, filters: ["Name": []]).count == 2)
    }

    @Test func searchesTextsAndNumbers() {
        #expect(TableMath.searched(nodes(people), query: " jo ").map(\.id) == [1, 3])
        #expect(TableMath.searched(nodes(people), query: "42").map(\.id) == [2])
        #expect(TableMath.searched(nodes(people), query: "").count == 4)
        // A row stays for one under it.
        #expect(TableMath.searched(nodes(family), query: "bee").map(\.id) == [1])
    }

    @Test func cutsOutAPage() {
        #expect(TableMath.page(Array(1 ... 7), page: 2, size: 3) == [4, 5, 6])
        #expect(TableMath.page(Array(1 ... 7), page: 3, size: 3) == [7])
        #expect(TableMath.page(Array(1 ... 7), page: 9, size: 3).isEmpty)
    }

    // MARK: Columns

    @Test func headersReachDownToTheRowsAndAcrossTheirColumns() {
        let columns: [TableColumnType<Person>] = [
            .init("Name", value: \.name, fixed: .start),
            .init("Other", children: [.init("Age", value: \.age), .init("Deep", children: [.init("X", value: \.age), .init("Y", value: \.age)])]),
            .init("Usage", value: \.age, headerSpan: 2), .init("Bar", value: \.age, headerSpan: 0),
        ]
        let cells = TableMath.headerCells(columns)
        func place(_ title: String) -> [Int]? { cells.first { $0.id == title }.map { [$0.row, $0.col, $0.rowSpan, $0.colSpan] } }
        #expect(place("Name") == [0, 0, 3, 1])
        #expect(place("Other") == [0, 1, 1, 3])
        #expect(place("Age") == [1, 1, 2, 1])
        #expect(place("Deep") == [1, 2, 1, 2])
        #expect(place("Y") == [2, 3, 1, 1])
        #expect(place("Usage") == [0, 4, 3, 2])
        #expect(place("Bar") == nil)
        #expect(TableMath.leaves(columns).map(\.id) == ["Name", "Age", "X", "Y", "Usage", "Bar"])
    }

    @Test func aGroupWithoutColumnsIsLeftOut() {
        let columns: [TableColumnType<Person>] = [.init("A", children: [.init("B", value: \.age, hidden: true)]), .init("C", value: \.age)]
        #expect(TableMath.visible(columns).map(\.key) == ["C"])
    }

    // MARK: Widths

    @Test func columnsWithoutAWidthShareWhatIsLeft() {
        let tracks: [TableMath.Track] = [.init(width: 100), .init(), .init(), .init(width: .percent(20))]
        #expect(TableMath.fixedWidths(tracks, available: 500, canOverflow: false) == [100, 150, 150, 100])
        #expect(TableMath.fixedWidths([.init(width: 100), .init(width: 300)], available: 800, canOverflow: true) == [200, 600])
        #expect(TableMath.fixedWidths([.init(width: 300), .init(width: 300)], available: 400, canOverflow: true) == [300, 300])
        #expect(TableMath.fixedWidths([.init(width: 300), .init(width: 300)], available: 400, canOverflow: false) == [200, 200])
    }

    @Test func columnsByWhatTheyHoldFillTheTable() {
        let open = [TableMath.Track](repeating: .init(), count: 3)
        #expect(TableMath.autoWidths(open, ideals: [50, 100, 50], available: 400) == [100, 200, 100])
        // The widest gives way, and the others keep theirs.
        #expect(TableMath.autoWidths(open, ideals: [60, 900, 60], available: 400) == [60, 280, 60])
        #expect(TableMath.autoWidths([.init(width: 100), .init()], ideals: [10, 50], available: 300) == [100, 200])
        // No narrower than its header, for which a column that says a width then gives way.
        let squeezed = TableMath.autoWidths([.init(width: 200), .init()], ideals: [90, 700], floors: [80, 120], available: 280)
        #expect(squeezed == [160, 120])
        // Nor cut within a word of it, whatever its column says.
        #expect(TableMath.autoWidths([.init(width: 20, slack: 30), .init()], ideals: [40, 50], floors: [90, 50], available: 300) == [60, 240])
        #expect(TableMath.snapped([33.4, 33.4, 33.2]) == [33, 34, 33])
    }

    // MARK: Selection

    @Test func thePagesCheckboxLeavesOutRowsThatCantBeSelected() {
        let page = [(id: 1, isDisabled: false), (id: 2, isDisabled: true), (id: 3, isDisabled: false)]
        #expect(TableSelectionMath.summary(page, selected: [1]) == .init(isHalf: true))
        #expect(TableSelectionMath.summary(page, selected: [1, 3]) == .init(isOn: true))
        #expect(TableSelectionMath.summary([(id: 2, isDisabled: true)], selected: []) == .init(isDisabled: true))
        #expect(TableSelectionMath.toggledPage([1, 3], selected: [9, 1]) == [9, 1, 3])
        #expect(TableSelectionMath.toggledPage([1, 3], selected: [9, 1, 3]) == [9])
        #expect(TableSelectionMath.inverted([1, 3], selected: [9, 1]) == [9, 3])
    }

    @Test func aShiftClickSelectsUpToTheRow() {
        let first = TableSelectionMath.range(from: 1, to: 3, in: [0, 1, 2, 3, 4], selected: [1])
        #expect(first.keys == [1, 2, 3])
        #expect(first.anchor == 3)
        let back = TableSelectionMath.range(from: 3, to: 1, in: [0, 1, 2, 3, 4], selected: [1, 2, 3])
        #expect(back.keys.isEmpty)
        #expect(back.anchor == nil)
        // The rows may have gone since the last click.
        #expect(TableSelectionMath.range(from: 8, to: 0, in: [0, 1], selected: [0]).keys == [0, 1])
    }

    // MARK: The filter panel

    @Test func searchingAPanelKeepsWhatIsAboveAMatch() {
        let options: [TableFilterOption] = [.init("Joe"), .init("Colors", value: "c", children: [.init("Green"), .init("Black")])]
        let menu = TableFilterMath.menu(options) { $0.text == "Green" }
        #expect(menu.map(\.option.text) == ["Colors", "Green"])
        #expect(menu.map(\.depth) == [0, 1])
        let tree = TableFilterMath.tree(options) { $0.text == "Colors" }
        #expect(tree.map(\.key) == ["c"])
        #expect(tree.first?.children.map(\.key) == ["Green", "Black"])
        #expect(TableFilterMath.tree(options) { $0.text == "Black" }.first?.children.map(\.key) == ["Black"])
    }

    @Test func aDraftAppliesWhenConfirmed() {
        let draft = TableFilterDraft()
        var applied: [[String]] = []
        var closed = 0
        draft.apply = { applied.append($0) }
        draft.dismiss = { closed += 1 }
        draft.initial = ["London"]
        draft.keys = ["Paris"]
        draft.confirm(closes: false)
        #expect(applied == [["Paris"]])
        #expect(closed == 0)
        draft.clear(confirms: true, closes: true)
        #expect(applied.last == ["London"])
        #expect(closed == 1)
    }
}
