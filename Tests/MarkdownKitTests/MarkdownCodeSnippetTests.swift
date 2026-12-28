import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Compact native code snippets")
struct MarkdownCodeSnippetTests {
    @Test("the application always defaults to full featured code and snippets require explicit opt in")
    func defaultsToFullFeaturedCode() {
        let examples = [
            "", "print(42)", "print(42)\n", "print(42)\r\n",
            String(repeating: "x", count: 32), String(repeating: "x", count: 33),
            String(repeating: "x", count: 31) + "\n", String(repeating: "x", count: 32) + "\n",
            String(repeating: "👋", count: 16), String(repeating: "👋", count: 17),
            "first\nsecond", "first\nsecond\n", "first\rsecond",
        ]
        for source in examples {
            let block = MarkdownCodeBlock(language: "unknown", source: source)
            #expect(!block.isSnippet)
            #expect(block.source.utf16.elementsEqual(source.utf16))
        }
        #expect(MarkdownCodeBlock(language: "swift", source: "print(42)", isSnippet: true).isSnippet)
    }

    @Test("code is as tall at every width, its lines never wrapping", arguments: ["let a = 1\nlet b = 2\n", "", String(repeating: "wide ", count: 80)])
    func keepsItsHeightAtEveryWidth(source: String) {
        let block = MarkdownCodeBlock(language: "swift", source: source)
        let content = NSAttributedString(string: source, attributes: [.font: MarkdownFont.code(ofSize: 11.9)])
        func size(_ width: CGFloat) -> NSSize {
            MarkdownEmbeddedCode(block: block, content: content, indent: 0, trailingInset: 0).measurement(viewportWidth: width)
        }
        let code = MarkdownEmbeddedCode(block: block, content: content, indent: 0, trailingInset: 0)
        for width: CGFloat in [40, 300, 900] { #expect(code.measurement(viewportWidth: width) == size(width)) }
        #expect(size(40).height == size(900).height)
        #expect(size(900).width >= 900)
    }

    @Test("closed and streaming snippets have one 38pt row with visible copy and selectable original text")
    func laysOutAndCopiesSnippet() throws {
        _ = NSApplication.shared
        for closed in [false, true] {
            let source = closed ? "  print(\"你好 👋\")  \n" : "  print(\"你好 👋\")  "
            let view = makeView("```swift\n" + source + (closed ? "```\n\nAfter" : ""), width: 320)
            let window = window(containing: view)
            defer { window.close() }
            let card = try layout(in: view)
            let header = try #require(view.subviews.compactMap { $0 as? MarkdownCodeHeaderView }.first)
            let viewport = try #require(view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first)
            let copy = try copyButton(in: header)
            #expect(card.block.isSnippet)
            #expect(card.frame.height == 38)
            #expect(header.frame.height == 38)
            #expect(viewport.frame.minY == card.frame.minY)
            #expect(viewport.frame.height == 38)
            #expect(viewport.frame.maxX == card.frame.maxX - 40)
            #expect(viewport.textView.frame.minX == 12)
            #expect(abs(viewport.textView.frame.midY - 19) < 0.01)
            #expect(copy.alphaValue == 1)
            #expect(copy.frame.size == NSSize(width: 24, height: 24))
            #expect(copy.frame.minY == 7)
            #expect(copy.frame.maxX == header.bounds.width - 8)
            #expect(header.accessibilityChildren()?.count == 1)
            #expect(header.accessibilityChildren()?.first as? NSButton === copy)
            #expect(header.subviews.compactMap { $0 as? NSButton }.filter { !$0.isHidden }.count == 1)
            #expect(viewport.textView.string.utf16.elementsEqual(source.utf16))
            #expect(window.makeFirstResponder(viewport.textView))
            viewport.textView.setSelectedRange(NSRange(location: 0, length: source.utf16.count))
            #expect(viewport.selectedText == source)
            var copied: String?
            view.onCopyCode = { copied = $0 }
            copy.performClick(nil)
            #expect(copied?.utf16.elementsEqual(source.utf16) == true)
            #expect(viewport.selectedText == source)
            let textPoint = view.convert(NSPoint(x: 15, y: 10), from: viewport)
            #expect(header.hitTest(textPoint) == nil)
            let copyPoint = view.convert(NSPoint(x: 12, y: 12), from: copy)
            #expect(header.hitTest(copyPoint) === copy)
        }
    }

    @Test("a narrow quoted snippet scrolls horizontally while keeping its copy button and Unicode selection")
    func scrollsNarrowSnippet() throws {
        let source = String(repeating: "中", count: 32)
        let view = makeView("> ```text\n> " + source, width: 150)
        let window = window(containing: view)
        defer { window.close() }
        let card = try layout(in: view)
        let viewport = try #require(view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first)
        let header = try #require(view.subviews.compactMap { $0 as? MarkdownCodeHeaderView }.first)
        let copy = try copyButton(in: header)
        #expect(card.frame.minX == 18)
        #expect(card.frame.height == 38)
        #expect(card.frame.maxX <= 136)
        #expect(viewport.scrollView.documentView!.frame.width > viewport.bounds.width)
        #expect(window.makeFirstResponder(viewport.textView))
        viewport.textView.setSelectedRange(NSRange(location: 4, length: 4))
        viewport.scrollView.contentView.scroll(to: NSPoint(x: 80, y: 0))
        for width: CGFloat in [200, 150] {
            view.frame.size.width = width
            view.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
            view.needsLayout = true
            view.layoutSubtreeIfNeeded()
            #expect(view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first === viewport)
            #expect(viewport.selectedText == String(repeating: "中", count: 4))
            #expect(abs(viewport.scrollView.contentView.bounds.minX - 80) < 1)
            #expect(header.convert(copy.bounds, from: copy).maxX <= header.bounds.width)
        }
    }

    @Test("growing a snippet into ordinary code reuses its native text view and copy action")
    func preservesSelectionAcrossStreamingTransition() throws {
        let source = "let 中文 = \"👩🏽‍💻\"\n"
        let view = makeView("```swift\n" + source, width: 320)
        let window = window(containing: view)
        defer { window.close() }
        let viewport = try #require(view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first)
        let header = try #require(view.subviews.compactMap { $0 as? MarkdownCodeHeaderView }.first)
        let copy = try copyButton(in: header)
        #expect(try layout(in: view).block.isSnippet)
        #expect(window.makeFirstResponder(viewport.textView))
        viewport.textView.setSelectedRange((source as NSString).range(of: "中文 = \"👩🏽‍💻\""))
        let expanded = source + "print(中文)\n"
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: "```swift\n" + expanded + "```"))
        view.needsLayout = true
        view.layoutSubtreeIfNeeded()
        #expect(view.subviews.compactMap { $0 as? MarkdownCodeViewport }.first === viewport)
        #expect(try copyButton(in: header) === copy)
        #expect(!(try layout(in: view)).block.isSnippet)
        #expect(try layout(in: view).frame.height > 38)
        #expect(header.frame.height == 32)
        #expect(header.accessibilityChildren()?.count == 4)
        #expect(viewport.selectedText == "中文 = \"👩🏽‍💻\"")
        var copied: String?
        view.onCopyCode = { copied = $0 }
        copy.performClick(nil)
        #expect(copied == expanded)
    }

    @Test("snippet content stays visible when its ordinal has a stale ordinary-code collapse state")
    func ignoresStaleCollapseState() throws {
        let source = "print(42)\n"
        let text = explicitSnippet(MarkdownRenderer().attributedString(from: "```swift\n" + source + "```"))
        MarkdownCodeProjection.apply(to: text, collapsedCodeBlocks: [0])
        let view = makeView(text, width: 320)
        let card = try layout(in: view)
        #expect(card.block.isSnippet)
        #expect(!card.block.isCollapsed)
        #expect(card.frame.height == 38)
        #expect(view.string == source)
    }

    private func makeView(_ markdown: String, width: CGFloat) -> MarkdownSelectableTextView {
        makeView(explicitSnippet(MarkdownRenderer().attributedString(from: markdown)), width: width)
    }

    private func explicitSnippet(_ content: NSAttributedString) -> NSMutableAttributedString {
        let text = NSMutableAttributedString(attributedString: content)
        var blocks: [(NSRange, MarkdownCodeBlock)] = []
        text.enumerateAttribute(.markdownCodeBlock, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            if let block = value as? MarkdownCodeBlock { blocks.append((range, block)) }
        }
        for (range, block) in blocks {
            text.addAttribute(.markdownCodeBlock,
                              value: MarkdownCodeBlock(language: block.language, source: block.source, ordinal: block.ordinal,
                                                       isCollapsed: block.isCollapsed, isSnippet: true),
                              range: range)
        }
        return text
    }

    private func makeView(_ content: NSAttributedString, width: CGFloat) -> MarkdownSelectableTextView {
        _ = NSApplication.shared
        let view = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: width, height: 700), textContainer: nil)
        view.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        view.textStorage?.setAttributedString(content)
        view.needsLayout = true
        view.layoutSubtreeIfNeeded()
        return view
    }

    private func layout(in view: MarkdownSelectableTextView) throws -> MarkdownCodeBlockLayout {
        let manager = try #require(view.layoutManager as? MarkdownTextLayoutManager)
        let container = try #require(view.textContainer)
        return try #require(manager.codeBlockLayouts(in: container).first)
    }

    private func copyButton(in header: MarkdownCodeHeaderView) throws -> MarkdownActionButton {
        try #require(header.subviews.compactMap { $0 as? MarkdownActionButton }.first { $0.accessibilityIdentifier() == "markdown.code.copy" })
    }

    private func window(containing view: NSView) -> NSWindow {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 700), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 700, height: 700))
        window.contentView?.addSubview(view)
        return window
    }
}
