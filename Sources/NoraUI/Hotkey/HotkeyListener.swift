import AppKit
import SwiftUI

extension View {
    /// Does something when a hotkey such as `mod+k` is pressed in the view's window, before the
    /// app's menus get it; nil listens for nothing.
    func onHotkey(_ keys: String?, perform action: @escaping () -> Void) -> some View {
        modifier(HotkeyListening(keys: keys, action: action))
    }
}

private struct HotkeyListening: ViewModifier {
    let keys: String?
    let action: () -> Void

    @State private var listener = HotkeyListener()

    func body(content: Content) -> some View {
        listener.action = action
        return content
            .background(SelectAnchor { listener.anchor = $0 })
            .onChange(of: keys, initial: true) { _, keys in listener.listen(for: keys) }
            .onDisappear { listener.listen(for: nil) }
    }
}

@MainActor
final class HotkeyListener {
    weak var anchor: NSView?
    var action: () -> Void = {}
    private var keys: String?
    private var monitor: Any?

    func listen(for keys: String?) {
        self.keys = keys
        if keys == nil {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        } else if monitor == nil {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self else { return event }
                return handle(event) ? nil : event
            }
        }
    }

    private func handle(_ event: NSEvent) -> Bool {
        guard !HotkeyRecorder.isRecording, let keys, let anchor, let window = anchor.window, event.window === window,
              !anchor.isHiddenOrHasHiddenAncestor, Self.matches(event, keys: keys)
        else { return false }
        if !event.isARepeat { action() }
        return true
    }

    static func matches(_ event: NSEvent, keys: String) -> Bool {
        guard let name = HotkeyEvent.name(of: event) else { return false }
        let pressed = HotkeyEvent.modifiers(event.modifierFlags, isApple: true).sorted() + [name]
        return HotkeyKeys.same(pressed.joined(separator: "+"), keys)
    }
}
