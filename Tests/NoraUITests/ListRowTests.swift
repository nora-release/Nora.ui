import AppKit
import SwiftUI
import Testing
@testable import NoraUI

/// What a row, an action icon and a popover's trigger do when pressed as VoiceOver presses them.
@MainActor
struct ListRowTests {
    @Test func aRowOnItsOwnTellsItsKeyWhenChosen() async throws {
        var chosen: [String] = []
        let host = PressHost {
            VStack {
                ListRow(ListItem(key: "one", label: "One") { chosen.append($0.key) }, active: true, indent: 12)
                ListRow(ListItem(label: "Two") { chosen.append($0.key) })
                ListRow(ListItem(label: "Off", disabled: true) { chosen.append($0.key) })
            }
        }
        defer { host.close() }
        try await host.press("One")
        try await host.press("Two")
        #expect(chosen == ["one", "Two"])
        #expect(try await host.element("One").isSelected)
        #expect(try await !host.element("Off").isEnabled)
    }

    @Test func aRowAtWorkSaysWhatItIsAt() async throws {
        let host = PressHost {
            ListRow(ListItem(label: "One", loading: true, loadingMark: AnyView(EmptyView()), loadingLabel: "Reading a file") { _ in })
        }
        defer { host.close() }
        #expect(try await host.element("One, Reading a file").isEnabled)
    }

    @Test func aRowsActionsAreThereToPressAndNeverChooseIt() async throws {
        var chosen = 0
        var removed = 0
        let host = PressHost {
            ListRow(ListItem(label: "One", actions: AnyView(ActionIcon(icon: .delete02, title: "Remove", size: .small) { removed += 1 })) { _ in
                chosen += 1
            })
        }
        defer { host.close() }
        try await host.press("Remove")
        #expect(removed == 1)
        #expect(chosen == 0)
    }

    @Test func aDenseRowOfYourOwnIsChosenAndItsActionsNeverChooseIt() async throws {
        var chosen = 0
        var staged = 0
        let host = PressHost {
            ListCustomRow(active: true, onClick: { chosen += 1 }) { _ in
                SwiftUI.Text(verbatim: "main.swift")
            } actions: {
                ActionIcon(icon: .plusSign, title: "Stage", size: .small) { staged += 1 }
            }
        }
        defer { host.close() }
        try await host.press("main.swift")
        try await host.press("Stage")
        #expect(chosen == 1 && staged == 1)
        #expect(try await host.element("main.swift").isSelected)
    }

    @Test func aSectionHeaderOpensAndClosesItsRows() async throws {
        var toggles = 0
        let host = PressHost {
            ListSectionHeader("Changes", expanded: true, onToggle: { toggles += 1 }) {} actions: {
                ActionIcon(icon: .plusSign, title: "Stage All", size: .small)
            }
        }
        defer { host.close() }
        try await host.press("Stage All")
        #expect(toggles == 0)
        try await host.press("Changes")
        #expect(toggles == 1)
    }

    @Test func anActionIconDrawsAViewOfYourOwn() async throws {
        var pressed = 0
        let host = PressHost {
            ActionIcon(title: "Update", action: { pressed += 1 }, glyph: { Circle().frame(width: 12, height: 12) })
        }
        defer { host.close() }
        try await host.press("Update")
        #expect(pressed == 1)
    }

    @Test func pressingAPopoversTriggerOpensItOnce() async throws {
        var opened: [Bool] = []
        let host = PressHost {
            Popover(trigger: .click, nativeButton: true, onOpenChange: { opened.append($0) }, content: { SwiftUI.Text("Card") }, label: {
                ActionIcon(icon: .delete02, title: "Trash")
            })
        }
        defer { host.close() }
        // The trigger tells the popover its view once it is in the window; until then a press does nothing.
        for _ in 0 ..< 50 where opened.isEmpty { try await host.press("Trash") }
        #expect(opened == [true])
        try await host.press("Trash")
        #expect(opened == [true, false])
    }
}
