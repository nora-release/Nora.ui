import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Native skill tags")
struct MarkdownSkillTagTests {
    @Test("actual use-skill payload becomes a named native tag with source metadata")
    func displaysPersistedPayload() throws {
        let source = #"<use-skill display-name="Research &quot;Files&quot;" source-repo="team/research">file-research</use-skill>整理文件"#
        let blocks = RichContent.parse(source: source, idPrefix: "user")
        guard case let .markdown(markdown)? = blocks.first else { Issue.record("Missing native skill text"); return }
        #expect(blocks.count == 1)
        let rendered = MarkdownRenderer().attributedString(from: markdown)
        #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == "Research \"Files\" 整理文件")
        let range = (rendered.string as NSString).range(of: "Research \"Files\"")
        #expect(rendered.attribute(.toolTip, at: range.location, effectiveRange: nil) as? String == "Research \"Files\"\nfile-research\nteam/research")
        #expect(rendered.attribute(.link, at: range.location, effectiveRange: nil) == nil)
        #expect(rendered.attribute(.markdownSkillTag, at: range.location, effectiveRange: nil) != nil)
        #expect(rendered.attribute(.attachment, at: range.location, effectiveRange: nil) == nil)
        #expect(!rendered.string.contains("use-skill"))
        #expect(!rendered.string.contains("timeline-skill"))
    }

    @Test("skill label syntax is literal, Unicode is selectable, and code examples remain code")
    func protectsTextAndCode() throws {
        let label = "[研究]*🙂 e\u{0301}"
        let source = "Before <skill name='research' label='\(label)' /> after"
        guard case let .markdown(markdown)? = RichContent.parse(source: source, idPrefix: "tag").first else { Issue.record("Missing skill"); return }
        let rendered = MarkdownRenderer().attributedString(from: markdown)
        #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == "Before \(label) after")
        let textView = MarkdownSelectableTextView()
        textView.textStorage?.setAttributedString(rendered)
        let range = (rendered.string as NSString).range(of: label)
        textView.setSelectedRange(range)
        #expect(textView.selectedText == label)
        let literal = "`<use-skill display-name='Demo'>demo</use-skill>`\n```html\n<skill name='research'/>\n```"
        #expect(RichContent.parse(source: literal, idPrefix: "code") == [.markdown(literal)])
    }

    @Test("icons reserve real space without changing copy text and spacing remains idempotent")
    func reservesIconSpace() throws {
        let tag = try #require(SkillTag(label: "Research", name: "research"))
        for prefix in ["", "你好🙂 "] {
            let rendered = MarkdownRenderer().attributedString(from: prefix + tag.markdown + " 内容")
            #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == prefix + "Research 内容")
            let range = (rendered.string as NSString).range(of: "Research")
            let manager = MarkdownTextLayoutManager()
            let container = NSTextContainer(containerSize: NSSize(width: 320, height: 500))
            container.lineFragmentPadding = 0
            let storage = NSTextStorage(attributedString: rendered)
            storage.addLayoutManager(manager)
            manager.addTextContainer(container)
            manager.ensureLayout(for: container)
            let glyph = manager.glyphIndexForCharacter(at: range.location)
            let position = manager.location(forGlyphAt: glyph)
            let line = manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
            #expect(line.minX + position.x >= 20)
            let before = NSAttributedString(attributedString: storage)
            MarkdownSkillTagLayout.apply(to: storage)
            #expect(before.isEqual(to: storage))
            #expect(storage.markdownCopyText(in: NSRange(location: 0, length: storage.length)) == prefix + "Research 内容")
        }
    }

    @Test("internal skill metadata round-trips unusual paths without external navigation")
    func roundTripsMetadata() throws {
        let tag = try #require(SkillTag(label: "研究 [A]/B", name: "research#1", sourceRepo: "owner/repo?branch=main&view=skills"))
        let parsed = try #require(MarkdownInlineParser.parse(tag.markdown))
        let url = try #require(parsed.runs.first?.link)
        #expect(SkillTag(url: url) == tag)
        #expect(SkillTag(url: URL(string: "https://example.com")!) == nil)
        #expect(SkillTag(label: "   ", name: "empty") == nil)
    }

    @Test("Copy and the responder Copy action omit skill icon attachments and joiners")
    func copiesSkillSelection() throws {
        _ = NSApplication.shared
        let tag = try #require(SkillTag(label: "[研究]*🙂", name: "research", sourceRepo: "team/research"))
        let rendered = MarkdownRenderer().attributedString(from: "Before " + tag.markdown + " **after**")
        let view = MarkdownSelectableTextView()
        view.textStorage?.setAttributedString(rendered)
        view.setSelectedRange(NSRange(location: 0, length: rendered.length))
        var copied: [String] = []
        view.onCopyCode = { copied.append($0) }

        view.copy(nil)
        #expect(NSApp.sendAction(#selector(NSText.copy(_:)), to: view, from: nil))
        #expect(copied == ["Before [研究]*🙂 after", "Before [研究]*🙂 after"])
        #expect(!copied.contains { $0.contains("\u{FFFC}") || $0.contains("\u{2060}") || $0.contains("timeline-skill://") })
    }

    @Test("ordinary Markdown selections retain AppKit rich-text copying")
    func copiesOrdinaryMarkdown() throws {
        _ = NSApplication.shared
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
        let rendered = MarkdownRenderer().attributedString(from: "Before **bold** after")
        let view = MarkdownSelectableTextView()
        view.textStorage?.setAttributedString(rendered)
        view.setSelectedRange(NSRange(location: 0, length: rendered.length))
        var normalizedCopyRequested = false
        view.onCopyCode = { _ in normalizedCopyRequested = true }

        view.copy(nil)
        #expect(!normalizedCopyRequested)
        #expect(pasteboard.string(forType: .string) == "Before bold after")
        #expect(pasteboard.data(forType: .rtf) != nil)
    }
}
