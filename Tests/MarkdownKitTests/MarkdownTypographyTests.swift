import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Markdown document sizes and features")
struct MarkdownTypographyTests {
    private func paragraph(_ text: NSAttributedString, at word: String) throws -> NSParagraphStyle {
        let range = (text.string as NSString).range(of: word)
        try #require(range.location != NSNotFound)
        return try #require(text.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)
    }

    private func size(_ text: NSAttributedString, at word: String) throws -> CGFloat {
        let range = (text.string as NSString).range(of: word)
        try #require(range.location != NSNotFound)
        return try #require(text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont).pointSize
    }

    @Test("A document's headings and room are LobeHub's default, a message's its chat")
    func headings() throws {
        let source = "# One\n\n## Two\n\n### Three\n\n#### Four\n\n##### Five"
        let body = MarkdownFont.body(ofSize: 16).pointSize
        let document = MarkdownRenderer(typography: .document).attributedString(from: source)
        for (word, scale) in [("One", 2.5), ("Two", 2), ("Three", 1.5), ("Four", 1.25), ("Five", 1)] {
            #expect(try abs(size(document, at: word) - body * scale) < 0.01)
        }
        // 0.8 em of a heading's own size, but never less than the body's.
        #expect(try abs(paragraph(document, at: "One").paragraphSpacing - body * 2) < 0.01)
        #expect(try abs(paragraph(document, at: "Four").paragraphSpacing - body) < 0.01)

        let chatBody = MarkdownFont.body(ofSize: 14).pointSize
        let chat = MarkdownRenderer().attributedString(from: source)
        #expect(try abs(size(chat, at: "One") - chatBody * 1.375) < 0.01)
        #expect(try abs(paragraph(chat, at: "One").paragraphSpacing - chatBody) < 0.01)
    }

    @Test("Lines and paragraphs take the multiples they are given")
    func spacing() throws {
        var typography = MarkdownTypography.document
        typography.lineHeight = 2
        typography.marginMultiple = 3
        let text = MarkdownRenderer(typography: typography).attributedString(from: "First\n\nSecond\n\nThird")
        let em = MarkdownFont.body(ofSize: 16).pointSize
        #expect(try abs(paragraph(text, at: "Second").minimumLineHeight - em * 2) < 0.01)
        #expect(try abs(paragraph(text, at: "Second").paragraphSpacing - em * 1.5) < 0.01)
    }

    @Test("A document marks its lists with dashes, a message with discs")
    func listMarkers() {
        #expect(MarkdownRenderer(typography: .document).attributedString(from: "- One").string.hasPrefix("-\t"))
        #expect(MarkdownRenderer().attributedString(from: "- One").string.hasPrefix("•\t"))
    }

    @Test("Formulas, diagrams and pages are drawn only when asked for")
    func features() {
        let source = "A $x$ b\n\n```mermaid\ngraph TD\nA-->B\n```\n\n```html\n<p>Hi</p>\n```\n"
        func kinds(_ blocks: [ContentBlock]) -> [RichContent.Kind] {
            blocks.compactMap { if case let .rich(content) = $0 { content.kind } else { nil } }
        }
        #expect(kinds(RichContent.parse(source: source, idPrefix: "t")) == [.math, .mermaid])
        #expect(kinds(RichContent.parse(source: source, idPrefix: "t", pages: true)) == [.math, .mermaid, .html])
        #expect(kinds(RichContent.parse(source: source, idPrefix: "t", math: false, diagrams: false)).isEmpty)
    }

    @Test("A document is as tall as its text, and taller when narrower")
    func height() {
        let view = MarkdownDocumentView()
        view.configure(source: "# Title\n\n" + String(repeating: "Words that wrap onto more lines. ", count: 20))
        #expect(view.height(width: 300) > view.height(width: 600))
        let tall = view.height(width: 600)
        view.configure(source: "# Title")
        #expect(view.height(width: 600) < tall)
    }

    @Test("A picture comes from where the owner says it is", .timeLimit(.minutes(1)))
    func ownMedia() async throws {
        let picture = NSImage(size: NSSize(width: 40, height: 20), flipped: false) { rect in
            NSColor.black.setFill()
            rect.fill()
            return true
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).tiff")
        try #require(picture.tiffRepresentation).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        let view = MarkdownDocumentView(frame: NSRect(x: 0, y: 0, width: 400, height: 400))
        defer { view.invalidate() }
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = view
        var asked: [String] = []
        view.mediaURLProvider = { attachment in
            asked.append(attachment.source)
            return file
        }
        view.configure(source: "![A picture](private:1)")
        view.layoutSubtreeIfNeeded()
        let waiting = view.height(width: 400)
        while view.height(width: 400) == waiting {
            try await Task.sleep(for: .milliseconds(10))
            view.layoutSubtreeIfNeeded()
        }
        #expect(asked == ["private:1"])
        #expect(view.height(width: 400) < waiting)
    }

    @Test("Folding a code block makes the document shorter")
    func foldsCode() async throws {
        let view = MarkdownDocumentView(frame: NSRect(x: 0, y: 0, width: 600, height: 400))
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = view
        view.configure(source: "```swift\n" + (1 ... 12).map { "let value\($0) = \($0)" }.joined(separator: "\n") + "\n```\n")
        view.layoutSubtreeIfNeeded()
        let open = view.height(width: 600)
        var changes = 0
        view.onHeightChange = { changes += 1 }
        func buttons(_ view: NSView) -> [NSButton] { view.subviews.flatMap { [$0 as? NSButton].compactMap(\.self) + buttons($0) } }
        try #require(buttons(view).first { $0.accessibilityIdentifier() == "markdown.code.toggle.0" }).performClick(nil)
        #expect(changes == 1)
        #expect(view.height(width: 600) < open)
    }

    @Test("A block formula's place takes the height it was drawn at")
    func placesFormulas() async throws {
        let view = MarkdownDocumentView(frame: NSRect(x: 0, y: 0, width: 600, height: 400))
        let window = NSWindow(contentRect: view.frame, styleMask: .borderless, backing: .buffered, defer: true)
        window.contentView = view
        view.configure(source: "Before\n\n$$\nx = 1\n$$\n\nAfter")
        let first = view.height(width: 600)
        for _ in 0 ..< 200 where view.height(width: 600) == first {
            view.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(view.height(width: 600) != first)
    }
}
