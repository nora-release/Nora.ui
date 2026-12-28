import AppKit

extension NSEvent {
    /// Whether an input method is still composing where this key goes. Return, Escape and the arrows
    /// are its own then, as when pinyin is being turned into characters.
    @MainActor var isForInputMethod: Bool {
        (window?.firstResponder as? any NSTextInputClient)?.hasMarkedText() ?? false
    }
}
