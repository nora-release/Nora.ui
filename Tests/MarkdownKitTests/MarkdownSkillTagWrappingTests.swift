import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Skill tag wrapping boundaries")
struct MarkdownSkillTagWrappingTests {
    @Test("a skill beginning on a wrapped line reserves room for its icon inside the text container")
    func reservesIconAtWrappedLineStart() throws {
        let tag = try #require(SkillTag(label: "Research", name: "research"))
        for prefix in ["A short introduction ", "前面有一些文字 ", "🙂🙂🙂🙂 "] {
            for width: CGFloat in [60, 80, 100, 120, 160] {
                let rendered = MarkdownRenderer().attributedString(from: prefix + tag.markdown + " more text")
                let manager = MarkdownTextLayoutManager()
                let storage = NSTextStorage(attributedString: rendered)
                let container = NSTextContainer(containerSize: NSSize(width: width, height: 1_000))
                container.lineFragmentPadding = 0
                storage.addLayoutManager(manager)
                manager.addTextContainer(container)
                manager.ensureLayout(for: container)
                let range = (storage.string as NSString).range(of: tag.label)
                let font = try #require(storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
                let iconRange = NSRange(location: range.location - 2, length: 1)
                let iconGlyphs = manager.glyphRange(forCharacterRange: iconRange, actualCharacterRange: nil)
                let iconRect = manager.boundingRect(forGlyphRange: iconGlyphs, in: container)
                let labelGlyph = manager.glyphIndexForCharacter(at: range.location)
                let labelLine = manager.lineFragmentRect(forGlyphAt: labelGlyph, effectiveRange: nil)
                let iconLine = manager.lineFragmentRect(forGlyphAt: iconGlyphs.location, effectiveRange: nil)
                #expect(iconRect.minX >= 0 && iconRect.maxX <= width + 0.001, "Icon frame \(iconRect), width \(width), prefix \(prefix)")
                #expect(iconRect.width >= font.pointSize + 6)
                #expect(iconLine.minY == labelLine.minY, "Icon must stay on label's first line")
                let labelLocation = manager.location(forGlyphAt: labelGlyph)
                #expect(labelLine.minX + labelLocation.x >= iconRect.maxX - 0.001)
                #expect(storage.attribute(.attachment, at: range.location, effectiveRange: nil) == nil)
                #expect(storage.markdownCopyText(in: NSRange(location: 0, length: storage.length)) == prefix + tag.label + " more text")
            }
        }
    }

    @Test("whole-message copying normalizes internal skill metadata and preserves surrounding Markdown and code")
    func wholeMessageCopy() throws {
        let tag = try #require(SkillTag(label: "[研究]*🙂 )", name: "research#1", sourceRepo: "owner/repo)branch"))
        let code = "`" + tag.markdown + "`\n```markdown\n" + tag.markdown + "\n```\n    " + tag.markdown
        let markdown = "**Before** " + tag.markdown + " [web](https://example.com)\n" + code
        #expect(SkillTag.readableSource(markdown) == "**Before** " + tag.label + " [web](https://example.com)\n" + code)
        let malformed = "[label](timeline-skill://invalid?label=value)"
        #expect(SkillTag.readableSource(malformed) == malformed)
        let ordinary = "**bold** [link](https://example.com) `code`\n```swift\nlet value = 1\n```"
        #expect(SkillTag.readableSource(ordinary) == ordinary)
    }

    @Test("metadata containing unmatched parentheses survives Markdown link parsing without entering copy text")
    func preservesParenthesesMetadata() throws {
        for value in ["Research)files", "Research(files", "研究 🐈 )"] {
            let tag = try #require(SkillTag(label: value, name: value, sourceRepo: "owner/repo)branch"))
            let parsed = try #require(MarkdownInlineParser.parse(tag.markdown))
            let url = try #require(parsed.runs.first?.link)
            #expect(SkillTag(url: url) == tag)
            let rendered = MarkdownRenderer().attributedString(from: tag.markdown)
            #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == tag.label)
            #expect(rendered.attribute(.link, at: 0, effectiveRange: nil) == nil)
            #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == tag.label)
        }
    }
}
