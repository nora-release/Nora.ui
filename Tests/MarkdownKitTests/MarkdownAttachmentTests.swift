import AppKit
import CodeKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("MarkdownView native attachment conversion")
struct MarkdownAttachmentTests {
    @Test("Unicode prose offsets survive code and table compression")
    func mapsUnicodeAcrossAttachments() throws {
        let source = makeSource("Before 👩🏽‍💻\n\n```swift\nlet value = \"👩🏽‍💻\"\n```\n\n| Name | Value |\n| --- | --- |\n| 中文 | 🙂 |\n\nAfter 👨‍👩‍👦")
        let converter = MarkdownAttachments(allowsViews: false)
        let display = converter.convert(source, width: 479)
        #expect(converter.entries.count == 2)
        #expect(display.length < source.length)
        for text in ["Before 👩🏽‍💻", "After 👨‍👩‍👦"] {
            let original = (source.string as NSString).range(of: text)
            let rendered = try #require(converter.displayRange(forSourceRange: original))
            #expect((display.string as NSString).substring(with: rendered) == text)
            #expect(converter.sourceRange(forDisplayRange: rendered) == original)
        }
        for entry in converter.entries {
            #expect(converter.displayRange(forSourceRange: entry.sourceRange) == entry.displayRange)
            #expect(converter.sourceRange(forDisplayRange: entry.displayRange) == entry.sourceRange)
            #expect(entry.attachment.size.width <= 479)
            #expect(entry.attachment.size.height > 0)
            #expect(entry.view == nil)
        }
        #expect(converter.displayRange(forSourceRange: NSRange(location: source.length + 1, length: 0)) == nil)
        #expect(converter.sourceRange(forDisplayRange: NSRange(location: NSNotFound, length: 1)) == nil)
    }

    @Test("Copying the converted document expands exact source and table cell text")
    func copiesExpandedRepresentations() {
        let source = makeSource("First\n\n```swift\nlet x = \"👩🏽‍💻\"\nprint(x)\n```\n\n| A | B |\n| --- | --- |\n| 1 | 中文 |\n\nLast")
        let converter = MarkdownAttachments(allowsViews: false)
        let display = converter.convert(source, width: 320)
        let copied = NSMutableAttributedString(attributedString: display)
        for entry in converter.entries.reversed() {
            copied.replaceCharacters(in: entry.displayRange, with: entry.attachment.attributedStringRepresentation())
        }
        #expect(copied.string == source.markdownCopyText(in: NSRange(location: 0, length: source.length)))
    }

    @Test("Code compression preserves CRLF bytes in copied source")
    func copiesCRLFExactly() throws {
        let codeSource = "let x = 1\r\nprint(x)\r\n"
        let code = MarkdownCodeBlock(language: "swift", source: codeSource)
        let text = NSMutableAttributedString(attributedString: CodeHighlighter().attributedString(code: codeSource, language: "swift"))
        text.addAttribute(.markdownCodeBlock, value: code, range: NSRange(location: 0, length: text.length))
        MarkdownCodeProjection.projectExpanded(in: text)
        let converter = MarkdownAttachments(allowsViews: false)
        let display = NSMutableAttributedString(attributedString: converter.convert(text, width: 479))
        let entry = try #require(converter.entries.first)
        display.replaceCharacters(in: entry.displayRange, with: entry.attachment.attributedStringRepresentation())
        #expect(display.string.utf16.elementsEqual(codeSource.utf16))
    }

    @Test("Resizing keeps attachment and viewport identity and restores a partial code selection")
    func preservesViewsAndCodeSelection() throws {
        _ = NSApplication.shared
        let source = makeSource("First\n\n```swift\nlet 中文 = \"👩🏽‍💻\"\nprint(中文)\n```\n\nLast")
        let converter = MarkdownAttachments()
        _ = converter.convert(source, width: 479)
        let first = try #require(converter.entries.first)
        let code = try #require(first.view as? MarkdownCodeView)
        let selection = (source.string as NSString).range(of: "👩🏽‍💻")
        #expect(converter.setSelectedRange(inSource: selection))
        #expect(converter.selectedText == "👩🏽‍💻")
        #expect(converter.selectionForRestoration == selection)
        converter.resetCopyFeedback()
        #expect(converter.entries.count == 1)
        #expect(converter.selectedText == "👩🏽‍💻")
        _ = converter.convert(source, width: 320)
        let resized = try #require(converter.entries.first)
        #expect(resized.attachment === first.attachment)
        #expect(resized.view === code)
        #expect(code.viewport.textView.string.contains("👩🏽‍💻"))
        #expect(converter.selectedText == "👩🏽‍💻")
        let focused = try #require(converter.focusQuote(inSourceRange: selection))
        #expect(focused.view === code.viewport.textView)
        #expect(focused.rect.height > 0)
        converter.clearSelections()
        #expect(converter.selectedText == nil)
    }

