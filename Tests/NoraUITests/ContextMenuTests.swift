import AppKit
import MarkdownKit
import Testing
@testable import NoraUI

@MainActor
struct ContextMenuTests {
    private func event(_ type: NSEvent.EventType, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.mouseEvent(
            with: type, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0,
            context: nil, eventNumber: 0, clickCount: 1, pressure: 1
        )!
    }

    @Test func aRightClickOrAControlClickOpensTheMenu() {
        #expect(event(.rightMouseDown).isContextClick)
        #expect(event(.leftMouseDown, .control).isContextClick)
    }

    @Test func otherClicksGoThroughToTheViewBelow() {
        #expect(!event(.leftMouseDown).isContextClick)
        #expect(!event(.leftMouseDown, .command).isContextClick)
        #expect(!event(.rightMouseUp).isContextClick)
    }

    @Test func aTriggerThatGoesLeavesAnotherTriggersMenuAlone() {
        let center = ContextMenuCenter.shared
        center.release(UUID())
        #expect(center.owner == nil)
    }
}
