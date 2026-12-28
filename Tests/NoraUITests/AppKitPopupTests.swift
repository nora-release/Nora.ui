import AppKit
import MarkdownKit
import Testing
@testable import NoraUI

@MainActor
struct AppKitPopupTests {
    private struct Failure: LocalizedError {
        var errorDescription: String? { "The disk is full." }
    }

    private func makeButton() -> (NSWindow, NSView) {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: -3000, y: 300, width: 300, height: 200), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let button = NSView(frame: NSRect(x: 20, y: 150, width: 40, height: 24))
        window.contentView?.addSubview(button)
        return (window, button)
    }

    @Test func aMenuOpensUnderItsButtonAndClosesWhenAskedAgain() {
        let (window, button) = makeButton()
        defer { window.close() }
        let menu = MenuPopup()
        var closed = 0
        let items = [DropdownMenuItem(key: "copy", label: "Copy")]
        menu.toggle(items, under: button) { closed += 1 }
        #expect(menu.isOpen)
        #expect(window.childWindows?.count == 1)
        menu.toggle(items, under: button) { closed += 1 }
        #expect(!menu.isOpen)
        #expect(closed == 1)
    }

    @Test func openingAMenuElsewhereTellsTheOneItReplaces() throws {
        let (window, button) = makeButton()
        defer { window.close() }
        let menu = MenuPopup()
        var closed: [String] = []
        menu.toggle([DropdownMenuItem(key: "a", label: "A")], under: button) { closed.append("button") }
        let click = try #require(NSEvent.mouseEvent(
            with: .rightMouseDown, location: NSPoint(x: 100, y: 100), modifierFlags: [], timestamp: 0,
            windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        ))
        menu.open([DropdownMenuItem(key: "b", label: "B")], at: click, in: button) { closed.append("click") }
        #expect(menu.isOpen)
        #expect(closed == ["button"])
        menu.close()
        #expect(closed == ["button", "click"])
    }

    @Test func aMenuWithNothingInItDoesNotOpen() {
        let (window, button) = makeButton()
        defer { window.close() }
        let menu = MenuPopup()
        menu.toggle([], under: button)
        #expect(!menu.isOpen)
    }

    @Test func aFailureShowsBesideTheViewUntilItIsClosed() {
        let (window, button) = makeButton()
        defer { window.close() }
        let failure = FailurePopup()
        failure.show("Could not save the image", description: Failure().localizedDescription, beside: button)
        #expect(failure.isOpen)
        failure.close()
        #expect(!failure.isOpen)
    }

    @Test func markdownRowsKeepTheirKindIconAndAction() throws {
        var chosen: [String] = []
        let popups = MarkdownPopups.presenter
        MarkdownPopups.useUI()
        #expect(MarkdownPopups.presenter is MarkdownPopupPresenter)
        MarkdownPopups.presenter = popups

        let rate = DropdownMenuItem(MarkdownMenuItem(id: "speed.1", kind: .choice(isChosen: true), title: "1×") { chosen.append("1×") })
        #expect(rate.initiallyChecked == true)
        #expect(rate.closeOnClick)
        rate.onCheckedChange(false)
        let action = DropdownMenuItem(MarkdownMenuItem(id: "copy", title: "Copy image", icon: .copy01, isEnabled: false) { chosen.append("copy") })
        #expect(action.disabled)
        #expect(action.icon == .copy01)
        action.action()
        #expect(chosen == ["1×", "copy"])
        #expect(DropdownMenuItem(MarkdownMenuItem(id: "line", kind: .divider, title: "")).isDivider)
        let submenu = DropdownMenuItem(MarkdownMenuItem(id: "speed", kind: .submenu([.init(id: "a", title: "A")]), title: "Playback speed"))
        #expect(submenu.children?.map(\.label) == ["A"])
    }
}
