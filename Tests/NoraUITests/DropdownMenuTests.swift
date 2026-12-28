import CoreGraphics
import Testing
@testable import NoraUI

@MainActor
struct DropdownMenuTests {
    private func layout(_ rows: [DropdownMenuRow]) -> [String: (reserve: Bool, right: Bool)] {
        var found: [String: (reserve: Bool, right: Bool)] = [:]
        for row in rows {
            if case let .item(item, reserve, right) = row { found[item.key] = (reserve, right) }
        }
        return found
    }

    private let mixed: [DropdownMenuItem] = [
        .group(key: "icons", label: "Icons", children: [
            DropdownMenuItem(key: "file", label: "File", icon: .file01),
            DropdownMenuItem(key: "plain", label: "Plain"),
        ]),
        .group(key: "none", label: "None", children: [
            DropdownMenuItem(key: "local", label: "Local"),
        ]),
        .group(key: "mixed", label: "", children: [
            .checkbox(key: "save", label: "Save"),
            DropdownMenuItem(key: "prefs", label: "Prefs", icon: .settings02),
        ]),
        .divider(),
        DropdownMenuItem(key: "last", label: "Last"),
    ]

    @Test func globalModeKeepsIconRoomOnEveryRowOnceAnyHasAnIcon() {
        let found = layout(DropdownMenuRow.rows(for: mixed, iconSpaceMode: .global))
        #expect(found.values.allSatisfy { $0.reserve })
    }

    @Test func groupModeKeepsItOnlyInGroupsWithAnIcon() {
        let found = layout(DropdownMenuRow.rows(for: mixed, iconSpaceMode: .group))
        #expect(found["plain"]?.reserve == true)
        #expect(found["local"]?.reserve == false)
        #expect(found["last"]?.reserve == false)
    }

    @Test func aCheckboxBesideIconsPutsItsCheckAtTheEnd() {
        let found = layout(DropdownMenuRow.rows(for: mixed, iconSpaceMode: .global))
        #expect(found["save"]?.right == true)
        #expect(found["file"]?.right == false)
    }

    @Test func groupsAddAHeadingOnlyWhenLabelled() {
        let rows = DropdownMenuRow.rows(for: mixed, iconSpaceMode: .global)
        let headings = rows.compactMap { row -> String? in
            if case let .groupLabel(_, label, _) = row { return label }
            return nil
        }
        #expect(headings == ["Icons", "None"])
        if case let .groupLabel(_, _, isFirst) = rows[0] { #expect(isFirst) }
    }

    @Test func theHighlightSkipsWhatCannotBeChosenAndWraps() {
        let level = DropdownMenuLevel(depth: 0, items: [
            DropdownMenuItem(key: "a", label: "A"),
            DropdownMenuItem(key: "b", label: "B", disabled: true),
            .divider(),
            DropdownMenuItem(key: "c", label: "C"),
        ], iconSpaceMode: .global, iconAlign: .center)
        level.moveHighlight(by: 1)
        #expect(level.highlighted == "a")
        level.moveHighlight(by: 1)
        #expect(level.highlighted == "c")
        level.moveHighlight(by: 1)
        #expect(level.highlighted == "a")
        level.moveHighlight(by: -1)
        #expect(level.highlighted == "c")
    }

    @Test func checksStartAsTheItemSaysUntilTurned() {
        let checks = DropdownMenuChecks()
        let item = DropdownMenuItem.switch(key: "s", label: "S", checked: true)
        #expect(checks.isOn(item))
        checks.set(item, on: false)
        #expect(!checks.isOn(item))
        checks.reset()
        #expect(checks.isOn(item))
    }

    @Test func checkboxAndSwitchRowsLeaveTheMenuOpenByDefault() {
        #expect(!DropdownMenuItem.checkbox(key: "c", label: "C").closeOnClick)
        #expect(!DropdownMenuItem.switch(key: "s", label: "S").closeOnClick)
        #expect(DropdownMenuItem(key: "i", label: "I").closeOnClick)
    }

    @Test func aMenusOwnSizeOnlyTakesRoomFromTheScreens() {
        let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let whole = DropdownMenuMetrics.room(on: screen, maxWidth: nil, maxHeight: nil)
        #expect(whole.width < screen.width && whole.height < screen.height)
        #expect(DropdownMenuMetrics.room(on: screen, maxWidth: 340, maxHeight: 420) == CGSize(width: 340, height: 420))
        #expect(DropdownMenuMetrics.room(on: screen, maxWidth: 5000, maxHeight: 5000) == whole)
        #expect(DropdownMenuMetrics.room(on: screen, maxWidth: 1, maxHeight: nil).width == DropdownMenuMetrics.minWidth)
    }
}
