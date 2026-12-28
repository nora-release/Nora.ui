import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Scrollable native Markdown tables")
struct MarkdownTableViewportTests {
    @Test("source-normal kerning keeps the table's exact natural width and preserves code, links, and copy")
    func matchesSourceKerningAndNaturalWidth() throws {
        _ = NSApplication.shared
        let description = "A longer description for natural columns"
        let source = "| Name | Description |\n| --- | --- |\n| Nora | " + description + " |\n| [AV](https://example.com) | text `AV` |"
        let rendered = MarkdownRenderer().attributedString(from: source)
        let body = MarkdownTableProjection.project(rendered)
        let embedded = try #require(body.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let characters = (embedded.content.string as NSString).range(of: description)
        #expect(embedded.content.attribute(.kern, at: characters.location, effectiveRange: nil) == nil)
        let link = (embedded.content.string as NSString).range(of: "AV")
        #expect(embedded.content.attribute(.link, at: link.location, effectiveRange: nil) as? URL == URL(string: "https://example.com"))
        var codeRanges: [NSRange] = []
        rendered.enumerateAttribute(.markdownInlineCode, in: NSRange(location: 0, length: rendered.length)) { value, range, _ in
            if value != nil { codeRanges.append(range) }
        }
        let code = try #require(codeRanges.first)
        #expect(embedded.content.attribute(.kern, at: code.location, effectiveRange: nil) as? NSNumber == rendered.attribute(.kern, at: code.location, effectiveRange: nil) as? NSNumber)
        #expect(embedded.content.attribute(.kern, at: NSMaxRange(code) - 1, effectiveRange: nil) as? NSNumber == rendered.attribute(.kern, at: NSMaxRange(code) - 1, effectiveRange: nil) as? NSNumber)
        for width: CGFloat in [423, 822] {
            let size = embedded.measurement(viewportWidth: width)
            #expect(abs(size.width - 406.6328125) < 0.01)
            let columns = embedded.columnWidths(viewportWidth: width)
            #expect(columns[0] == 120)
            #expect(abs(columns[1] - 286.6328125) < 0.01)
            let viewport = MarkdownTableViewport(frame: NSRect(origin: .zero, size: size))
            viewport.configure(table: embedded)
            viewport.layoutSubtreeIfNeeded()
            let manager = try #require(viewport.textView.layoutManager)
            let first = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: characters.location), effectiveRange: nil)
            let last = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: NSMaxRange(characters) - 1), effectiveRange: nil)
            #expect(first.minY == last.minY)
            viewport.textView.setSelectedRange(characters)
            let pasteboard = NSPasteboard.withUniqueName()
            defer { pasteboard.releaseGlobally() }
            let type = NSPasteboard.PasteboardType("NSStringPboardType")
            pasteboard.declareTypes([type], owner: nil)
            #expect(viewport.textView.writeSelection(to: pasteboard, type: type))
            #expect(pasteboard.string(forType: type) == description)
            #expect(viewport.textView.string == embedded.content.string)
        }
    }

    @Test("a naturally sized cell keeps its final glyph on the same physical line")
    func retainsFractionalNaturalContentWidth() throws {
        let description = "A longer description for natural columns"
        let markdown = "| Name | Description |\n| --- | --- |\n| Item | " + description + " |"
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: markdown))
        let table = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let size = table.measurement(viewportWidth: 1000)
        let viewport = MarkdownTableViewport(frame: NSRect(origin: .zero, size: size))
        viewport.configure(table: table)
        viewport.layoutSubtreeIfNeeded()
        let manager = try #require(viewport.textView.layoutManager)
        let characters = (viewport.textView.string as NSString).range(of: description)
        let first = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: characters.location), effectiveRange: nil)
        let last = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: NSMaxRange(characters) - 1), effectiveRange: nil)
        #expect(first.minY == last.minY)
        #expect(abs(size.height - 2 * 43.4) < 0.02)
        #expect(viewport.textView.string.contains(description))
    }

    @Test("short tables fit their content in wide messages and retain native selection when narrowed")
    func fitsShortTablesWithoutLosingSelection() throws {
        _ = NSApplication.shared
        let source = "| 名称 | 状态 |\n| --- | --- |\n| 中文 👩🏽‍💻 | 好 |"
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let parent = makeView(projected, width: 1000)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 400), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 1000, height: 400))
        window.contentView?.addSubview(parent)
        parent.layoutSubtreeIfNeeded()
        let viewport = try #require(parent.subviews.compactMap { $0 as? MarkdownTableViewport }.first)
        #expect(viewport.frame.width == 240)
        #expect(viewport.textView.frame.width == 240)
        #expect(window.makeFirstResponder(viewport.textView))
        let selection = (viewport.textView.string as NSString).range(of: "中文 👩🏽‍💻")
        viewport.textView.setSelectedRange(selection)

        parent.frame.size.width = 232
        parent.textContainer?.containerSize = NSSize(width: 232, height: CGFloat.greatestFiniteMagnitude)
        parent.needsLayout = true
        parent.layoutSubtreeIfNeeded()
        #expect(parent.subviews.compactMap { $0 as? MarkdownTableViewport }.first === viewport)
        #expect(viewport.frame.width == 232)
        #expect(viewport.textView.frame.width == 240)
        #expect(viewport.selectedText == "中文 👩🏽‍💻")
        #expect(parent.selectionForRestoration == selection)
        viewport.scrollView.contentView.scroll(to: NSPoint(x: 8, y: 0))
        viewport.scrollView.reflectScrolledClipView(viewport.scrollView.contentView)
        #expect(abs(viewport.scrollView.contentView.bounds.minX - 8) < 1)

        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let type = NSPasteboard.PasteboardType("NSStringPboardType")
        pasteboard.declareTypes([type], owner: nil)
        #expect(viewport.textView.writeSelection(to: pasteboard, type: type))
        #expect(pasteboard.string(forType: type) == "中文 👩🏽‍💻")
    }

    @Test("natural table width retains mixed fonts and links while soft breaks and style runs share cell padding")
    func measuresAttributedCellsOnce() throws {
        let table = NSTextTable()
        table.numberOfColumns = 1
        table.layoutAlgorithm = .fixed
        table.setContentWidth(100, type: .percentage)
        let block = NSTextTableBlock(table: table, startingRow: 0, rowSpan: 1, startingColumn: 0, columnSpan: 1)
        block.setContentWidth(100, type: .percentage)
        block.setWidth(14, type: .absolute, for: .padding)
        block.setWidth(1, type: .absolute, for: .border)
        let paragraph = NSMutableParagraphStyle()
        paragraph.textBlocks = [block]
        let text = NSMutableAttributedString(string: "WWWW", attributes: [.font: NSFont.systemFont(ofSize: 48), .paragraphStyle: paragraph])
        let link = URL(string: "https://example.com")!
        let secondStyle = paragraph.mutableCopy() as! NSMutableParagraphStyle
        secondStyle.lineSpacing = 1
        text.append(NSAttributedString(string: " Link", attributes: [.font: NSFont.systemFont(ofSize: 14), .paragraphStyle: secondStyle, .link: link]))
        text.append(NSAttributedString(string: "\u{2028}i\n", attributes: [.font: NSFont.systemFont(ofSize: 14), .paragraphStyle: paragraph]))
        let metadata = MarkdownTableMetadata(table: table, source: "attributed cell", nativeContent: text)
        let embedded = MarkdownEmbeddedTable(metadata: metadata, content: text, indent: 0, trailingInset: 0)
        let wide = embedded.measurement(viewportWidth: 1000)
        #expect(wide.width > 200)
        #expect(wide.width < 280)
        #expect(embedded.measurement(viewportWidth: 180).width == 180)
        #expect(embedded.makeLayoutContent().attribute(.link, at: 5, effectiveRange: nil) as? URL == link)
        #expect(embedded.content.string == "WWWW Link\u{2028}i\n")
    }

    @Test("natural column widths leave a short column compact beside long descriptions")
    func keepsIndependentNaturalColumnWidths() throws {
        let source = "| Key | Description |\n| --- | --- |\n| x | " + String(repeating: "wide description ", count: 12) + " |"
        let body = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let embedded = try #require(body.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let size = embedded.measurement(viewportWidth: 500)
        let viewport = MarkdownTableViewport(frame: NSRect(x: 0, y: 0, width: 500, height: size.height))
        viewport.configure(table: embedded)
        let manager = try #require(viewport.textView.layoutManager)
        let container = try #require(viewport.textView.textContainer)
        manager.ensureLayout(for: container)
        let range = (viewport.textView.string as NSString).range(of: "Description")
        let glyph = manager.glyphIndexForCharacter(at: range.location)
        let position = manager.lineFragmentUsedRect(forGlyphAt: glyph, effectiveRange: nil).minX + manager.location(forGlyphAt: glyph).x
        #expect(position > 100)
        #expect(position < 170)
        #expect(size.width == 500)
        #expect(embedded.measurement(viewportWidth: 232).width == 240)
        #expect(viewport.textView.string == embedded.content.string)
    }

    @Test("table decoration does not add layout borders or inflate row height")
    func keepsRowHeightIndependentOfBorders() throws {
        let source = "| A | B |\n| --- | --- |\n| C | D |\n| E | F |"
        let body = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let table = try #require(body.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let height = table.measurement(viewportWidth: 500).height
        #expect(abs(height - 3 * (14 * 1.6 + 14 * 0.75 * 2)) < 0.02)
        table.content.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: table.content.length)) { value, _, _ in
            guard let block = (value as? NSParagraphStyle)?.textBlocks.first as? NSTextTableBlock else { return }
            for edge: NSRectEdge in [.minX, .maxX, .minY, .maxY] {
                #expect(block.width(for: .border, edge: edge) == 0)
            }
        }
    }

    @Test("Chinese tables in the parent retain painted cells and selection through repeated window widths")
    func paintsChineseTablesAfterParentResize() throws {
        _ = NSApplication.shared
        let source = """
        阅读细节
        ---
        - [x] 保留原生选字、复制和引用。
        - [ ] 检查窄窗口。

        > ### 层次保持清楚
        > 每段引用都保留自己的位置。
        >
        > > 嵌套内容也有独立的引导线。

        ---

        | 组件 | 正文 | 代码 | 文件 | 引用 | 表格 | Thinking | 外观 |
        | --- | --- | --- | --- | --- | --- | --- | --- |
        | AppKit | 原生选字 | Vitesse | 点击打开 | 选择引用 | 横向滚动 | 点击展开 | 浅色与深色 |
        | 窄窗口 | 自然换行 | 独立折叠 | 保留名称 | 保持层次 | 保持可读 | 卡片换行 | 自动适配 |

        滚动表格可以查看剩余列，页面正文会留在原来的位置。
        """
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let parent = makeView(projected, width: 708)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 800), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.appearance = NSAppearance(named: .darkAqua)
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 1000, height: 800))
        window.contentView = host
        host.addSubview(parent)
        parent.layoutSubtreeIfNeeded()
        let selectedViewport = try #require(parent.subviews.compactMap { $0 as? MarkdownTableViewport }.first)
        #expect(window.makeFirstResponder(selectedViewport.textView))
        selectedViewport.textView.setSelectedRange((selectedViewport.textView.string as NSString).range(of: "原生选字"))
        var previousNativeTable: NSTextTable?
        for (width, appearance) in [(CGFloat(708), NSAppearance.Name.darkAqua), (232, .darkAqua), (708, .darkAqua), (320, .aqua), (708, .aqua), (232, .darkAqua)] {
            window.appearance = NSAppearance(named: appearance)
            window.setContentSize(NSSize(width: width + 248, height: 800))
            parent.frame.size.width = width
            parent.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
            parent.needsLayout = true
            parent.layoutSubtreeIfNeeded()
            _ = parent.accessibilityChildren()
            let viewport = try #require(parent.subviews.compactMap { $0 as? MarkdownTableViewport }.first)
            let embedded = try #require(viewport.embeddedTable)
            let manager = try #require(viewport.textView.layoutManager)
            let container = try #require(viewport.textView.textContainer)
            let storage = try #require(viewport.textView.textStorage)
            let nativeBlock = try #require((storage.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.textBlocks.first as? NSTextTableBlock)
            #expect(previousNativeTable !== nativeBlock.table)
            previousNativeTable = nativeBlock.table
            #expect(viewport.selectedText == "原生选字")
            manager.ensureLayout(for: container)
            let first = manager.glyphRange(forCharacterRange: NSRange(location: 0, length: 2), actualCharacterRange: nil)
            let rect = manager.boundingRect(forGlyphRange: first, in: container)
            #expect(rect.width > 20)
            #expect(manager.usedRect(for: container).height < embedded.measurement(viewportWidth: width).height + 23)
            let bitmap = try #require(viewport.bitmapImageRepForCachingDisplay(in: viewport.bounds))
            viewport.cacheDisplay(in: viewport.bounds, to: bitmap)
            #expect(paintedPixels(in: rect, bitmap: bitmap, viewSize: viewport.bounds.size, bright: appearance == .darkAqua) > 10)
        }
    }

    @Test("parent accessibility and repeated layouts preserve native table glyphs and storage")
    func preservesNativeContentAcrossParentLayouts() throws {
        _ = NSApplication.shared
        let source = "| 内容 | 呈现方式 |\n| --- | --- |\n| 正文与引用 | 清晰的行距与轻微的层次 |\n| 代码与附件 | Vitesse 高亮与紧凑的文件卡片 |"
        let original = MarkdownRenderer().attributedString(from: "### 从阅读节奏开始\n正文使用 `AppKit`。\n\n> 引用保持清楚。\n\n" + source + "\n\n后续正文。")
        let projected = MarkdownTableProjection.project(original)
        let parent = makeView(projected, width: 708)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 800), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        window.contentView = NSView(frame: NSRect(x: 0, y: 0, width: 1000, height: 800))
        window.contentView?.addSubview(parent)
        parent.layoutSubtreeIfNeeded()
        let viewport = try #require(parent.subviews.compactMap { $0 as? MarkdownTableViewport }.first)
        let embedded = try #require(viewport.embeddedTable)
        let storage = try #require(viewport.textView.textStorage)
        let manager = try #require(viewport.textView.layoutManager)
        let container = try #require(viewport.textView.textContainer)
        manager.ensureLayout(for: container)
        let childBlock = try #require((storage.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.textBlocks.first as? NSTextTableBlock)
        #expect(childBlock.table !== embedded.metadata.table)
        let observer = TableStorageObserver()
        storage.delegate = observer
        defer { storage.delegate = nil }
        for _ in 0 ..< 20 {
            _ = parent.accessibilityChildren()
            _ = viewport.textView.accessibilityChildren()
            _ = viewport.textView.accessibilityAttributedString(for: NSRange(location: 0, length: storage.length))
            viewport.configure(table: embedded)
            manager.ensureLayout(for: container)
            let first = manager.glyphRange(forCharacterRange: NSRange(location: 0, length: 1), actualCharacterRange: nil)
            #expect(manager.boundingRect(forGlyphRange: first, in: container).width > 10)
            #expect(manager.usedRect(for: container).height < embedded.measurement(viewportWidth: 708).height + 23)
        }
        #expect(observer.edits == 0)
        let bitmap = try #require(viewport.bitmapImageRepForCachingDisplay(in: viewport.bounds))
        viewport.cacheDisplay(in: viewport.bounds, to: bitmap)
        let first = manager.glyphRange(forCharacterRange: NSRange(location: 0, length: 2), actualCharacterRange: nil)
        let rect = manager.boundingRect(forGlyphRange: first, in: container)
        let bright = viewport.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        #expect(paintedPixels(in: rect, bitmap: bitmap, viewSize: viewport.bounds.size, bright: bright) > 10)
    }

    @Test("native header and body glyphs paint after width and appearance changes")
    func paintsTableGlyphs() throws {
        _ = NSApplication.shared
        let source = "| Header | Status |\n| --- | --- |\n| Body | AppKit |\n| Code | Vitesse |"
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: source))
        let embedded = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1000, height: 400), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let host = NSView(frame: NSRect(x: 0, y: 0, width: 1000, height: 400))
        window.contentView = host
        let viewport = MarkdownTableViewport()
        host.addSubview(viewport)
        for (width, appearance, bright) in [(CGFloat(232), NSAppearance.Name.aqua, false), (640, .darkAqua, true), (1000, .aqua, false), (232, .aqua, false)] {
            window.appearance = NSAppearance(named: appearance)
            viewport.frame = NSRect(origin: .zero, size: NSSize(width: width, height: embedded.measurement(viewportWidth: width).height))
            viewport.configure(table: embedded)
            host.layoutSubtreeIfNeeded()
            _ = embedded.measurement(viewportWidth: width + 73)
            _ = embedded.measurement(viewportWidth: width + 129)
            let bitmap = try #require(viewport.bitmapImageRepForCachingDisplay(in: viewport.bounds))
            viewport.cacheDisplay(in: viewport.bounds, to: bitmap)
            for word in ["Header", "Body", "Vitesse"] {
                let characters = (viewport.textView.string as NSString).range(of: word)
                let manager = try #require(viewport.textView.layoutManager)
                let container = try #require(viewport.textView.textContainer)
                let glyphs = manager.glyphRange(forCharacterRange: characters, actualCharacterRange: nil)
                let rect = manager.boundingRect(forGlyphRange: glyphs, in: container)
                    .offsetBy(dx: viewport.textView.textContainerOrigin.x, dy: viewport.textView.textContainerOrigin.y)
                #expect(paintedPixels(in: rect, bitmap: bitmap, viewSize: viewport.bounds.size, bright: bright) > 10)
            }
        }
    }

    @Test("vertical trackpad motion scrolls the conversation despite small horizontal noise")
    func routesDominantScrollAxis() throws {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 232, height: 100), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let scroll = MarkdownTableScrollView(frame: NSRect(x: 0, y: 0, width: 232, height: 100))
        scroll.hasHorizontalScroller = true
        scroll.hasVerticalScroller = false
        scroll.scrollerStyle = .overlay
        scroll.documentView = NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 100))
        window.contentView = scroll
        scroll.layoutSubtreeIfNeeded()
        scroll.contentView.scroll(to: NSPoint(x: 300, y: 0))
        let parent = TableScrollResponder()
        scroll.nextResponder = parent
        let vertical = try wheel(x: -1, y: -40)
        scroll.scrollWheel(with: vertical)
        #expect(parent.calls == 1)
        #expect(scroll.contentView.bounds.minX == 300)
        scroll.scrollWheel(with: try wheel(x: -40, y: -1))
        let deadline = Date().addingTimeInterval(4)
        while scroll.contentView.bounds.minX <= 305, Date() < deadline {
            _ = RunLoop.main.run(mode: .default, before: deadline)
        }
        #expect(parent.calls == 1)
        #expect(scroll.contentView.bounds.minX > 305)
        scroll.scrollWheel(with: try wheel(x: -1, y: -40, shift: true))
        #expect(parent.calls == 1)
    }

    @Test("repeated table layout preserves active native horizontal scrolling")
    func preservesActiveHorizontalScroll() throws {
        _ = NSApplication.shared
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: wideTable))
        let embedded = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let size = embedded.measurement(viewportWidth: 232)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 232, height: size.height), styleMask: [], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let viewport = MarkdownTableViewport(frame: NSRect(x: 0, y: 0, width: 232, height: size.height))
        window.contentView = viewport
        viewport.configure(table: embedded)
        viewport.scrollView.contentView.scroll(to: NSPoint(x: 300, y: 0))
        viewport.scrollView.scrollWheel(with: try wheel(x: -40, y: -1))
        let deadline = Date().addingTimeInterval(4)
        while viewport.scrollView.contentView.bounds.minX <= 305, Date() < deadline {
            viewport.configure(table: embedded)
            _ = viewport.accessibilityChildren()
            _ = RunLoop.main.run(mode: .default, before: min(deadline, Date().addingTimeInterval(0.01)))
        }
        #expect(viewport.scrollView.contentView.bounds.minX > 305)
    }

    @Test("wide tables keep legible columns and scroll in narrow viewports")
    func scrollsWideTables() throws {
        _ = NSApplication.shared
        let original = MarkdownRenderer().attributedString(from: wideTable)
        let projected = MarkdownTableProjection.project(original)
        let embedded = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        #expect(projected.string == original.string)
        #expect(!projected.string.contains("\u{FFFC}"))
        #expect(embedded.content.string == original.string)
        #expect(embedded.content.attribute(.markdownTable, at: 0, effectiveRange: nil) == nil)
        #expect(embedded.content.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) == nil)
        for width: CGFloat in [232, 640, 1000] {
            let size = embedded.measurement(viewportWidth: width)
            #expect(size.width >= 960)
            let viewport = MarkdownTableViewport(frame: NSRect(x: 0, y: 0, width: width, height: size.height))
            viewport.configure(table: embedded)
            viewport.layoutSubtreeIfNeeded()
            let manager = try #require(viewport.textView.layoutManager)
            let container = try #require(viewport.textView.textContainer)
            manager.ensureLayout(for: container)
            let lastHeader = (viewport.textView.string as NSString).range(of: "Header 7")
            let firstLetter = NSRange(location: lastHeader.location, length: 1)
            let letterBounds = manager.boundingRect(forGlyphRange: manager.glyphRange(forCharacterRange: firstLetter, actualCharacterRange: nil), in: container)
            #expect(letterBounds.width > 5)
            let x = max(0, size.width - width)
            viewport.scrollView.contentView.scroll(to: NSPoint(x: x, y: 0))
            viewport.scrollView.reflectScrolledClipView(viewport.scrollView.contentView)
            #expect(abs(viewport.scrollView.contentView.bounds.minX - x) < 1)
            #expect(viewport.textView.string == original.string)
        }
    }

    @Test("the parent retains complete Unicode selection and allocates each table once")
    func preservesParentSelectionAndHeight() throws {
        _ = NSApplication.shared
        let original = MarkdownRenderer().attributedString(from: "Before 👋🏽\n\n" + wideTable + "\n\nBetween\n\n" + wideTable + "\n\nAfter 👩🏽‍💻")
        let projected = MarkdownTableProjection.project(original)
        let view = makeView(projected, width: 232)
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        manager.ensureLayout(for: container)
        var ranges: [(MarkdownEmbeddedTable, NSRange)] = []
        projected.enumerateAttribute(.markdownEmbeddedTable, in: NSRange(location: 0, length: projected.length)) { value, range, _ in
            if let table = value as? MarkdownEmbeddedTable { ranges.append((table, range)) }
        }
        #expect(ranges.count == 2)
        for (table, range) in ranges {
            let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            var occupiedHeight: CGFloat = 0
            var positiveFragments = 0
            manager.enumerateLineFragments(forGlyphRange: glyphs) { rect, _, _, _, _ in
                occupiedHeight += rect.height
                if rect.height > 0 { positiveFragments += 1 }
            }
            #expect(positiveFragments == 1)
            let margins = try #require(projected.attribute(.markdownEmbeddedBlockMargins, at: range.location, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins)
            #expect(margins.before == 0)
            #expect(margins.after == 7)
            let expectedHeight = table.measurement(viewportWidth: 232).height + margins.before + margins.after
            #expect(abs(occupiedHeight - expectedHeight) < 0.1)
        }
        let last = try #require(ranges.last)
        let firstGlyph = manager.glyphRange(forCharacterRange: NSRange(location: last.1.location, length: 1), actualCharacterRange: nil)
        let tableFrame = manager.lineFragmentRect(forGlyphAt: firstGlyph.location, effectiveRange: nil)
        let after = (projected.string as NSString).range(of: "After 👩🏽‍💻")
        let afterFrame = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: after.location), effectiveRange: nil)
        #expect(afterFrame.minY >= tableFrame.maxY)
        #expect(view.string == original.string)
        view.setSelectedRange(NSRange(location: 0, length: projected.length))
        #expect(view.selectedText == original.string)
        let pasteboard = NSPasteboard.withUniqueName()
        defer { pasteboard.releaseGlobally() }
        let type = NSPasteboard.PasteboardType("NSStringPboardType")
        pasteboard.declareTypes([type], owner: nil)
        #expect(view.writeSelection(to: pasteboard, type: type))
        #expect(pasteboard.string(forType: type) == original.string)
    }

    @Test("a final table has no trailing parent line and projection is idempotent")
    func removesFinalExtraLine() throws {
        let original = MarkdownRenderer().attributedString(from: wideTable)
        let projected = MarkdownTableProjection.project(original)
        let again = MarkdownTableProjection.project(projected)
        #expect(again.string == original.string)
        let embedded = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        #expect(again.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable === embedded)
        let margins = try #require(projected.attribute(.markdownEmbeddedBlockMargins, at: 0, effectiveRange: nil) as? MarkdownEmbeddedBlockMargins)
        #expect(margins.before == 7)
        #expect(margins.after == 7)
        for width: CGFloat in [232, 640] {
            let view = makeView(projected, width: width)
            let manager = try #require(view.layoutManager)
            let container = try #require(view.textContainer)
            manager.ensureLayout(for: container)
            let occupied = manager.usedRect(for: container)
            let expectedHeight = embedded.measurement(viewportWidth: width).height + margins.before + margins.after
            #expect(abs(occupied.height - expectedHeight) < 0.1)
            #expect(manager.extraLineFragmentUsedRect.height == 0)
            view.layoutSubtreeIfNeeded()
            let viewport = try #require(view.subviews.compactMap { $0 as? MarkdownTableViewport }.first)
            #expect(abs(viewport.frame.minY - view.textContainerOrigin.y - occupied.minY - 7) < 0.1)
            #expect(abs(occupied.maxY - (viewport.frame.maxY - view.textContainerOrigin.y) - 7) < 0.1)
        }
    }

    @Test("quoted tables retain the parent indent without duplicating quote rules in the child")
    func preservesQuoteIndent() throws {
        let quoted = wideTable.components(separatedBy: "\n").map { "> " + $0 }.joined(separator: "\n")
        let original = MarkdownRenderer().attributedString(from: quoted)
        let projected = MarkdownTableProjection.project(original)
        let embedded = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        #expect(embedded.indent == 18)
        #expect(embedded.trailingInset == 14)
        #expect(projected.attribute(.markdownQuoteOrigins, at: 0, effectiveRange: nil) != nil)
        #expect(embedded.content.attribute(.markdownQuoteOrigins, at: 0, effectiveRange: nil) == nil)
        #expect(embedded.content.attribute(.markdownQuote, at: 0, effectiveRange: nil) == nil)
        #expect(embedded.content.attribute(.markdownBlockIndent, at: 0, effectiveRange: nil) == nil)
        #expect(projected.string == original.string)
    }

    @Test("a table at the start of a list item retains every native cell")
    func preservesListTableCells() throws {
        let original = MarkdownRenderer().attributedString(from: "- A | B\n  --- | ---\n  One | Two")
        let projected = MarkdownTableProjection.project(original)
        var embedded: MarkdownEmbeddedTable?
        projected.enumerateAttribute(.markdownEmbeddedTable, in: NSRange(location: 0, length: projected.length)) { value, _, _ in
            if let table = value as? MarkdownEmbeddedTable { embedded = table }
        }
        let table = try #require(embedded)
        #expect(table.indent == 28)
        #expect(projected.string == original.string)
        var cells = 0
        table.content.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: table.content.length)) { value, _, _ in
            if (value as? NSParagraphStyle)?.textBlocks.first is NSTextTableBlock { cells += 1 }
        }
        #expect(cells == 4)
        let view = makeView(projected, width: 232)
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        manager.ensureLayout(for: container)
        #expect(manager.usedRect(for: container).height >= table.measurement(viewportWidth: 210).height)
    }

    @Test("child selection maps to the parent while resizing retains horizontal position")
    func mapsChildSelection() throws {
        _ = NSApplication.shared
        let projected = MarkdownTableProjection.project(MarkdownRenderer().attributedString(from: wideTable))
        let table = try #require(projected.attribute(.markdownEmbeddedTable, at: 0, effectiveRange: nil) as? MarkdownEmbeddedTable)
        let size = table.measurement(viewportWidth: 232)
        let view = MarkdownTableViewport(frame: NSRect(x: 0, y: 0, width: 232, height: size.height))
        view.configure(table: table)
        let range = (view.textView.string as NSString).range(of: "中文 👩🏽‍💻")
        #expect(range.location != NSNotFound)
        view.textView.setSelectedRange(range)
        #expect(view.selectedText == "中文 👩🏽‍💻")
        #expect(view.selectedRangeInParent(parentRange: NSRange(location: 42, length: projected.length)) == NSRange(location: 42 + range.location, length: range.length))
        view.scrollView.contentView.scroll(to: NSPoint(x: 300, y: 0))
        view.frame.size.width = 640
        view.configure(table: table)
        #expect(view.selectedText == "中文 👩🏽‍💻")
        #expect(abs(view.scrollView.contentView.bounds.minX - 300) < 1)
    }

    private var wideTable: String {
        let header = (0 ..< 8).map { "Header \($0)" }.joined(separator: " | ")
        let divider = Array(repeating: "---", count: 8).joined(separator: " | ")
        let row = (0 ..< 8).map { "\($0)中文 👩🏽‍💻 `a\\|b` two  spaces" }.joined(separator: " | ")
        return header + "\n" + divider + "\n" + row
    }

    private func makeView(_ text: NSAttributedString, width: CGFloat) -> MarkdownSelectableTextView {
        _ = NSApplication.shared
        let view = MarkdownSelectableTextView()
        view.frame = NSRect(x: 0, y: 0, width: width, height: 4000)
        view.textContainer?.containerSize = NSSize(width: width, height: .greatestFiniteMagnitude)
        view.textStorage?.setAttributedString(text)
        return view
    }

    private func wheel(x: Int32, y: Int32, shift: Bool = false) throws -> NSEvent {
        let event = try #require(CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: y, wheel2: x, wheel3: 0))
        if shift { event.flags.insert(.maskShift) }
        return try #require(NSEvent(cgEvent: event))
    }

    private func paintedPixels(in rect: NSRect, bitmap: NSBitmapImageRep, viewSize: NSSize, bright: Bool) -> Int {
        let scaleX = CGFloat(bitmap.pixelsWide) / viewSize.width
        let scaleY = CGFloat(bitmap.pixelsHigh) / viewSize.height
        let minX = max(0, Int(floor(rect.minX * scaleX)))
        let maxX = min(bitmap.pixelsWide, Int(ceil(rect.maxX * scaleX)))
        let minY = max(0, Int(floor(rect.minY * scaleY)))
        let maxY = min(bitmap.pixelsHigh, Int(ceil(rect.maxY * scaleY)))
        guard minX < maxX, minY < maxY else { return 0 }
        var painted = 0
        for y in minY ..< maxY {
            for x in minX ..< maxX {
                guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), color.alphaComponent > 0.9 else { continue }
                let luminance = (color.redComponent + color.greenComponent + color.blueComponent) / 3
                if bright ? luminance > 0.5 : luminance < 0.5 { painted += 1 }
            }
        }
        return painted
    }
}

@MainActor
private final class TableScrollResponder: NSResponder {
    private(set) var calls = 0

    override func scrollWheel(with _: NSEvent) { calls += 1 }
}

@MainActor
private final class TableStorageObserver: NSObject, @preconcurrency NSTextStorageDelegate {
    private(set) var edits = 0

    func textStorage(_: NSTextStorage, didProcessEditing _: NSTextStorageEditActions, range _: NSRange, changeInLength _: Int) {
        edits += 1
    }
}
