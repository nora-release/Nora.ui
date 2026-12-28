import AppKit
import Hugeicons
import SwiftUI
import Testing
@testable import NoraUI

/// A spinner that turns unseen keeps the whole window laying itself out, so a button may hold
/// one only while it loads.
@MainActor
@Suite(.serialized)
struct ButtonIdleTests {
    @Test func buttonsAtRestDrawNothingOverAndOver() async throws {
        let resting = try await passes { _ in
            NoraUI.Button("Save", icon: .tick02)
            NoraUI.Button("Save")
            ActionIcon(icon: .tick02, title: "Save")
        }
        #expect(resting < 5)
        let loading = try await passes { _ in NoraUI.Button("Save", loading: true) }
        #expect(loading > resting)
    }

    /// How many times the window lays out in half a second, once it has settled.
    private func passes(@ViewBuilder _ content: @escaping (Int) -> some View) async throws -> Int {
        let host = CountingHost(rootView: AnyView(VStack { content(0) }.frame(width: 300, height: 200)))
        let window = NSWindow(contentRect: CGRect(x: -4000, y: -4000, width: 300, height: 200), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = host
        defer { window.close() }
        try await Task.sleep(for: .milliseconds(700))
        host.count = 0
        try await Task.sleep(for: .milliseconds(500))
        return host.count
    }
}

private final class CountingHost: NSHostingView<AnyView> {
    var count = 0

    override func layout() {
        super.layout()
        count += 1
    }
}
