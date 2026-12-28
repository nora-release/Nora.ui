import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Native Markdown tables")
struct MarkdownTableTests {
    @Test("aligned columns retain their content and share a native table")
    func rendersAlignedColumns() throws {
        let rendered = try #require(render("""
        | 项目 | 状态 | 数量 |
        | :--- | :---: | ---: |
        | Nora | 可用 | 42 |
        | 下一项 | | |

        正文
        """))
        #expect(rendered.nextIndex == 4)
        #expect(rendered.text.string == "项目\n状态\n数量\nNora\n可用\n42\n下一项\n\n\n")
        let blocks = tableBlocks(in: rendered.text)
        #expect(blocks.count == 9)
        let table = try #require(blocks.first?.table)
        #expect(blocks.allSatisfy { $0.table === table })
        #expect(table.numberOfColumns == 3)
        for (value, alignment) in [("项目", NSTextAlignment.left), ("状态", .center), ("数量", .right)] {
            let range = (rendered.text.string as NSString).range(of: value)
            let style = try #require(rendered.text.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)
            #expect(style.alignment == alignment)
            let font = try #require(rendered.text.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
            #expect(font.fontDescriptor.symbolicTraits.contains(.bold))
        }
        #expect(blocks[0].backgroundColor == MarkdownStyle.tableHeader)
        #expect(blocks[3].backgroundColor == nil)
    }

    @Test("escaped pipes and code spans stay in their cells with Unicode and inline styles")
    func preservesCellContents() throws {
        let source = """
        名称 | 内容
        --- | ---
        **问候 👩🏽‍💻** | 两  个空格和 a\\|b
        `one|two` | ``a`\\|b``
        无配对 ` | [Apple](https://developer.apple.com)
        """
        let rendered = try #require(render(source))
        #expect(rendered.text.string == "名称\n内容\n问候 👩🏽‍💻\n两  个空格和 a|b\none|two\na`|b\n无配对 `\nApple\n")
        #expect(tableBlocks(in: rendered.text).count == 8)
        let codeRange = (rendered.text.string as NSString).range(of: "one|two")
        let codeFont = try #require(rendered.text.attribute(.font, at: codeRange.location, effectiveRange: nil) as? NSFont)
        #expect(codeFont.isFixedPitch)
        let linkRange = (rendered.text.string as NSString).range(of: "Apple")
        let link = rendered.text.attribute(.link, at: linkRange.location, effectiveRange: nil) as? URL
        #expect(link?.absoluteString == "https://developer.apple.com")
        #expect(SkillTag.readableSource(source) == source)
    }

    @Test("ordinary text and incomplete streaming separators remain plain Markdown")
    func rejectsIncompleteTables() {
        for source in [
            "项目 | 状态\n--- | --",
            "项目 | 状态\n--- | :--:",
            "项目 | 状态\n---",
            "项目\n---",
            "项目 | 状态\n--- | ----x",
            "`a|b`\n---",
            "a\\|b\n---",
            "项目 | 状态",
            "# 项目 | 状态\n--- | ---",
            "> 项目 | 状态\n--- | ---",
            "- 项目 | 状态\n--- | ---",
            "1. 项目 | 状态\n--- | ---",
            "    项目 | 状态\n--- | ---",
        ] {
            #expect(render(source) == nil)
            #expect(!MarkdownTable.startsTable(lines: source.components(separatedBy: "\n"), start: 0))
        }
        #expect(render("| 单列 |\n| --- |\n| 内容 |")?.text.string == "单列\n内容\n")
    }

    @Test("GFM rows pad missing cells and truncate extras without ending the table")
    func normalizesRowCellCount() throws {
        let rendered = try #require(render("""
        | A | B | C |
        | --- | --- | --- |
        | Short |
        | One | Two | Three | Extra |
        | Final | Row |
        """))
        #expect(rendered.nextIndex == 5)
        #expect(rendered.text.string == "A\nB\nC\nShort\n\n\nOne\nTwo\nThree\nFinal\nRow\n\n")
        #expect(tableBlocks(in: rendered.text).count == 12)
        let metadata = try #require(rendered.text.attribute(.markdownTable, at: 0, effectiveRange: nil) as? MarkdownTableMetadata)
        #expect(metadata.source.contains("| One | Two | Three | Extra |"))
        #expect(!metadata.nativeContent.string.contains("Extra"))
        #expect(render("| A | B |\n| --- | --- |\n|")?.text.string == "A\nB\n\n\n")
        for following in ["# 下一段 | 内容", "> 引用 | 内容", "- 列表 | 内容", "```swift | example"] {
            #expect(render("A | B\n--- | ---\n\(following)")?.nextIndex == 2)
        }
    }

    @Test("separate tables stay distinct and following prose uses normal paragraphs")
    func separatesTables() throws {
        let lines = ["A | B", "--- | ---", "One | Two", "", "C | D", "--- | ---", "Three | Four", "", "After"]
        let first = try #require(render(lines: lines, start: 0))
        let second = try #require(render(lines: lines, start: 4))
        let firstBlock = try #require(tableBlocks(in: first.text).first)
        let secondBlock = try #require(tableBlocks(in: second.text).first)
        #expect(firstBlock.table !== secondBlock.table)
        let combined = NSMutableAttributedString(attributedString: first.text)
        combined.append(NSAttributedString(string: "\n"))
        combined.append(second.text)
        combined.append(NSAttributedString(string: "\nAfter", attributes: [.font: NSFont.systemFont(ofSize: 15)]))
        let view = makeView(combined, width: 320)
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        manager.ensureLayout(for: container)
        let one = (view.string as NSString).range(of: "One")
        let three = (view.string as NSString).range(of: "Three")
        let firstBounds = manager.boundingRect(forGlyphRange: manager.glyphRange(forCharacterRange: one, actualCharacterRange: nil), in: container)
        let secondBounds = manager.boundingRect(forGlyphRange: manager.glyphRange(forCharacterRange: three, actualCharacterRange: nil), in: container)
        #expect(firstBounds.maxY < secondBounds.minY)
        #expect((combined.attribute(.paragraphStyle, at: combined.length - 1, effectiveRange: nil) as? NSParagraphStyle)?.textBlocks.isEmpty != false)
    }

    @Test("native table cells wrap inside narrow containers and remain selectable")
    func wrapsWithoutOverflow() throws {
        let rendered = try #require(render("""
        | 名称 | 说明 |
        | --- | --- |
        | \(String(repeating: "LongIdentifier", count: 10)) | 换行内容 👩🏽‍💻 \(String(repeating: "中文 两  个空格 ", count: 10)) |
        | 结束 | 保持可以选择 |
        """))
        var heights: [CGFloat] = []
        for width: CGFloat in [320, 640] {
            let view = makeView(rendered.text, width: width)
            let manager = try #require(view.layoutManager)
            let container = try #require(view.textContainer)
            manager.ensureLayout(for: container)
            let glyphs = manager.glyphRange(for: container)
            var lineCount = 0
            manager.enumerateLineFragments(forGlyphRange: glyphs) { _, used, _, _, _ in
                #expect(used.minX >= -0.5)
                #expect(used.maxX <= width + 0.5)
                lineCount += 1
            }
            #expect(lineCount > 6)
            heights.append(manager.usedRect(for: container).height)
            view.setSelectedRange(NSRange(location: 0, length: rendered.text.length))
            #expect(view.selectedText == rendered.text.string)
            #expect(view.accessibilityValue() == rendered.text.string)
        }
        #expect(heights[0] > heights[1])
    }

    @Test("outer table borders fit inside the native text container at different column counts")
    func fitsOuterBorders() throws {
        for columns in [2, 3, 5, 8] {
            let header = (0 ..< columns).map { "Header \($0)" }.joined(separator: " | ")
            let divider = Array(repeating: "---", count: columns).joined(separator: " | ")
            let row = (0 ..< columns).map { "Cell \($0)" }.joined(separator: " | ")
            let rendered = try #require(render(header + "\n" + divider + "\n" + row))
            for width: CGFloat in [160, 232, 320, 640, 1000] {
                let view = makeView(rendered.text, width: width)
                let manager = try #require(view.layoutManager)
                let container = try #require(view.textContainer)
                manager.ensureLayout(for: container)
                let bounds = manager.usedRect(for: container)
                #expect(bounds.minX >= 0)
                #expect(bounds.maxX <= width)
                manager.enumerateLineFragments(forGlyphRange: manager.glyphRange(for: container)) { _, used, _, _, _ in
                    #expect(used.minX >= 0)
                    #expect(used.maxX <= width)
                }
            }
        }
    }

    private func render(_ markdown: String) -> (text: NSAttributedString, nextIndex: Int)? {
        render(lines: markdown.components(separatedBy: "\n"), start: 0)
    }

    private func render(lines: [String], start: Int) -> (text: NSAttributedString, nextIndex: Int)? {
        MarkdownTable.render(lines: lines, start: start, font: .systemFont(ofSize: 15)) { value, font in
            let text = NSMutableAttributedString(attributedString: MarkdownRenderer(typography: .chat(fontSize: font.pointSize)).attributedString(from: value))
            if !font.isFixedPitch, font.fontDescriptor.symbolicTraits.contains(.bold) {
                text.addAttribute(.font, value: font, range: NSRange(location: 0, length: text.length))
            }
            return text
        }
    }

    private func tableBlocks(in text: NSAttributedString) -> [NSTextTableBlock] {
        var blocks: [NSTextTableBlock] = []
        text.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            guard let block = (value as? NSParagraphStyle)?.textBlocks.first as? NSTextTableBlock else { return }
            blocks.append(block)
        }
        return blocks
    }

    private func makeView(_ text: NSAttributedString, width: CGFloat) -> MarkdownSelectableTextView {
        _ = NSApplication.shared
        let view = MarkdownSelectableTextView()
        view.frame = NSRect(x: 0, y: 0, width: width, height: 4000)
        view.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        view.textStorage?.setAttributedString(text)
        return view
    }
}
