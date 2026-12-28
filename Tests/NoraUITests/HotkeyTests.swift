import AppKit
import Testing
@testable import NoraUI

struct HotkeyTests {
    @Test func putsModifiersFirst() {
        #expect(HotkeyKeys.split("Ctrl+Shift+Alt+Y") == ["Ctrl", "Alt", "Shift", "Y"])
        #expect(HotkeyKeys.split("k+cmd") == ["cmd", "k"])
        #expect(HotkeyKeys.split("ctrl++") == ["ctrl", "equal"])
        #expect(HotkeyKeys.split("") == [])
    }

    @Test func knowsTheSameKeysHoweverWritten() {
        #expect(HotkeyKeys.same("shift+mod+K", "mod+shift+k"))
        #expect(HotkeyKeys.same("option+k", "alt+k"))
        #expect(!HotkeyKeys.same("mod+k", "mod+shift+k"))
        #expect(HotkeyKeys.same("cmd+m", "mod+m") && HotkeyKeys.same("control+m", "ctrl+m"))
        #expect(!HotkeyKeys.same("meta+m", "mod+m", isApple: false) && HotkeyKeys.same("ctrl+m", "mod+m", isApple: false))
    }

    @Test func drawsMacSymbolsOrNames() {
        #expect(HotkeyGlyph(key: "mod", isApple: true) == .icon(.command, scale: 0.95))
        #expect(HotkeyGlyph(key: "mod", isApple: false) == .text("Ctrl"))
        #expect(HotkeyGlyph(key: "backspace", isApple: false) == .text("Backspace"))
        #expect(HotkeyGlyph(key: "slash", isApple: true) == .text("/"))
        #expect(HotkeyGlyph(key: "k", isApple: true) == .text("K"))
        #expect(HotkeyGlyph(key: "scrollLock", isApple: true) == .text("Scroll Lock"))
    }
}

@MainActor
struct HotkeyRecorderTests {
    private func key(_ type: NSEvent.EventType, _ text: String, code: UInt16, _ flags: NSEvent.ModifierFlags = []) -> NSEvent {
        NSEvent.keyEvent(
            with: type, location: .zero, modifierFlags: flags, timestamp: 0, windowNumber: 0, context: nil,
            characters: type == .flagsChanged ? "" : text, charactersIgnoringModifiers: type == .flagsChanged ? "" : text,
            isARepeat: false, keyCode: code
        )!
    }

    /// What a recording ends with after `events`; `.some(nil)` when it was left, nil while it goes on.
    private func outcome(_ events: [NSEvent]) -> HotkeyRecording?? {
        let recorder = HotkeyRecorder(), view = NSView()
        var result: HotkeyRecording??
        recorder.anchor = view
        recorder.start(isApple: true) { result = .some($0) }
        for event in events { _ = recorder.handle(event) }
        recorder.stop()
        return result
    }

    @Test func endsAsSoonAsAKeyIsLetGo() {
        let held = [key(.flagsChanged, "", code: 55, .command), key(.keyDown, "k", code: 40, .command)]
        #expect(outcome(held) == nil)
        #expect(outcome(held + [key(.keyUp, "k", code: 40, .command)])??.keys == "mod+k")
        #expect(outcome(held + [key(.flagsChanged, "", code: 55)])??.keys == "mod+k")
        #expect(outcome([key(.keyDown, "k", code: 40), key(.keyUp, "k", code: 40)])??.isValid == false)
    }

    @Test func escapeLeavesAndTabAndAnEarlierKeyAreNotRecorded() {
        #expect(outcome([key(.keyDown, "\u{1B}", code: 53)]) == .some(nil))
        #expect(outcome([key(.keyDown, "\t", code: 48)]) == nil)
        #expect(outcome([key(.keyUp, " ", code: 49)]) == nil)
    }

    @Test func anInputMethodsPunctuationIsTheKeyItself() {
        let comma = [key(.keyDown, "，", code: 43, .option), key(.keyUp, "，", code: 43, .option)]
        #expect(outcome(comma)??.keys == "alt+comma")
    }

    @Test func aShortcutIsHeardByItsKeysWhateverTheInputMethod() {
        #expect(HotkeyListener.matches(key(.keyDown, "f", code: 3, .command), keys: SearchBarLogic.hotkey("f")))
        #expect(HotkeyListener.matches(key(.keyDown, "，", code: 43, .command), keys: "mod+comma"))
        #expect(!HotkeyListener.matches(key(.keyDown, "f", code: 3, [.command, .shift]), keys: "mod+f"))
        #expect(!HotkeyListener.matches(key(.keyDown, "f", code: 3), keys: "mod+f"))
        #expect(SearchBarLogic.hotkey("ctrl+f") == "ctrl+f")
    }

    @Test func namesKeysAsHotkeysDo() {
        #expect(HotkeyEvent.name(code: 40, typed: "K") == "k")
        #expect(HotkeyEvent.name(code: 43, typed: ",") == "comma")
        #expect(HotkeyEvent.name(code: 126, typed: "\u{F700}") == "up")
        #expect(HotkeyEvent.name(code: 96, typed: "\u{F708}") == "f5")
        #expect(HotkeyEvent.name(code: 200, typed: "\u{F750}") == nil)
        #expect(HotkeyEvent.modifiers([.command, .shift], isApple: true) == ["mod", "shift"])
        #expect(HotkeyEvent.modifiers([.control], isApple: false) == ["mod"])
    }

    @Test func aShortcutNeedsAModifierAndAKey() {
        var recording = HotkeyRecording()
        recording.press("k")
        #expect(!recording.isValid && recording.keys == "")
        recording.hold(["shift", "mod"])
        recording.press("p")
        #expect(recording.isValid && recording.keys == "mod+shift+p")
    }

    @Test func aFunctionKeyIsAShortcutAlone() {
        var recording = HotkeyRecording()
        recording.press("f5")
        #expect(recording.isValid && recording.keys == "f5")
        recording.press("k")
        #expect(!recording.isValid && recording.keys.isEmpty)
    }

    @Test func aHotkeyAndItsKeyCodeReadBothWays() throws {
        #expect(HotkeyCode.keys(code: 49, modifiers: [.command, .shift]) == "mod+shift+space")
        for keys in ["mod+shift+k", "ctrl+alt+comma", "f5", "alt+left"] {
            let key = try #require(HotkeyCode.parse(keys))
            #expect(HotkeyCode.keys(code: key.code, modifiers: key.modifiers) == keys)
        }
        #expect(HotkeyCode.parse("mod+shift") == nil)
    }

    @Test func refusesATakenShortcutButNotItsOwnDefault() {
        #expect(HotkeyInputLogic.isTaken("mod+m", by: ["M+mod"], resetValue: ""))
        #expect(!HotkeyInputLogic.isTaken("mod+m", by: ["mod+m"], resetValue: "mod+m"))
        #expect(!HotkeyInputLogic.isTaken("mod+k", by: ["mod+m"], resetValue: ""))
    }
}
