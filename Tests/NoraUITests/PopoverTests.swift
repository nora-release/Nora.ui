import AppKit
import SwiftUI
import Testing
@testable import NoraUI

struct PopoverTests {
    @Test func hoverTriggerNeverOpensOnClick() {
        #expect(PopoverTrigger.hover.opensOnHover)
        #expect(!PopoverTrigger.hover.opensOnClick)
        #expect(!PopoverTrigger.click.opensOnHover)
        #expect(PopoverTrigger.both.opensOnHover && PopoverTrigger.both.opensOnClick)
    }

    @Test func millisecondsWinOverSeconds() {
        #expect(PopoverMetrics.delay(milliseconds: nil, seconds: 0.1) == 100)
        #expect(PopoverMetrics.delay(milliseconds: 250, seconds: 0.1) == 250)
        #expect(PopoverMetrics.delay(milliseconds: nil, seconds: 0.15) == 150)
    }

    @MainActor @Test func anOpenCardFollowsWhatItsContentIsMadeFromAndThenRests() async throws {
        let state = PopoverSample()
        let window = NSWindow(
            contentRect: CGRect(x: -3000, y: 0, width: 200, height: 100), styleMask: [.borderless],
            backing: .buffered, defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: PopoverSampleView(state: state))
        defer { window.close() }
        #expect(try await state.shows("one"))

        state.word = "two"
        #expect(try await state.shows("two"))

        // Other suites keep the main thread busy, so it may still be settling.
        try await Task.sleep(for: .seconds(1))
        let drawn = state.shown.count
        try await Task.sleep(for: .milliseconds(400))
        #expect(state.shown.count == drawn)
    }
}

@MainActor @Observable
private final class PopoverSample {
    var word = "one"
    @ObservationIgnored var shown: [String] = []

    /// Waits for the card to show `text`, up to five seconds.
    func shows(_ text: String) async throws -> Bool {
        let end = ContinuousClock.now + .seconds(5)
        while shown.last != text, ContinuousClock.now < end {
            try await Task.sleep(for: .milliseconds(20))
        }
        return shown.last == text
    }
}

private struct PopoverSampleView: View {
    let state: PopoverSample

    var body: some View {
        let word = state.word
        Popover(trigger: .click, defaultOpen: true) {
            PopoverSampleCard(word: word, state: state)
        } label: {
            NoraUI.Button("Open")
        }
    }
}

private struct PopoverSampleCard: View {
    let word: String
    let state: PopoverSample

    var body: some View {
        let _ = state.shown.append(word)
        SwiftUI.Text(word)
    }
}
