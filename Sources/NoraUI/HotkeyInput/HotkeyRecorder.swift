import AppKit
import Carbon.HIToolbox
import Observation

/// The keys pressed so far for a new hotkey: any modifiers, and the last other key.
struct HotkeyRecording: Equatable {
    private(set) var modifiers: Set<String> = []
    private(set) var key: String?

    var isEmpty: Bool { modifiers.isEmpty && key == nil }

    /// A hotkey is at least one modifier and a key, or a function key alone.
    var isValid: Bool { key != nil && (!modifiers.isEmpty || isFunctionKey) }

    private var isFunctionKey: Bool {
        guard let key, key.first == "f" else { return false }
        return Int(key.dropFirst()) != nil
    }

    /// The keys so far, modifiers first; nothing for another key pressed with no modifier.
    var keys: String {
        guard !modifiers.isEmpty || isFunctionKey else { return "" }
        return (HotkeyKeys.modifiers.filter(modifiers.contains) + [key].compactMap(\.self)).joined(separator: "+")
    }

    mutating func hold(_ names: Set<String>) { modifiers.formUnion(names) }

    mutating func press(_ name: String) { key = name }
}

/// What a key event is called in a hotkey.
enum HotkeyEvent {
    /// The modifiers held. A Mac's Command, or another system's Control, is `mod`.
    static func modifiers(_ flags: NSEvent.ModifierFlags, isApple: Bool) -> Set<String> {
        var names: Set<String> = []
        if flags.contains(.command) { names.insert(isApple ? "mod" : "meta") }
        if flags.contains(.control) { names.insert(isApple ? "ctrl" : "mod") }
        if flags.contains(.option) { names.insert("alt") }
        if flags.contains(.shift) { names.insert("shift") }
        return names
    }

    /// What a key types alone in the current keyboard's Latin layout, whatever input method is on:
    /// a Chinese one types a full-width comma, and a Russian layout no Latin letters.
    @MainActor static func latin(code: UInt16) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes { bytes in
            UCKeyTranslate(
                bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress, code, UInt16(kUCKeyActionDown), 0,
                UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys,
                characters.count, &length, &characters
            )
        }
        guard status == noErr, length > 0 else { return nil }
        return String(utf16CodeUnits: characters, count: length)
    }

    @MainActor static func name(of event: NSEvent) -> String? {
        name(code: event.keyCode, typed: latin(code: event.keyCode) ?? event.charactersIgnoringModifiers)
    }

    /// A key's name: by where it is for the keys that type nothing, else by what it types alone.
    static func name(code: UInt16, typed: String?) -> String? {
        if let name = byCode[code] { return name }
        guard let typed = typed?.lowercased(), let first = typed.unicodeScalars.first,
              !typed.allSatisfy(\.isWhitespace), first.value >= 0x20, first.value != 0x7F, !(0xF700 ... 0xF8FF).contains(first.value)
        else { return nil }
        return byText[typed] ?? typed
    }

    private static let byCode: [UInt16: String] = [
        36: "enter", 76: "enter", 48: "tab", 49: "space", 51: "backspace", 53: "esc", 117: "delete",
        123: "left", 124: "right", 125: "down", 126: "up", 115: "home", 119: "end", 116: "pageup", 121: "pagedown",
        122: "f1", 120: "f2", 99: "f3", 118: "f4", 96: "f5", 97: "f6", 98: "f7", 100: "f8", 101: "f9", 109: "f10",
        103: "f11", 111: "f12", 105: "f13", 107: "f14", 113: "f15", 106: "f16", 64: "f17", 79: "f18", 80: "f19", 90: "f20",
    ]

    private static let byText: [String: String] = [
        ",": "comma", ".": "period", "/": "slash", ";": "semicolon", "'": "quote", "`": "backquote", "\\": "backslash",
        "[": "bracketleft", "]": "bracketright", "-": "minus", "=": "equal", "+": "equal",
    ]
}

