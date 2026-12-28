import Foundation
import Hugeicons

/// The names of the keys a hotkey is written with, such as `"\(KeyMapEnum.shift)+\(KeyMapEnum.alt)+r"`.
public enum KeyMapEnum {
    public static let alt = "alt"
    public static let backquote = "backquote"
    public static let backslash = "backslash"
    public static let backspace = "backspace"
    public static let bracketLeft = "bracketleft"
    public static let bracketRight = "bracketright"
    public static let comma = "comma"
    /// Command on a Mac, Control elsewhere.
    public static let commandOrControl = "commandorcontrol"
    public static let control = "control"
    public static let ctrl = "ctrl"
    public static let down = "down"
    public static let enter = "enter"
    public static let equal = "equal"
    public static let esc = "esc"
    public static let left = "left"
    public static let leftClick = "left-click"
    public static let leftDoubleClick = "left-double-click"
    /// Command on a Mac, the Windows key elsewhere.
    public static let meta = "meta"
    public static let middleClick = "middle-click"
    public static let minus = "minus"
    /// Command on a Mac, Control elsewhere.
    public static let mod = "mod"
    public static let period = "period"
    public static let plus = "equal"
    public static let questionMark = "slash"
    public static let quote = "quote"
    public static let right = "right"
    public static let rightClick = "right-click"
    public static let rightDoubleClick = "right-double-click"
    public static let semicolon = "semicolon"
    public static let shift = "shift"
    public static let slash = "slash"
    public static let space = "space"
    public static let tab = "tab"
    public static let up = "up"
}

/// Reads and writes hotkeys: key names joined by `+`, such as `mod+shift+k`.
enum HotkeyKeys {
    /// The modifiers, in the order a combination lists them.
    static let modifiers = ["ctrl", "control", "commandorcontrol", "meta", "mod", "alt", "shift"]

    /// The keys of a hotkey, its modifiers first; a `+` after another is the key itself.
    static func split(_ keys: String) -> [String] {
        let names = keys.replacingOccurrences(of: "++", with: "+equal").split(separator: "+").map(String.init)
        return names.enumerated().sorted { a, b in
            let (first, second) = (rank(a.element), rank(b.element))
            return first == second ? a.offset < b.offset : first < second
        }.map(\.element)
    }

    /// Whether two hotkeys are the same keys, in whatever order and case they are written, and
    /// whichever name of Command or Control they use.
    static func same(_ a: String, _ b: String, isApple: Bool = true) -> Bool {
        pressed(a, isApple: isApple) == pressed(b, isApple: isApple)
    }

    private static func pressed(_ keys: String, isApple: Bool) -> Set<String> {
        Set(split(keys.lowercased()).map { key in
            switch canonical(key) {
            case "commandorcontrol": "mod"
            case "meta" where isApple: "mod"
            case "control": isApple ? "ctrl" : "mod"
            case "ctrl" where !isApple: "mod"
            case let name: name
            }
        })
    }

    private static func rank(_ key: String) -> Int {
        modifiers.firstIndex(of: canonical(key.lowercased())) ?? modifiers.count
    }

    /// The names other than LobeHub UI's a key also goes by.
    static func canonical(_ key: String) -> String {
        switch key {
        case "cmd", "command": "meta"
        case "option", "opt": "alt"
        case "return": "enter"
        case "escape": "esc"
        default: key
        }
    }
}

/// How one key is drawn.
enum HotkeyGlyph: Equatable {
    /// An icon, its side a multiple of the text's size.
    case icon(Hugeicon, scale: CGFloat = 1)
    /// A mouse button pressed twice.
    case twice(Hugeicon)
    case text(String)

    init(key: String, isApple: Bool) {
        let name = HotkeyKeys.canonical(key.lowercased())
        self = (isApple ? Self.apple[name] : Self.other[name]) ?? Self.shared[name] ?? .text(Self.startCase(key))
    }

    private static let apple: [String: Self] = [
        "alt": .icon(.option, scale: 0.95),
        // Hugeicons has no backspace.
        "backspace": .text("⌫"),
        "commandorcontrol": .icon(.command, scale: 0.95),
        "ctrl": .icon(.chevronUp),
        "control": .icon(.chevronUp),
        "enter": .icon(.cornerDownLeft),
        "meta": .icon(.command, scale: 0.95),
        "mod": .icon(.command, scale: 0.95),
        "shift": .icon(.arrowUpBig, scale: 1.15),
        "tab": .icon(.arrowRightToLine),
    ]

    private static let other: [String: Self] = [
        "commandorcontrol": .text("Ctrl"),
        "control": .text("Ctrl"),
        "meta": .icon(.windowsOld),
        "mod": .text("Ctrl"),
    ]

    private static let shared: [String: Self] = [
        "down": .icon(.arrowDown02),
        "left": .icon(.arrowLeft02),
        "right": .icon(.arrowRight02),
        "up": .icon(.arrowUp02),
        "space": .icon(.space),
        "left-click": .icon(.mouseLeftClick04, scale: 1.2),
        "right-click": .icon(.mouseRightClick04, scale: 1.2),
        "middle-click": .icon(.mouse22, scale: 1.2),
        "left-double-click": .twice(.mouseLeftClick04),
        "right-double-click": .twice(.mouseRightClick04),
        "comma": .text(","),
        "period": .text("."),
        "slash": .text("/"),
        "semicolon": .text(";"),
        "quote": .text("'"),
        "backquote": .text("`"),
        "backslash": .text("\\"),
        "bracketleft": .text("["),
        "bracketright": .text("]"),
        "minus": .text("-"),
        "equal": .text("+"),
        "pageup": .text("Page Up"),
        "pagedown": .text("Page Down"),
    ]

    /// `k` as K, `scrollLock` as Scroll Lock.
    static func startCase(_ key: String) -> String {
        let spaced = key.reduce(into: "") { text, letter in
            if letter.isASCII, letter.isUppercase, !text.isEmpty { text.append(" ") }
            text.append(letter)
        }
        return spaced.prefix(1).uppercased() + spaced.dropFirst()
    }

    /// What a key is called aloud.
    static func spoken(_ key: String, isApple: Bool) -> String {
        switch HotkeyKeys.canonical(key.lowercased()) {
        case "mod", "commandorcontrol": isApple ? "Command" : "Control"
        case "meta": isApple ? "Command" : "Windows"
        case "ctrl", "control": "Control"
        case "alt": isApple ? "Option" : "Alt"
        case "esc": "Escape"
        case "equal": "Plus"
        case let name: startCase(name.replacingOccurrences(of: "-", with: " "))
        }
    }
}