    @Test("The actual Litext Copy command preserves partial code and table selections in both drag directions", arguments: [
        "```swift\nlet value = \"selected 👩🏽‍💻\"\nprint(value)\n```",
        "| Name | Value |\n| --- | --- |\n| 中文 | selected 👩🏽‍💻 |",
    ])
    func copiesNativeCrossAttachmentSelections(block: String) throws {
        _ = NSApplication.shared
        let source = makeSource("Before 👋.\n\n\(block)\n\nAfter 👨‍👩‍👦.")
        let body = MarkdownBodyView()
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 479, height: 700),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = body
        defer { window.close() }
        body.configure(attributedText: source, messageID: "copy", conversationID: "attachment-copy", isStreaming: false,
                       onHeightChanged: {})
        body.layoutSubtreeIfNeeded()
        let text = source.string as NSString
        let selected = text.range(of: "selected 👩🏽‍💻")
        let after = text.range(of: "After")
        #expect(selected.location != NSNotFound && after.location != NSNotFound)
        let ranges = [
            NSRange(location: selected.location, length: after.location - selected.location),
            NSRange(location: 3, length: NSMaxRange(selected) - 3),
            NSRange(location: 0, length: source.length),
        ]
        let pasteboard = NSPasteboard.general
        let originalItems = (pasteboard.pasteboardItems ?? []).map { item in
            item.types.compactMap { type in item.data(forType: type).map { (type, $0) } }
        }
        defer {
            pasteboard.clearContents()
            let restored = originalItems.map { values in
                let item = NSPasteboardItem()
                for (type, data) in values { item.setData(data, forType: type) }
                return item
            }
            if !restored.isEmpty { pasteboard.writeObjects(restored) }
        }
        for range in ranges {
            body.setEmbeddedSelection(range)
            body.finishEmbeddedSelectionDrag()
            #expect(window.firstResponder === body.textLabelView)
            let expected = source.markdownCopyText(in: range)
            #expect(body.selectedText == expected)
            pasteboard.clearContents()
            body.textLabelView.copy(nil)
            let copied = try #require(pasteboard.string(forType: .string))
            #expect(copied.utf16.elementsEqual(expected.utf16))
        }
    }

    @Test("Inline math uses its measured descent while block math and files remain on the baseline")
    func preservesNativeAttachmentMetrics() throws {
        let inline = MarkdownRichAttachment(content: .init(id: "inline", kind: .math, source: "x^2", isInline: true),
                                            size: NSSize(width: 32, height: 20), baselineOffset: -6)
        let block = MarkdownRichAttachment(content: .init(id: "block", kind: .math, source: "\\int_0^1x^2dx"),
                                           size: NSSize(width: 100, height: 40))
        let source = NSMutableAttributedString(string: "a")
        source.append(NSAttributedString(string: "\u{FFFC}", attributes: [.attachment: inline, .markdownRichContent: inline]))
        source.append(NSAttributedString(string: "\n"))
        source.append(NSAttributedString(string: "\u{FFFC}", attributes: [.attachment: block, .markdownRichContent: block]))
        let converter = MarkdownAttachments(allowsViews: false)
        _ = converter.convert(source, width: 200)
        let first = try #require(converter.entries.first)
        #expect(first.attachment.size == NSSize(width: 32, height: 20))
        #expect(first.attachment.descent == 6)
        #expect(first.attachment.attributedStringRepresentation().string == "x^2")
        let last = try #require(converter.entries.last)
        #expect(last.attachment.descent == 0)
        #expect(last.attachment.size == NSSize(width: 200, height: 80))
    }

    private func makeSource(_ markdown: String) -> NSAttributedString {
        let source = NSMutableAttributedString(attributedString: MarkdownRenderer().attributedString(from: markdown))
        MarkdownCodeProjection.apply(to: source, collapsedCodeBlocks: [])
        return MarkdownTableProjection.project(source)
    }
}
