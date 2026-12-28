import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Text that streams into a body", .serialized)
struct MarkdownStreamedBodyTests {
    private static let reply = """
    ## 总结 **重点**

    这是 **非常重要** 的 *一点*，运行 `make build`，再看 [文档](https://example.com/a_b/c) 了解。It costs 2 * 3 dollars, ~~not~~ 5.

    Steps:
    - **First** do `this`
    - Then [read it](https://example.com)
      1. *Slowly*
      2. Again

    > Quoted **text** here.

    The end of **it**.
    """

    @Test("no mark shows and goes: the text only grows")
    func onlyGrows() {
        let renderer = MarkdownRenderer(alerts: true)
        var shown = ""
        for count in 1 ... Self.reply.count {
            let source = UnfinishedMarkdown.closed(String(Self.reply.prefix(count)))
            let text = renderer.attributedString(from: source).string.trimmingCharacters(in: .whitespacesAndNewlines)
            #expect(text.hasPrefix(shown), "\(Self.reply.prefix(count).suffix(30).debugDescription): \(shown.suffix(20).debugDescription) became \(text.suffix(20).debugDescription)")
            shown = text
        }
        #expect(!shown.contains("**") && !shown.contains("`") && !shown.contains("]("))
    }

    private func body() -> (window: NSWindow, body: MarkdownBodyView) {
        let body = MarkdownBodyView()
        body.frame = NSRect(x: 0, y: 0, width: 400, height: 200)
        let window = NSWindow(contentRect: body.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView?.addSubview(body)
        return (window, body)
    }

    private func show(_ text: String, isStreaming: Bool, in body: MarkdownBodyView) {
        body.configure(attributedText: MarkdownRenderer().attributedString(from: text), messageID: "a", conversationID: nil,
                       isStreaming: isStreaming, onHeightChanged: {})
    }

    @Test("the last words fade in after the reply has ended", .enabled(if: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion))
    func lastWordsFadeIn() async throws {
        let (window, body) = body()
        defer { window.close() }
        show("One", isStreaming: true, in: body)
        show("One two", isStreaming: true, in: body)
        // Right behind the text before it, which would have it wait to be drawn.
        show("One two three", isStreaming: false, in: body)
        #expect(body.string == "One two three")
        #expect(body.streamLabel.isAnimating)
        #expect(!body.isStreaming)
        // Drawn again, and with a line about the reply under it, as a finished reply's row is.
        show("One two three", isStreaming: false, in: body)
        #expect(body.streamLabel.isAnimating)
        show("One two three\n\nModel", isStreaming: false, in: body)
        #expect(body.string.contains("Model"))
        #expect(body.streamLabel.isAnimating)
        try await until { !body.streamLabel.isAnimating }
        #expect(!body.streamLabel.isAnimating)
    }

    @Test("a reply that arrives finished shows at once")
    func finishedShowsAtOnce() {
        let (window, body) = body()
        defer { window.close() }
        show("One two", isStreaming: false, in: body)
        #expect(body.string == "One two")
        #expect(!body.streamLabel.isAnimating)
    }

    @Test("settled code stays settled when more letters are chosen to show stand-ins")
    func settledCodeStays() {
        defer { StreamTuning.current = .defaults }
        let glyphs = MarkdownDecodeGlyphs()
        glyphs.reset(length: 40)
        StreamTuning.current.decodeTail = 30
        #expect(!glyphs.isAnimating)
        glyphs.grow(to: 41)
        #expect(glyphs.isAnimating)
    }

    private func until(_ isMet: () -> Bool) async throws {
        for _ in 0 ..< 200 where !isMet() { try await Task.sleep(for: .milliseconds(10)) }
    }
}
