import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
struct PopupGrowthTests {
    enum Popup: CaseIterable {
        case popover, dropdown, select, modal, floatingPanel
    }

    /// A view left between pixels by the popup's growth draws its text blurred.
    @Test(arguments: Popup.allCases)
    func whatIsInAPopupLandsOnWholePixelsOnceItHasGrown(_ popup: Popup) async throws {
        _ = NSApplication.shared
        let window = NSWindow(
            contentRect: NSRect(x: -3000, y: 200, width: 801, height: 601), styleMask: [.borderless],
            backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: PopupSample(popup: popup))
        defer { window.close() }
        // Other tests may hold the main thread for a while before it opens.
        for _ in 0 ..< 250 where window.childWindows?.isEmpty ?? true {
            try await Task.sleep(for: .milliseconds(20))
        }
        let shown = try #require(window.childWindows?.first)
        try await Task.sleep(for: .milliseconds(500))
        let content = try #require(shown.contentView)
        let frames = descendants(of: content).map { $0.convert($0.bounds, to: nil) }
        #expect(frames.count > 5)
        let scale = shown.backingScaleFactor
        let blurred = frames.filter { frame in
            [frame.minX, frame.minY, frame.width, frame.height].contains { edge in
                abs(edge * scale - (edge * scale).rounded()) > 0.001
            }
        }
        #expect(blurred.isEmpty, "\(popup)")
    }

    private func descendants(of view: NSView) -> [NSView] {
        view.subviews.flatMap { [$0] + descendants(of: $0) }
    }
}

private struct PopupSample: View {
    let popup: PopupGrowthTests.Popup

    var body: some View {
        VStack {
            switch popup {
            case .popover:
                Popover(trigger: .click, open: .constant(true), padding: 0) { content } label: { NoraUI.Button("Open") }
            case .dropdown:
                DropdownMenu(items: { (0 ..< 80).map { DropdownMenuItem(key: "\($0)", label: "Row \($0)") } }, open: .constant(true)) {
                    NoraUI.Button("Open")
                }
            case .select:
                Select(
                    options: (0 ..< 30).map { .option("Row \($0)", value: $0) },
                    value: .constant(3), open: true
                )
            case .modal:
                Modal(open: true, title: "Title") { content }
            case .floatingPanel:
                FloatingPanel(open: true, onClose: {}, title: "Title") { content }
            }
        }
        .frame(width: 801, height: 601)
    }

    private var content: some View {
        VStack(spacing: 0) {
            SearchBar(value: .constant(""), placeholder: "Search", autoFocus: true)
            ScrollArea {
                VStack {
                    ForEach(0 ..< 20, id: \.self) { row in NoraUI.Button("Row \(row)", variant: .text) {} }
                }
            }
            .frame(height: 251)
        }
        .frame(width: 389)
    }
}
