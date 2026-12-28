import AppKit

/// Timeline controls follow standard macOS buttons: keyboard navigation
/// focuses them, but a click leaves keyboard focus where it was. A clicked
/// control that kept focus would also keep its toolbar showing.
@MainActor
public enum MarkdownPointerFocus {
    public static func acceptsFocus(during event: NSEvent? = NSApp?.currentEvent) -> Bool {
        switch event?.type {
        case .leftMouseDown, .rightMouseDown, .otherMouseDown: false
        default: true
        }
    }
}
