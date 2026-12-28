import AppKit
import SwiftUI
import Testing

/// A view in a window off the screen, whose buttons are found by their labels and pressed.
@MainActor
final class PressHost {
    private let window: NSWindow

    init(@ViewBuilder content: () -> some View) {
        // SwiftUI makes its elements only once something reads the screen.
        _ = NSApplication.shared
        NSApp.setValue(true, forKey: "accessibilityEnhancedUserInterface")
        window = NSWindow(
            contentRect: CGRect(x: -3000, y: 0, width: 260, height: 160), styleMask: [.borderless],
            backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: content().frame(width: 260, height: 160))
    }

    func close() { window.close() }

    func press(_ label: String) async throws {
        #expect(try await element(label).press())
        try await Task.sleep(for: .milliseconds(60))
    }

    func element(_ label: String) async throws -> PressElement {
        let end = ContinuousClock.now + .seconds(5)
        while ContinuousClock.now < end {
            if let root = window.contentView, let found = PressElement(object: root).button(label) { return found }
            try await Task.sleep(for: .milliseconds(20))
        }
        throw Missing(label: label)
    }

    private struct Missing: Error { let label: String }
}

/// One of SwiftUI's elements, which answer the accessibility methods without declaring them.
@MainActor
struct PressElement {
    let object: NSObject

    var isSelected: Bool { flag("isAccessibilitySelected") }
    var isEnabled: Bool { flag("isAccessibilityEnabled") }
    func press() -> Bool { flag("accessibilityPerformPress") }

    func button(_ label: String) -> PressElement? {
        if value("accessibilityRole") as? String == NSAccessibility.Role.button.rawValue,
           value("accessibilityLabel") as? String == label { return self }
        for child in value("accessibilityChildren") as? [NSObject] ?? [] {
            if let found = PressElement(object: child).button(label) { return found }
        }
        return nil
    }

    private func value(_ name: String) -> Any? {
        let selector = NSSelectorFromString(name)
        guard object.responds(to: selector) else { return nil }
        return object.perform(selector)?.takeUnretainedValue()
    }

    private func flag(_ name: String) -> Bool {
        let selector = NSSelectorFromString(name)
        guard object.responds(to: selector), let method = object.method(for: selector) else { return false }
        typealias Getter = @convention(c) (AnyObject, Selector) -> Bool
        return unsafeBitCast(method, to: Getter.self)(object, selector)
    }
}
