import AppKit
import CoreText
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Markdown font fallbacks")
struct MarkdownFontFallbackTests {
    @Test("Chinese advances match the loaded LobeHub app while Latin punctuation keeps the system face")
    func matchesLoadedAppChineseWidths() throws {
        let renderer = MarkdownRenderer()
        let question = renderer.attributedString(from: "你好,你是谁")
        #expect(abs(width(of: question) - 75.6875) < 0.006)
        #expect(abs(width(of: renderer.attributedString(from: "哇塞")) - 28.5625) < 0.006)
        #expect(abs(width(of: renderer.attributedString(from: "Hi! How can I help you today?")) - 198.46875) < 0.006)
        let chinese = try font(in: question, for: "你好")
        let comma = try font(in: question, for: ",")
        #expect(chinese.fontName == "PingFangSC-Regular")
        #expect(chinese.pointSize == 14)
        #expect(comma.fontName == MarkdownFont.body(ofSize: 14).fontName)
    }

    @Test("Chinese emphasis retains semibold and a visible italic slant without changing Latin italics")
    func preservesEmphasis() throws {
        let text = MarkdownRenderer().attributedString(from: "普通 **强调** *斜体* ***粗斜体*** *Latin* 结尾")
        #expect(try font(in: text, for: "普通").fontName == "PingFangSC-Regular")
        #expect(try font(in: text, for: "强调").fontName == "PingFangSC-Semibold")
        #expect(try font(in: text, for: "粗斜体").fontName == "PingFangSC-Semibold")
        for label in ["斜体", "粗斜体"] {
            let range = (text.string as NSString).range(of: label)
            #expect((text.attribute(.obliqueness, at: range.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0 > 0)
        }
        let latin = try font(in: text, for: "Latin")
        #expect(NSFontManager.shared.traits(of: latin).contains(.italicFontMask))
        for label in ["普通", "强调", "结尾"] {
            let range = (text.string as NSString).range(of: label)
            #expect(text.attribute(.obliqueness, at: range.location, effectiveRange: nil) == nil)
        }
    }

    @Test("Unicode, emoji, and selected copy text survive fallback replacement")
    func preservesUnicodeAndCopiedText() throws {
        let source = "你好 👋 Café 𠮷"
        let rendered = MarkdownRenderer().attributedString(from: source)
        #expect(rendered.string == source)
        #expect(rendered.markdownCopyText(in: NSRange(location: 0, length: rendered.length)) == source)
        let view = MarkdownSelectableTextView()
        view.textStorage?.setAttributedString(rendered)
        let selected = "👋 Café 𠮷"
        view.setSelectedRange((source as NSString).range(of: selected))
        #expect(view.selectedText == selected)
        let line = CTLineCreateWithAttributedString(rendered as CFAttributedString)
        var fontNames: Set<String> = []
        for run in CTLineGetGlyphRuns(line) as! [CTRun] {
            let attributes = CTRunGetAttributes(run) as NSDictionary
            let font = try #require(attributes[kCTFontAttributeName]) as! CTFont
            fontNames.insert(CTFontCopyPostScriptName(font) as String)
            var glyphs = [CGGlyph](repeating: 0, count: CTRunGetGlyphCount(run))
            glyphs.withUnsafeMutableBufferPointer { buffer in
                if let base = buffer.baseAddress { CTRunGetGlyphs(run, CFRange(location: 0, length: 0), base) }
            }
            #expect(glyphs.allSatisfy { $0 != 0 })
        }
        #expect(fontNames.contains("PingFangSC-Regular"))
        #expect(fontNames.contains { $0.localizedCaseInsensitiveContains("emoji") })
    }

    @Test("inline code, fenced code, and attachments keep their existing font attributes")
    func leavesCodeAndAttachmentsAlone() throws {
        let code = MarkdownRenderer().attributedString(from: "`你好`\n\n```swift\nlet text = \"你好\"\n```")
        code.enumerateAttributes(in: NSRange(location: 0, length: code.length)) { attributes, _, _ in
            guard attributes[.markdownInlineCode] != nil || attributes[.markdownCodeBlock] != nil else { return }
            #expect((attributes[.font] as? NSFont)?.isFixedPitch == true)
        }
        for key in [NSAttributedString.Key.markdownInlineCode, .markdownCodeBlock, .markdownCodeBody, .attachment] {
            let source = NSMutableAttributedString(string: "你好", attributes: [.font: MarkdownFont.body(ofSize: 14), key: true])
            let original = NSAttributedString(attributedString: source)
            MarkdownFont.applyMarkdownFallbacks(to: source)
            #expect(source.isEqual(to: original))
        }
    }

    @Test("footnote fallbacks use the reduced logical size and preserve their copied body")
    func followsReducedFootnoteSize() throws {
        let text = MarkdownRenderer().attributedString(from: "正文[^n]\n\n[^n]: 中文与 English.")
        let footer = try font(in: text, for: "中文与")
        #expect(footer.fontName == "PingFangSC-Regular")
        #expect(abs(footer.pointSize - 14 * 5 / 6) < 0.001)
        let range = (text.string as NSString).range(of: "中文与 English.")
        #expect(text.markdownCopyText(in: range) == "中文与 English.")
        let lineFont = try #require(text.attribute(.markdownLineFont, at: range.location, effectiveRange: nil) as? NSFont)
        #expect(abs(lineFont.pointSize - footer.pointSize) < 0.001)
    }

    private func width(of text: NSAttributedString) -> CGFloat {
        CGFloat(CTLineGetTypographicBounds(CTLineCreateWithAttributedString(text as CFAttributedString), nil, nil, nil))
    }

    private func font(in text: NSAttributedString, for substring: String) throws -> NSFont {
        let range = (text.string as NSString).range(of: substring)
        try #require(range.location != NSNotFound)
        return try #require(text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
    }
}
