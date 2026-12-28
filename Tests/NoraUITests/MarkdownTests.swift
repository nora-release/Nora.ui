import AppKit
import MarkdownKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Markdown")
struct MarkdownTests {
    private func height(_ markdown: Markdown, width: CGFloat = 480) -> CGFloat {
        let host = NSHostingView(rootView: markdown.frame(width: width))
        host.frame.size = CGSize(width: width, height: 10)
        host.layoutSubtreeIfNeeded()
        return host.fittingSize.height
    }

    @Test("The variants are LobeHub's sizes, and a given size replaces one")
    func variants() {
        #expect(Markdown("a").options.typography == .document)
        #expect(Markdown("a", variant: .chat).options.typography == .chat)
        let own = Markdown("a", variant: .chat, fontSize: 18, lineHeight: 2).options.typography
        #expect(own.fontSize == 18 && own.lineHeight == 2 && own.headerMultiple == 0.25 && own.marginMultiple == 1)
    }

    @Test("A document takes its text's height at its width")
    func fits() {
        let text = String(repeating: "Words that wrap onto more lines. ", count: 12)
        #expect(height(Markdown(text), width: 240) > height(Markdown(text), width: 480))
        #expect(height(Markdown("# Title\n\nText", variant: .chat)) < height(Markdown("# Title\n\nText")))
    }

    @Test("Footnotes can be left out")
    func footnotes() {
        let source = "A note[^1].\n\n[^1]: The reference."
        #expect(height(Markdown(source, showFootnotes: false)) < height(Markdown(source)))
    }

    @Test("A document that is still being written grows with its text")
    func streaming() {
        let host = NSHostingView(rootView: Markdown("One", animated: true).frame(width: 480))
        host.layoutSubtreeIfNeeded()
        let first = host.fittingSize.height
        host.rootView = Markdown("One\n\nTwo\n\n```swift\nlet a = 1", animated: true).frame(width: 480)
        host.layoutSubtreeIfNeeded()
        #expect(host.fittingSize.height > first * 2)
    }

    @Test("A diagram's place grows to what was drawn")
    func diagram() async throws {
        let source = "```mermaid\nsequenceDiagram\n    A->>B: One\n    B-->>A: Two\n    A->>B: Three\n    B-->>A: Four\n    A->>B: Five\n```"
        let host = NSHostingView(rootView: Markdown(source).frame(width: 480).fixedSize(horizontal: false, vertical: true))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 600), styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        let first = host.fittingSize.height
        for _ in 0 ..< 300 where host.fittingSize.height == first {
            try await Task.sleep(for: .milliseconds(10))
            host.layoutSubtreeIfNeeded()
        }
        #expect(host.fittingSize.height != first)
    }
}
