import AppKit
import Testing
@testable import MarkdownKit

@Suite("Native CJK inline Markdown")
struct MarkdownInlineParserTests {
    @Test("CJK punctuation and neighbouring CJK text allow strong emphasis", arguments: [
        "前**「强调」**后", "前**（强调）**后", "前**(强调)**后", "前**\"强调\"**后",
        "前**强调。**后", "a**「强调」**b", "ᅡ**(强调)**ᅡ", "ｶ**(强调)**ｶ",
    ])
    func cjkStrong(source: String) throws {
        let parsed = try #require(MarkdownInlineParser.parse(source))
        #expect(!String(parsed.characters).contains("**"))
        let emphasized = try #require(parsed.range(of: "强调"))
        #expect(parsed[emphasized].runs.allSatisfy { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
    }

    @Test("CJK strong and italic nests retain the corresponding native intents")
    func nestedEmphasis() throws {
        for source in ["前**「外 *内*」**后", "前*「外 **内**」*后", "前***「外 内」***后"] {
            let parsed = try #require(MarkdownInlineParser.parse(source))
            #expect(String(parsed.characters) == "前「外 内」后")
            let outside = try #require(parsed.range(of: "外"))
            let inside = try #require(parsed.range(of: "内"))
            let outsideIntent = try #require(parsed[outside].runs.first?.inlinePresentationIntent)
            let insideIntent = try #require(parsed[inside].runs.first?.inlinePresentationIntent)
            #expect(insideIntent.contains([.stronglyEmphasized, .emphasized]))
            if source.contains("***") {
                #expect(outsideIntent.contains([.stronglyEmphasized, .emphasized]))
            } else if source.hasPrefix("前**") {
                #expect(outsideIntent == .stronglyEmphasized)
            } else {
                #expect(outsideIntent == .emphasized)
            }
        }
    }

