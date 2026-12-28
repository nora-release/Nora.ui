import AppKit
import Testing
import ThemeKit
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown rendering")
struct MarkdownRendererTests {
    @Test("Unicode, paragraph breaks, and plain whitespace survive rendering")
    func unicodeAndWhitespace() {
        let markdown = "你好 👩🏽‍💻，世界\n第一段的第二行\n\n第二段  保留空格\n"
        #expect(MarkdownRenderer().attributedString(from: markdown).string == markdown)
        #expect(MarkdownRenderer().attributedString(from: "").length == 0)
    }

    @Test("inline styles and clickable links have native attributes")
    func inlineStyles() throws {
        let rendered = MarkdownRenderer().attributedString(
            from: "**粗体** *斜体* `let x = 1` [Apple](https://developer.apple.com)"
        )
        #expect(rendered.string == "粗体 斜体 let x = 1 Apple")
        let bold = try #require(rendered.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        #expect(NSFontManager.shared.traits(of: bold).contains(.boldFontMask))

        let italicRange = (rendered.string as NSString).range(of: "斜体")
        let italic = try #require(rendered.attribute(.font, at: italicRange.location, effectiveRange: nil) as? NSFont)
        #expect(NSFontManager.shared.traits(of: italic).contains(.italicFontMask)
                || ((rendered.attribute(.obliqueness, at: italicRange.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0) > 0)

        let codeRange = (rendered.string as NSString).range(of: "let x = 1")
        let code = try #require(rendered.attribute(.font, at: codeRange.location, effectiveRange: nil) as? NSFont)
        #expect(code.isFixedPitch)

        let linkRange = (rendered.string as NSString).range(of: "Apple")
        let link = rendered.attribute(.link, at: linkRange.location, effectiveRange: nil) as? URL
        #expect(link?.absoluteString == "https://developer.apple.com")
    }

    @Test("Chinese emphasis uses semibold without carrying weight or italics into plain text")
    func emphasisRestoresPlainFont() throws {
        let text = MarkdownRenderer().attributedString(from: "普通正文 **中文强调** 后续普通 *斜体* ***粗斜体*** 普通结尾")
        #expect(text.string == "普通正文 中文强调 后续普通 斜体 粗斜体 普通结尾")
        let regularWeight = try fontWeight(.systemFont(ofSize: 14))
        let semiboldWeight = try fontWeight(.systemFont(ofSize: 14, weight: .semibold))
        for plain in ["普通正文", "后续普通", "普通结尾"] {
            let font = try font(in: text, for: plain)
            #expect(abs(try fontWeight(font) - regularWeight) < 0.000001)
            #expect(!NSFontManager.shared.traits(of: font).contains(.italicFontMask))
            let range = (text.string as NSString).range(of: plain)
            #expect(text.attribute(.obliqueness, at: range.location, effectiveRange: nil) == nil)
        }
        #expect(abs(try fontWeight(font(in: text, for: "中文强调")) - semiboldWeight) < 0.000001)
        let italic = try font(in: text, for: "斜体")
        #expect(abs(try fontWeight(italic) - regularWeight) < 0.000001)
        let italicRange = (text.string as NSString).range(of: "斜体")
        #expect(NSFontManager.shared.traits(of: italic).contains(.italicFontMask)
                || ((text.attribute(.obliqueness, at: italicRange.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0) > 0)
        let strongItalic = try font(in: text, for: "粗斜体")
        #expect(abs(try fontWeight(strongItalic) - semiboldWeight) < 0.000001)
        let strongItalicRange = (text.string as NSString).range(of: "粗斜体")
        #expect(NSFontManager.shared.traits(of: strongItalic).contains(.italicFontMask)
                || ((text.attribute(.obliqueness, at: strongItalicRange.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0) > 0)
    }

    @Test("every face keeps its proportion to the standard size, in a renderer already in use too", arguments: [10.0, 16, 20])
    func chosenTextSize(size: Double) throws {
        let source = """
        # Title

        plain **bold** `code` x<sub>low</sub>[^1]

        1. item

        | Head | B |
        |---|---|
        | cell | **thick** |

        ```
        fenced
        ```

        [^1]: footnote
        """
        let words = ["Title", "plain", "bold", "code", "low", "item", "Head", "cell", "thick", "fenced", "footnote"]
        func pointSizes(_ renderer: MarkdownRenderer) throws -> [CGFloat] {
            let text = renderer.attributedString(from: source)
            return try words.map { word in
                let range = (text.string as NSString).range(of: word)
                return try #require(text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont, "\(word)").pointSize
            }
        }
        let renderer = MarkdownRenderer()
        let standard = try pointSizes(renderer)
        ThemeTypography.shared.select(.init(size: size))
        defer { ThemeTypography.shared.select(.init()) }
        for scaled in try [pointSizes(renderer), pointSizes(MarkdownRenderer())] {
            for (word, sizes) in zip(words, zip(standard, scaled)) {
                #expect(abs(sizes.1 - sizes.0 * ThemeTypography.shared.choice.scale) < 0.01, "\(word)")
            }
        }
    }

    @Test("inline code scales and inherits heading weight while later body code stays regular")
    func headingInlineCode() throws {
        let text = MarkdownRenderer().attributedString(from: "# 标题 `headingCode`\n\n正文 `bodyCode`")
        #expect(text.string == "标题 headingCode\n\n正文 bodyCode")
        let heading = try font(in: text, for: "标题")
        let headingCode = try font(in: text, for: "headingCode")
        #expect(headingCode.isFixedPitch)
        #expect(abs(headingCode.xHeight - heading.pointSize * 0.875 * 0.5263671875) < 0.02)
        #expect(NSFontManager.shared.traits(of: headingCode).contains(.boldFontMask))
        let body = try font(in: text, for: "正文")
        let bodyCode = try font(in: text, for: "bodyCode")
        #expect(bodyCode.isFixedPitch)
        #expect(abs(bodyCode.xHeight - body.pointSize * 0.875 * 0.5263671875) < 0.02)
        #expect(!NSFontManager.shared.traits(of: bodyCode).contains(.boldFontMask))
        #expect(bodyCode.familyName == headingCode.familyName)
        #expect(body.pointSize == 14)
        #expect(try fontWeight(body) == fontWeight(.systemFont(ofSize: 14)))
    }

    @Test("paragraph letter spacing is inherited by inline code and does not leak into headings, tables, or tight lists")
    func paragraphLetterSpacing() throws {
        let renderer = MarkdownRenderer()
        let text = renderer.attributedString(from: "# Heading `headingCode`\n\nParagraph `bodyCode` end\n\n- tight `listCode`\n\n| Cell | Code |\n| --- | --- |\n| body | `cellCode` |")
        for substring in ["Heading", "headingCode", "tight", "listCode", "Cell", "cellCode"] {
            let range = (text.string as NSString).range(of: substring)
            try #require(range.location != NSNotFound)
            #expect((text.attribute(.kern, at: range.location, effectiveRange: nil) as? NSNumber)?.doubleValue == 0)
        }
        for substring in ["Paragraph", "bodyCode"] {
            let range = (text.string as NSString).range(of: substring)
            #expect(abs(((text.attribute(.kern, at: range.location, effectiveRange: nil) as? NSNumber)?.doubleValue ?? 0) - 0.28) < 0.001)
        }
    }

    @Test("fenced code retains tabs, indentation, blank lines, and Markdown literals")
    func fencedCode() throws {
        let markdown = "```swift\n  let greeting = \"你好\"\n\tprint(greeting)\n\n**not bold**\n```"
        let rendered = MarkdownRenderer().attributedString(from: markdown)
        #expect(rendered.string == "  let greeting = \"你好\"\n\tprint(greeting)\n\n**not bold**\n")
        let font = try #require(rendered.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        #expect(font.isFixedPitch)
    }

    @Test("unfinished fences display streaming code without losing its last line")
    func unfinishedCode() {
        let markdown = "开始\n\n~~~python\n    print(\"🐈\")\nlast"
        #expect(MarkdownRenderer().attributedString(from: markdown).string == "开始\n\n    print(\"🐈\")\nlast")
    }

    @Test("code language headers preserve fenced source and ignore extra fence information")
    func fencedLanguageAndSource() throws {
        let source = "\tlet greeting = \"你好 👩🏽‍💻\"\n\nprint(greeting)\n"
        let rendered = MarkdownRenderer().attributedString(from: "```swift title=example.swift\n" + source + "```")
        let code = try #require(rendered.attribute(.markdownCodeBlock, at: 0, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(code.language == "swift")
        #expect(code.source == source)
        #expect(rendered.string == source)
        #expect(rendered.attribute(.backgroundColor, at: 0, effectiveRange: nil) == nil)
    }

    @Test("indented and unlabelled code retain copyable source")
    func unlabelledCode() throws {
        let renderer = MarkdownRenderer()
        for (markdown, source) in [
            ("```\n\tkeep indentation\n\n```", "\tkeep indentation\n\n"),
            ("    first\n        second\n\n    third", "first\n    second\n\nthird"),
        ] {
            let rendered = renderer.attributedString(from: markdown)
            let code = try #require(rendered.attribute(.markdownCodeBlock, at: 0, effectiveRange: nil) as? MarkdownCodeBlock)
            #expect(code.language == nil)
            #expect(code.source == source)
            #expect(rendered.string == source)
        }
        let emptyCode = renderer.attributedString(from: "```swift\n```")
        #expect(emptyCode.string == "\n")
        let emptyBlock = try #require(emptyCode.attribute(.markdownCodeBlock, at: 0, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(emptyBlock.source.isEmpty)
    }

    @Test("headings and lists retain content and receive native layout")
    func blockStyles() throws {
        let rendered = MarkdownRenderer().attributedString(from: "# 标题\n\n- 第一项\n2. 第二项\n\n正文")
        #expect(rendered.string == "标题\n\n•\t第一项\n2.\t第二项\n\n正文")
        let heading = try #require(rendered.attribute(.font, at: 0, effectiveRange: nil) as? NSFont)
        let bodyRange = (rendered.string as NSString).range(of: "正文")
        let body = try #require(rendered.attribute(.font, at: bodyRange.location, effectiveRange: nil) as? NSFont)
        #expect(heading.pointSize > body.pointSize)
        let listRange = (rendered.string as NSString).range(of: "第一项")
        let style = try #require(rendered.attribute(.paragraphStyle, at: listRange.location, effectiveRange: nil) as? NSParagraphStyle)
        #expect(style.headIndent > style.firstLineHeadIndent)
    }

    @Test("tables remain readable and code fence length prevents early closing")
    func tablesAndLongFences() throws {
        let table = "| 名称 | 数值 |\n| --- | --- |\n| Nora | 1 |"
        let rendered = MarkdownRenderer().attributedString(from: table)
        #expect(rendered.string == "名称\n数值\nNora\n1\n")
        let style = try #require(rendered.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        #expect(style.textBlocks.first is NSTextTableBlock)
        let code = "````\n```\n[link](https://example.com)\n````"
        #expect(MarkdownRenderer().attributedString(from: code).string == "```\n[link](https://example.com)\n")
        let indentedFence = "```\n    ```\nstill code\n```"
        #expect(MarkdownRenderer().attributedString(from: indentedFence).string == "    ```\nstill code\n")
    }

    @Test("tables following prose are recognized without splitting ordinary pipe-containing paragraphs")
    func tableParagraphBoundaries() throws {
        let renderer = MarkdownRenderer()
        let prose = "正文第一行\n第二行 a | b\n第三行"
        let renderedProse = renderer.attributedString(from: prose)
        #expect(renderedProse.string == prose)
        let style = try #require(renderedProse.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        #expect(style.paragraphSpacing == 0)

        let table = renderer.attributedString(from: "正文\nA | B\n--- | ---\nOne | Two\n\n后续文字")
        #expect(table.string == "正文\nA\nB\nOne\nTwo\n\n后续文字")
        let after = (table.string as NSString).range(of: "后续文字")
        let afterStyle = try #require(table.attribute(.paragraphStyle, at: after.location, effectiveRange: nil) as? NSParagraphStyle)
        #expect(afterStyle.textBlocks.isEmpty)
    }

    private func font(in text: NSAttributedString, for substring: String) throws -> NSFont {
        let range = (text.string as NSString).range(of: substring)
        try #require(range.location != NSNotFound)
        return try #require(text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
    }

    private func fontWeight(_ font: NSFont) throws -> CGFloat {
        let traits = try #require(font.fontDescriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any])
        return (traits[.weight] as? NSNumber).map { CGFloat($0.doubleValue) } ?? NSFont.Weight.regular.rawValue
    }
}
