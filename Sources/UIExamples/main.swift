import AppKit
import SwiftUI

/// Opens the examples window. A plain `NSApplication` rather than an `App` scene, because a
/// SwiftPM executable has no bundle and a scene needs one to come forward.
@MainActor
final class ExamplesAppDelegate: NSObject, NSApplicationDelegate {
    private var window: NSWindow?

    func applicationDidFinishLaunching(_: Notification) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1040, height: 700),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "Nora UI"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.minSize = NSSize(width: 760, height: 480)
        window.contentView = NSHostingView(rootView: ExamplesView(initial: Self.initialExample).toastHost())
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.window = window

        NSApp.mainMenu = Self.mainMenu()
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    /// Quit, and the Edit menu whose shortcuts (⌘X, ⌘C, ⌘V, ⌘A, ⌘Z) reach the focused field.
    private static func mainMenu() -> NSMenu {
        let menu = NSMenu()
        let app = NSMenu()
        app.addItem(withTitle: "Quit Nora UI", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(.separator())
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        for submenu in [app, edit] {
            let item = NSMenuItem()
            item.submenu = submenu
            menu.addItem(item)
        }
        return menu
    }

    func applicationShouldTerminateAfterLastWindowClosed(_: NSApplication) -> Bool {
        true
    }

    /// `UIExamples --example tabs` opens on that example.
    private static var initialExample: Example {
        let arguments = CommandLine.arguments
        guard let index = arguments.firstIndex(of: "--example"), index + 1 < arguments.count else { return .tabs }
        return Example(rawValue: arguments[index + 1]) ?? .tabs
    }
}

let app = NSApplication.shared
let delegate = ExamplesAppDelegate()
app.delegate = delegate
app.run()