/// A hotkey as the system knows it, for one registered outside the app's own views: the key's code
/// and the modifiers held with it.
@MainActor
public enum HotkeyCode {
    /// What a `HotkeyInput` calls it, such as `mod+shift+k`; nil for a key with no name.
    public static func keys(code: UInt16, modifiers: NSEvent.ModifierFlags) -> String? {
        guard let name = name(code) else { return nil }
        let held = HotkeyEvent.modifiers(modifiers, isApple: true)
        return (HotkeyKeys.modifiers.filter(held.contains) + [name]).joined(separator: "+")
    }

    /// The code and modifiers of a `HotkeyInput`'s value; nil when it names no key.
    public static func parse(_ keys: String) -> (code: UInt16, modifiers: NSEvent.ModifierFlags)? {
        var flags: NSEvent.ModifierFlags = []
        var key: String?
        for part in keys.split(separator: "+").map(String.init) {
            switch part {
            case "mod", "meta": flags.insert(.command)
            case "ctrl": flags.insert(.control)
            case "alt": flags.insert(.option)
            case "shift": flags.insert(.shift)
            default: key = part
            }
        }
        guard let key, let code = (UInt16(0) ..< 128).first(where: { name($0) == key }) else { return nil }
        return (code, flags)
    }

    private static func name(_ code: UInt16) -> String? {
        HotkeyEvent.name(code: code, typed: HotkeyEvent.latin(code: code))
    }
}

/// Listens for a new hotkey while a field records one. It takes the keys before the app's menus do,
/// so ⌘W is recorded rather than closing the window, and ends as soon as a key is let go.
@MainActor
@Observable
final class HotkeyRecorder {
    /// Whether a field somewhere is recording, when every key is its own.
    static var isRecording: Bool { current?.recording != nil }
    private static weak var current: HotkeyRecorder?

    private(set) var recording: HotkeyRecording?
    @ObservationIgnored weak var anchor: NSView?
    @ObservationIgnored private var monitor: Any?
    @ObservationIgnored private var resign: (any NSObjectProtocol)?
    @ObservationIgnored private var isApple = true
    /// Called with what was recorded, or nil when recording was left.
    @ObservationIgnored private var finished: (HotkeyRecording?) -> Void = { _ in }

    func start(isApple: Bool, finished: @escaping (HotkeyRecording?) -> Void) {
        stop()
        self.isApple = isApple
        self.finished = finished
        recording = HotkeyRecording()
        Self.current = self
        monitor = NSEvent.addLocalMonitorForEvents(
            matching: [.keyDown, .keyUp, .flagsChanged, .leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            guard let self else { return event }
            return handle(event) ? nil : event
        }
        resign = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: anchor?.window, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.finish(nil) }
        }
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let resign { NotificationCenter.default.removeObserver(resign) }
        monitor = nil
        resign = nil
        recording = nil
    }

    /// Takes an event in, and says whether it was the recorder's.
    func handle(_ event: NSEvent) -> Bool {
        guard let recording, let anchor, event.window == nil || event.window === anchor.window else { return false }
        switch event.type {
        case .leftMouseDown, .rightMouseDown:
            if !anchor.bounds.contains(anchor.convert(event.locationInWindow, from: nil)) { finish(nil) }
            return false
        case .flagsChanged:
            let held = HotkeyEvent.modifiers(event.modifierFlags, isApple: isApple)
            if held.isSuperset(of: recording.modifiers) { self.recording?.hold(held) } else { finish(recording) }
            return true
        case .keyDown:
            return keyDown(event)
        case .keyUp:
            // The key that brought the focus here may be let go only now.
            guard recording.key != nil else { return false }
            finish(recording)
            return true
        default:
            return false
        }
    }

    private func keyDown(_ event: NSEvent) -> Bool {
        let held = HotkeyEvent.modifiers(event.modifierFlags, isApple: isApple)
        let name = HotkeyEvent.name(of: event)
        // Tab goes on to the next field, and Escape leaves this one as it was.
        if name == "tab", held.isSubset(of: ["shift"]) { return false }
        if name == "esc", held.isEmpty {
            finish(nil)
            return true
        }
        if !event.isARepeat, let name {
            recording?.hold(held)
            recording?.press(name)
        }
        return true
    }

    private func finish(_ result: HotkeyRecording?) {
        let finished = finished
        stop()
        finished(result)
    }
}