    @Test("ordinary text, escaped markers, code and non-CJK boundaries keep Foundation behaviour", arguments: [
        "普通 **中文** and *English* ~~removed~~\n  whitespace 👩🏽‍💻",
        "a**(English)**b", "a*(English)*b", "前__「强调」__后", "a*_* *x_*a",
        #"前\*\*「原样」\*\*后"#,
        "前`**「code」**`后", "前``**(code)**``后", "前**「未完成",
        "&#xE000; 本来的\u{E000}与\u{200B}必须保留", "🙂**(English)**🙂",
        "***x *y* z***", "***x **y** z***",
    ])
    func preservesFoundation(source: String) throws {
        let expected = try AttributedString(markdown: source, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
        let actual = try #require(MarkdownInlineParser.parse(source))
        #expect(actual == expected)
    }

    @Test("an escaped first asterisk stays literal while the remaining run can emphasize CJK")
    func partiallyEscapedRun() throws {
        let parsed = try #require(MarkdownInlineParser.parse(#"前\***「强调」***后"#))
        #expect(String(parsed.characters) == "前*「强调」*后")
        let range = try #require(parsed.range(of: "「强调」"))
        #expect(parsed[range].runs.allSatisfy { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
    }

    @Test("links retain URL, label strong and italic, code and enclosing intent")
    func formattedLinks() throws {
        let url = "https://nora.ai/path?q=**中文**"
        let source = "before **[**Hello** *world* `**code**`](<\(url)>)** after"
        let parsed = try #require(MarkdownInlineParser.parse(source))
        #expect(String(parsed.characters) == "before Hello world **code** after")
        for word in ["Hello", "world", "**code**"] {
            let range = try #require(parsed.range(of: word))
            #expect(parsed[range].runs.allSatisfy { $0.link?.absoluteString == URL(string: url)?.absoluteString })
            #expect(parsed[range].runs.allSatisfy { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
        }
        let italic = try #require(parsed.range(of: "world"))
        #expect(parsed[italic].runs.allSatisfy { $0.inlinePresentationIntent?.contains(.emphasized) == true })
        let code = try #require(parsed.range(of: "**code**"))
        #expect(parsed[code].runs.allSatisfy { $0.inlinePresentationIntent?.contains(.code) == true })
        for word in ["before", "after"] {
            let range = try #require(parsed.range(of: word))
            #expect(parsed[range].runs.allSatisfy { $0.link == nil && $0.inlinePresentationIntent == nil })
        }
    }

    @Test("CJK link labels and surrounding emphasis keep their URL and exact visible Unicode")
    func cjkLinks() throws {
        let source = "前**[「说明」 *内*](https://nora.ai)**后 [前**「强调」**后](https://nora.ai/path?q=**x**)"
        let parsed = try #require(MarkdownInlineParser.parse(source))
        #expect(String(parsed.characters) == "前「说明」 内后 前「强调」后")
        let label = try #require(parsed.range(of: "「说明」"))
        #expect(parsed[label].runs.allSatisfy { $0.link?.absoluteString == "https://nora.ai" && $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
        let inner = try #require(parsed.range(of: "内"))
        #expect(parsed[inner].runs.allSatisfy { $0.inlinePresentationIntent?.contains([.stronglyEmphasized, .emphasized]) == true })
        let emphasized = try #require(parsed.range(of: "「强调」"))
        #expect(parsed[emphasized].runs.allSatisfy { $0.link?.absoluteString == "https://nora.ai/path?q=**x**" && $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true })
    }

    @Test("URLs, title text, autolinks, HTML attributes and link-label code are not rewritten", arguments: [
        #"[plain](https://nora.ai/前**(url)**后 "前**(title)**后")"#,
        "<https://nora.ai/前**(url)**后>", "https://nora.ai/前**(url)**后",
        #"<span title="前**(attribute)**后">plain</span>"#,
        "[`前**(code)**后`](https://nora.ai)", #"[plain](<https://nora.ai/path?q=**「x」**> "title (unbalanced")"#,
    ])
    func protectsLiteralRanges(source: String) throws {
        let expected = try AttributedString(markdown: source, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
        let actual = try #require(MarkdownInlineParser.parse(source))
        #expect(String(actual.characters) == String(expected.characters))
        #expect(actual.runs.compactMap(\.link) == expected.runs.compactMap(\.link))
    }

    @Test("temporary markers leave original Unicode, emoji, variation selectors and whitespace intact")
    func preservesUnicode() throws {
        let source = "\u{E000}👩🏽‍💻前**「𠮷\u{E0100}强调」**后\u{200B}  \nnext"
        let parsed = try #require(MarkdownInlineParser.parse(source))
        #expect(String(parsed.characters) == "\u{E000}👩🏽‍💻前「𠮷\u{E0100}强调」后\u{200B}  \nnext")
        #expect(parsed.runs.allSatisfy { $0.markdownSourcePosition == nil })
    }

    @MainActor
    @Test("native selected Unicode has no parser markers and linked emphasis keeps the native font")
    func nativeSelection() throws {
        let source = "👩🏽‍💻前**「𠮷\u{E0100}强调」**后 [**说明** *斜体*](https://nora.ai)"
        let rendered = MarkdownRenderer().attributedString(from: source)
        let textView = MarkdownSelectableTextView()
        textView.frame = NSRect(x: 0, y: 0, width: 320, height: 100)
        textView.textStorage?.setAttributedString(rendered)
        #expect(textView.string == "👩🏽‍💻前「𠮷\u{E0100}强调」后 说明 斜体")
        let selected = "「𠮷\u{E0100}强调」"
        textView.setSelectedRange((textView.string as NSString).range(of: selected))
        #expect(textView.selectedText == selected)
        for label in ["强调", "说明"] {
            let range = (rendered.string as NSString).range(of: label)
            let font = try #require(rendered.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
            #expect(NSFontManager.shared.traits(of: font).contains(.boldFontMask))
        }
        let italic = (rendered.string as NSString).range(of: "斜体")
        let font = try #require(rendered.attribute(.font, at: italic.location, effectiveRange: nil) as? NSFont)
        #expect(NSFontManager.shared.traits(of: font).contains(.italicFontMask)
                || ((rendered.attribute(.obliqueness, at: italic.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0) > 0)
        #expect((rendered.attribute(.link, at: italic.location, effectiveRange: nil) as? URL)?.absoluteString == "https://nora.ai")
    }
}
