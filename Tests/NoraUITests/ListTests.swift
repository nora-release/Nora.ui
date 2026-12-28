import Testing
@testable import NoraUI

@MainActor
struct ListTests {
    @Test func aRowWithoutAKeyIsKeyedByItsIndexAndNumbersSkipDividers() {
        let list = List(items: ["One", .divider, .row("Two", key: "two")], marker: .number, start: 3)
        let rows = list.numbered.compactMap { entry -> (String, Int)? in
            guard case let .row(_, key, number) = entry else { return nil }
            return (key, number)
        }
        #expect(rows.map(\.0) == ["0", "two"])
        #expect(rows.map(\.1) == [3, 4])
    }

    @Test func autoMakesButtonsOnlyOfRowsThatDoSomething() {
        let plain = ListItem(label: "Plain")
        let clickable = ListItem(label: "Click") { _ in }
        let disabled = ListItem(label: "Off", disabled: true) { _ in }
        let auto = List(items: [], interactive: .auto)
        #expect(!auto.isInteractive(plain))
        #expect(auto.isInteractive(clickable))
        #expect(!auto.isInteractive(disabled))
        #expect(List(items: [], selectable: true, interactive: .auto).isInteractive(plain))
        #expect(List(items: []).isInteractive(plain))
        #expect(!List(items: [], interactive: false).isInteractive(clickable))
    }

    @Test func enumsCarryLobesSpellings() {
        #expect(ListMarker.allCases.map(\.rawValue) == ["bullet", "number", "rich", "none"])
        #expect(ListVariant.allCases.map(\.rawValue) == ["borderless", "filled", "outlined"])
    }
}
