import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("User bubble typography")
struct MarkdownUserBubbleSpacingTests {
    @Test("Chinese and English center the extra line height without changing paragraph margins",
          arguments: ["Hello", "你好,你是谁", "哇塞", "你好 👋"])
    func singleLineBaseline(source: String) throws {
        let text = MarkdownRenderer().attributedString(from: source)
        let probe = layout(text, width: 400)
        defer { withExtendedLifetime(probe) {} }
        let manager = probe.manager
        let font = try #require(text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let baseline = manager.location(forGlyphAt: 0).y
        let expected = 4 + (22.4 + font.ascender + font.descender) / 2
        #expect(abs(baseline - expected) < 0.01)
        #expect(abs(manager.usedRect(for: manager.textContainers[0]).height - 30.4) < 0.01)
        let top = baseline - font.ascender
        let bottom = 30.4 - baseline + font.descender
        #expect(abs(top - bottom) < 0.01)
    }

    @Test("wrapped Chinese lines keep equal leading and the original 22.4 point line spacing")
    func wrappedBaseline() throws {
        let text = MarkdownRenderer().attributedString(from: "你好，这是一段需要换行的中文消息，可以验证每一行的文字位置。")
        let probe = layout(text, width: 95)
        defer { withExtendedLifetime(probe) {} }
        let manager = probe.manager
        var baselines: [CGFloat] = []
        manager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: manager.numberOfGlyphs)) { rect, _, _, glyphs, _ in
            baselines.append(rect.minY + manager.location(forGlyphAt: glyphs.location).y)
        }
        #expect(baselines.count > 2)
        let font = try #require(text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let first = try #require(baselines.first)
        #expect(abs(first - 4 - (22.4 + font.ascender + font.descender) / 2) < 0.01)
        for (previous, next) in zip(baselines, baselines.dropFirst()) {
            #expect(abs(next - previous - 22.4) < 0.01)
        }
        #expect(abs(manager.usedRect(for: manager.textContainers[0]).height - CGFloat(baselines.count) * 22.4 - 8) < 0.01)
    }

    @Test("headings, inline code and footnotes retain their parent line font")
    func lineFontMetadata() throws {
        let renderer = MarkdownRenderer()
        let code = renderer.attributedString(from: "`inline code`")
        let codeFont = try #require(code.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let parentFont = try #require(code.attribute(.markdownLineFont, at: 0, effectiveRange: nil) as? NSFont)
        #expect(parentFont.pointSize == 14)
        let probe = layout(code, width: 400)
        defer { withExtendedLifetime(probe) {} }
        let manager = probe.manager
        let ascent = max(parentFont.ascender, codeFont.ascender)
        let descent = min(parentFont.descender, codeFont.descender)
        #expect(abs(manager.location(forGlyphAt: 0).y - 4 - (22.4 + ascent + descent) / 2) < 0.01)

        let heading = renderer.attributedString(from: "# 标题")
        let headingFont = try #require(heading.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let headingLineFont = try #require(heading.attribute(.markdownLineFont, at: 0, effectiveRange: nil) as? NSFont)
        #expect(headingLineFont.pointSize == headingFont.pointSize)
        #expect(NSFontManager.shared.traits(of: headingLineFont).contains(.boldFontMask))
        let headingProbe = layout(heading, width: 400)
        defer { withExtendedLifetime(headingProbe) {} }
        #expect(abs(headingProbe.manager.usedRect(for: headingProbe.manager.textContainers[0]).height - 52.0625) < 0.02)

        let footnote = renderer.attributedString(from: "正文[^note]\n\n[^note]: 中文脚注")
        let noteRange = (footnote.string as NSString).range(of: "中文脚注")
        let noteFont = try #require(footnote.attribute(.markdownLineFont, at: noteRange.location, effectiveRange: nil) as? NSFont)
        #expect(abs(noteFont.pointSize - 14 * 5 / 6) < 0.01)
    }

    @Test("superscript font metrics contribute to the line baseline")
    func superscriptBaseline() throws {
        let text = NSMutableAttributedString(attributedString: MarkdownRenderer().attributedString(from: "正文注"))
        let font = try #require(text.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let superscript = NSFont.monospacedSystemFont(ofSize: 10, weight: .regular)
        text.addAttributes([.font: superscript, .baselineOffset: 4.76], range: NSRange(location: 2, length: 1))
        let probe = layout(text, width: 400)
        defer { withExtendedLifetime(probe) {} }
        let manager = probe.manager
        let expected = 4 + (22.4 + max(font.ascender, superscript.ascender + 4.76) + font.descender) / 2
        #expect(abs(manager.location(forGlyphAt: 0).y - expected) < 0.01)
    }

    private struct Probe {
        let storage: NSTextStorage
        let manager: MarkdownTextLayoutManager
    }

    private func layout(_ text: NSAttributedString, width: CGFloat) -> Probe {
        let storage = NSTextStorage(attributedString: text)
        let manager = MarkdownTextLayoutManager()
        let container = NSTextContainer(containerSize: NSSize(width: width, height: CGFloat.greatestFiniteMagnitude))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        manager.ensureLayout(for: container)
        return Probe(storage: storage, manager: manager)
    }
}
