import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown blocks")
struct MarkdownBlockTests {
    @Test("a single paragraph reserves both real four point outer margins")
    func measuresParagraphOuterMargins() throws {
        let text = MarkdownRenderer().attributedString(from: "Hi! How can I help you today?")
        let storage = NSTextStorage(attributedString: text)
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: 1000, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        let used = manager.usedRect(for: container)
        #expect(abs(used.height - 30.4) < 0.02)
        // The article's separate one point side padding makes its width 200.47.
        #expect(abs(used.width + 2 - 200.46875) < 0.02)
        #expect(text.string == "Hi! How can I help you today?")
    }

    @Test("task markers draw separately from selectable Unicode text")
    func taskMarkers() throws {
        let source = "- [ ] 待完成\n- [x] 完成 👩🏽‍💻\n- [X] 大写标记\n- [maybe] 普通文字"
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string == "\t待完成\n\t完成 👩🏽‍💻\n\t大写标记\n•\t[maybe] 普通文字")
        #expect(!text.string.contains("\u{FFFC}"))
        var markers: [MarkdownTaskMarker] = []
        text.enumerateAttribute(.markdownTaskMarker, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            guard let marker = value as? MarkdownTaskMarker else { return }
            markers.append(marker)
            #expect((text.string as NSString).substring(with: range) == "\t")
        }
        #expect(markers.map(\.checked) == [false, true, true])
        #expect(markers.allSatisfy { $0.indent == 0 })
    }

    @Test("thematic breaks are native rules while similar code and text remain literal")
    func thematicBreaks() throws {
        let renderer = MarkdownRenderer()
        for source in ["---", "* * *", " ___ "] {
            let text = renderer.attributedString(from: source)
            #expect(text.string == "\n")
            #expect(text.attribute(.markdownThematicBreak, at: 0, effectiveRange: nil) as? CGFloat == 0)
            let style = try #require(text.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
            #expect(style.minimumLineHeight == 1)
            #expect(style.paragraphSpacingBefore == 21)
            #expect(style.paragraphSpacing == 21)
        }
        let code = renderer.attributedString(from: "    ---")
        #expect(code.string == "---")
        #expect(code.attribute(.markdownThematicBreak, at: 0, effectiveRange: nil) == nil)
        #expect(code.attribute(.markdownCodeBlock, at: 0, effectiveRange: nil) is MarkdownCodeBlock)
        #expect(renderer.attributedString(from: "- -").string == "•\t-")
        #expect(renderer.attributedString(from: "正文\n\n---\n\n继续").string == "正文\n\n\n\n继续")
    }

    @Test("Setext headings consume only their underline and preserve multiline Unicode")
    func setextHeadings() throws {
        let renderer = MarkdownRenderer()
        let first = renderer.attributedString(from: "标题 👩🏽‍💻\n第二行\n第三行\n===\n\n正文")
        #expect(first.string == "标题 👩🏽‍💻\n第二行\n第三行\n\n正文")
        let heading = try #require(first.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let bodyRange = (first.string as NSString).range(of: "正文")
        let body = try #require(first.attribute(.font, at: bodyRange.location, effectiveRange: nil) as? NSFont)
        #expect(heading.pointSize == body.pointSize * 1.375)
        #expect(NSFontManager.shared.traits(of: heading).contains(.boldFontMask))
        let firstLine = try paragraphStyle(in: first, for: "标题")
        let middleLine = try paragraphStyle(in: first, for: "第二行")
        let lastLine = try paragraphStyle(in: first, for: "第三行")
        #expect(firstLine.paragraphSpacingBefore == 14)
        #expect(firstLine.paragraphSpacing == 0)
        #expect(middleLine.paragraphSpacingBefore == 0)
        #expect(middleLine.paragraphSpacing == 0)
        #expect(lastLine.paragraphSpacingBefore == 0)
        #expect(lastLine.paragraphSpacing == 14)
        let second = renderer.attributedString(from: "第二级\n---")
        #expect(second.string == "第二级")
        let secondFont = try #require(second.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        #expect(secondFont.pointSize == body.pointSize * 1.25)
    }

    @Test("nested lists and continued paragraphs share their parent indentation")
    func listContinuation() throws {
        let renderer = MarkdownRenderer()
        for padding in ["  ", "    "] {
            let text = renderer.attributedString(from: "- 父项\n\(padding)延续说明 👩🏽‍💻\n\(padding)- 子项\n- 后续")
            #expect(text.string == "•\t父项\n延续说明 👩🏽‍💻\n◦\t子项\n•\t后续")
            let parent = try paragraphStyle(in: text, for: "父项")
            let continuation = try paragraphStyle(in: text, for: "延续说明")
            let child = try paragraphStyle(in: text, for: "子项")
            let next = try paragraphStyle(in: text, for: "后续")
            #expect(continuation.headIndent == parent.headIndent)
            #expect(continuation.firstLineHeadIndent == parent.headIndent)
            #expect(child.firstLineHeadIndent >= parent.headIndent)
            #expect(child.firstLineHeadIndent < child.headIndent)
            #expect(child.headIndent > parent.headIndent)
            #expect(next.headIndent == parent.headIndent)
            #expect(text.attribute(.markdownCodeBlock, at: (text.string as NSString).range(of: "延续说明").location, effectiveRange: nil) == nil)
        }
        let lazy = renderer.attributedString(from: "- 第一行\n未缩进续行\n  后续说明")
        #expect(lazy.string == "•\t第一行\n未缩进续行\n后续说明")
        #expect(try paragraphStyle(in: lazy, for: "第一行").paragraphSpacing == 0)
        #expect(try paragraphStyle(in: lazy, for: "未缩进续行").headIndent == 28)
    }

    @Test("ordered list numbering advances and aligns its native markers")
    func orderedLists() throws {
        let text = MarkdownRenderer().attributedString(from: "1. First\n1. Second\n1. Third")
        #expect(text.string == "1.\tFirst\n2.\tSecond\n3.\tThird")
        let first = try paragraphStyle(in: text, for: "First")
        #expect(try paragraphStyle(in: text, for: "Second").headIndent == first.headIndent)
        #expect(try paragraphStyle(in: text, for: "Third").headIndent == first.headIndent)
    }

    @Test("list containers preserve fenced and indented code without interpreting code markers")
    func listCodeSource() throws {
        let renderer = MarkdownRenderer()
        let source = "- 父项\n  ```swift\n  - not a list\n  \tlet greeting = \"👩🏽‍💻\"\n  ```\n- 后续"
        let text = renderer.attributedString(from: source)
        let range = (text.string as NSString).range(of: "- not a list")
        let code = try #require(text.attribute(.markdownCodeBlock, at: range.location, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(code.source == "- not a list\n\tlet greeting = \"👩🏽‍💻\"\n")
        #expect(text.string.hasSuffix("•\t后续"))
        #expect(text.attribute(.markdownBlockIndent, at: range.location, effectiveRange: nil) as? CGFloat == 28)

        let indented = renderer.attributedString(from: "- 父项\n      - literal\n      \tkeep tab\n- 后续")
        let literal = (indented.string as NSString).range(of: "- literal")
        let indentedCode = try #require(indented.attribute(.markdownCodeBlock, at: literal.location, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(indentedCode.source == "- literal\n\tkeep tab")
        #expect(indented.string.hasSuffix("•\t后续"))
    }

    @Test("empty closed and streaming fences retain a native card with empty copied source")
    func emptyCodeCard() throws {
        let renderer = MarkdownRenderer()
        for markdown in ["```swift", "```swift\n", "```swift\n```"] {
            let text = renderer.attributedString(from: markdown)
            #expect(text.string == "\n")
            let code = try #require(text.attribute(.markdownCodeBlock, at: 0, effectiveRange: nil) as? MarkdownCodeBlock)
            #expect(code.source.isEmpty)
            #expect(code.language == "swift")
        }
    }

    @Test("quotes reuse native headings, lists, rules, code, and nested quote positions")
    func quotedBlocks() throws {
        let source = "> # 标题\n>\n> - 列表\n>\n> > 第二层 👩🏽‍💻\n>\n> ---\n>\n> ```swift\n> \tprint(\"你好\")\n> ```"
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string.contains("标题\n\n•\t列表"))
        #expect(!text.string.contains(">"))
        #expect(!text.string.contains("#"))
        let nested = (text.string as NSString).range(of: "第二层")
        #expect(text.attribute(.markdownQuoteOrigins, at: nested.location, effectiveRange: nil) as? [CGFloat] == [0, 18])
        #expect(text.attribute(.markdownQuoteDepth, at: nested.location, effectiveRange: nil) as? Int == 2)
        let codeRange = (text.string as NSString).range(of: "\tprint")
        let code = try #require(text.attribute(.markdownCodeBlock, at: codeRange.location, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(code.source == "\tprint(\"你好\")\n")
        #expect(text.attribute(.markdownBlockIndent, at: codeRange.location, effectiveRange: nil) as? CGFloat == 18)
        var ruleIndents: [CGFloat] = []
        text.enumerateAttribute(.markdownThematicBreak, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if let indent = value as? CGFloat { ruleIndents.append(indent) }
        }
        #expect(ruleIndents == [18])

        let listQuote = MarkdownRenderer().attributedString(from: "- > 引用内容")
        let range = (listQuote.string as NSString).range(of: "引用内容")
        #expect(listQuote.attribute(.markdownQuoteOrigins, at: range.location, effectiveRange: nil) as? [CGFloat] == [28])
        #expect(try paragraphStyle(in: listQuote, for: "引用内容").headIndent == 46)
    }

    @Test("streaming task and nested code blocks retain their complete Unicode source")
    func streamingBlocks() throws {
        let renderer = MarkdownRenderer()
        let source = "- [x] 完成 👩🏽‍💻\n- 代码\n  ```swift\n  \tprint(\"你好 👩🏽‍💻\")\n  ```"
        for index in source.indices {
            let prefix = String(source[..<index])
            let text = renderer.attributedString(from: prefix)
            #expect(!text.string.contains("\u{FFFC}"))
            if prefix.contains("完成 👩🏽‍💻") { #expect(text.string.contains("完成 👩🏽‍💻")) }
            if prefix.contains("print(\"你好 👩🏽‍💻\")") { #expect(text.string.contains("print(\"你好 👩🏽‍💻\")")) }
        }
        let completed = renderer.attributedString(from: source)
        let range = (completed.string as NSString).range(of: "\tprint")
        let code = try #require(completed.attribute(.markdownCodeBlock, at: range.location, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(code.source == "\tprint(\"你好 👩🏽‍💻\")\n")
    }

    @Test("chat typography follows the reference while code uses independent sizes")
    func chatTypography() throws {
        let text = MarkdownRenderer().attributedString(from: "#### 四级标题\n\n正文 `inline`\n\n```swift\nlet value = 1\n```")
        let heading = try #require(text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        #expect(heading.pointSize == 14 * 1.0625)
        #expect(NSFontManager.shared.traits(of: heading).contains(.boldFontMask))
        let headingStyle = try paragraphStyle(in: text, for: "四级标题")
        #expect(headingStyle.minimumLineHeight == heading.pointSize * 1.25)
        #expect(headingStyle.paragraphSpacingBefore >= 14)
        #expect(headingStyle.paragraphSpacing >= 14)
        let body = (text.string as NSString).range(of: "正文")
        #expect(text.attribute(.kern, at: body.location, effectiveRange: nil) as? CGFloat == 14 * 0.02)
        let inline = (text.string as NSString).range(of: "inline")
        let inlineFont = try #require(text.attribute(.font, at: inline.location, effectiveRange: nil) as? NSFont)
        #expect(abs(inlineFont.xHeight - 12.25 * 0.5263671875) < 0.02)
        #expect(text.attribute(.markdownInlineCodeFontSize, at: inline.location, effectiveRange: nil) as? CGFloat == 12.25)
        let code = (text.string as NSString).range(of: "let value")
        let codeFont = try #require(text.attribute(.font, at: code.location, effectiveRange: nil) as? NSFont)
        #expect(abs(codeFont.xHeight - 11.9 * 0.5263671875) < 0.02)
        #expect(abs(try paragraphStyle(in: text, for: "let value").minimumLineHeight - 19.04) < 0.001)
        #expect(try paragraphStyle(in: text, for: "let value").lineSpacing == 0)
    }

    @Test("chat unordered list markers follow nested disc, circle, and square rules")
    func nestedChatBullets() {
        let source = "- 第一层\n  - 第二层\n    - 第三层\n      - 第四层\n- 另一项"
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string == "•\t第一层\n◦\t第二层\n▪\t第三层\n▪\t第四层\n•\t另一项")
        #expect(MarkdownRenderer().attributedString(from: "1) ordered\n   - nested").string == "1.\tordered\n◦\tnested")
    }

    @Test("blank paragraph separators preserve copy text without adding visible rows")
    func collapsesParagraphMarginsWithoutDeletingBlankLines() throws {
        let renderer = MarkdownRenderer()
        let first = renderer.attributedString(from: "第一段 👩🏽‍💻\n\n第二段")
        let extra = renderer.attributedString(from: "第一段 👩🏽‍💻\n\n\n\n第二段")
        #expect(first.string == "第一段 👩🏽‍💻\n\n第二段")
        #expect(extra.string == "第一段 👩🏽‍💻\n\n\n\n第二段")
        #expect(try paragraphStyle(in: first, for: "第一段").paragraphSpacingBefore == 4)
        #expect(try paragraphStyle(in: first, for: "第一段").paragraphSpacing == 7)
        #expect(try paragraphStyle(in: first, for: "第二段").paragraphSpacingBefore == 0)
        #expect(try paragraphStyle(in: first, for: "第二段").paragraphSpacing == 4)
        let a = laidOutY(in: first, for: "第二段")
        let b = laidOutY(in: extra, for: "第二段")
        #expect(abs(a - b) < 0.01)
    }

    @Test("nested quotes reserve the right padding of every ancestor")
    func nestedQuoteRightPadding() throws {
        let text = MarkdownRenderer().attributedString(from: "> > 中文 `inline`\n> >\n> > ```swift\n> > print(42)\n> > ```")
        #expect(try paragraphStyle(in: text, for: "中文").tailIndent == -28)
        let projected = NSMutableAttributedString(attributedString: text)
        MarkdownCodeProjection.apply(to: projected, collapsedCodeBlocks: [])
        let range = (projected.string as NSString).range(of: "print(42)")
        let code = try #require(projected.attribute(.markdownEmbeddedCode, at: range.location, effectiveRange: nil) as? MarkdownEmbeddedCode)
        #expect(code.indent == 36)
        #expect(code.trailingInset == 28)
    }

    private func laidOutY(in text: NSAttributedString, for substring: String) -> CGFloat {
        let storage = NSTextStorage(attributedString: text)
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: 320, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        storage.addLayoutManager(manager)
        manager.addTextContainer(container)
        manager.ensureLayout(for: container)
        let range = (text.string as NSString).range(of: substring)
        return manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: range.location), effectiveRange: nil).minY
    }

    private func paragraphStyle(in text: NSAttributedString, for substring: String) throws -> NSParagraphStyle {
        let range = (text.string as NSString).range(of: substring)
        try #require(range.location != NSNotFound)
        return try #require(text.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)
    }
}
