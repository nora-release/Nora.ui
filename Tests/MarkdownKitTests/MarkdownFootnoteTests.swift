import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native Markdown footnotes")
struct MarkdownFootnoteTests {
    @Test("references are numbered by first appearance and each chip returns to its first citation")
    func numbersAndRepeatedReferences() throws {
        let source = "正文[^second] 后文[^first] 再引[^SECOND] 相邻[^first][^first] 未知[^missing]\n\n[^first]: First **strong**\n[^second]: Second `code`\n[^unused]: Hidden\n[^first]: Duplicate"
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string.hasPrefix("正文1 后文2 再引1 相邻22 未知[^missing]"))
        #expect(text.string.contains("1 Second code") && text.string.contains("2 First strong"))
        #expect(!text.string.contains("Hidden") && !text.string.contains("Duplicate") && !text.string.contains("[^first]:"))
        let citations = links(in: text).filter { $0.url.path.hasPrefix("/note/") }
        let backlinks = links(in: text).filter { $0.url.path.hasPrefix("/reference/") }
        #expect(citations.map { $0.url.path } == ["/note/1", "/note/2", "/note/1", "/note/2", "/note/2"])
        #expect(Set(citations.map(\.url)).count == 5 && backlinks.count == 2)
        #expect(!text.string.contains("↩"))
        for citation in citations {
            let anchor = try #require(text.attribute(.markdownFootnoteAnchor, at: citation.range.location, effectiveRange: nil) as? String)
            #expect(anchorRange(for: anchor, in: text) != nil)
            #expect((text.attribute(.baselineOffset, at: citation.range.location, effectiveRange: nil) as? CGFloat ?? 0) > 0)
            #expect((text.attribute(.font, at: citation.range.location, effectiveRange: nil) as? NSFont)?.pointSize == 10)
            #expect(text.attribute(.foregroundColor, at: citation.range.location, effectiveRange: nil) as? NSColor == MarkdownStyle.secondaryText)
            #expect(text.attribute(.markdownFootnoteCitation, at: citation.range.location, effectiveRange: nil) != nil)
            #expect(text.attribute(.markdownInlineCode, at: citation.range.location, effectiveRange: nil) == nil)
        }
        let strong = (text.string as NSString).range(of: "strong")
        let strongFont = try #require(text.attribute(.font, at: strong.location, effectiveRange: nil) as? NSFont)
        #expect(NSFontManager.shared.traits(of: strongFont).contains(.boldFontMask))
        #expect(text.attribute(.markdownInlineCode, at: (text.string as NSString).range(of: "code").location, effectiveRange: nil) != nil)
        assertAllInternalLinksHaveTargets(in: text)
    }

    @Test("footnote definitions preserve fenced, indented and multiline inline code")
    func protectsLiteralSource() throws {
        let source = """
        Body[^real]

        ```text
        [^fake]: fence
        literal[^real]
        ````
        ~~~
        [^tilde]: tilde
        ~~~

            [^indented]: code

        `multiline
        [^inline]: inline
        end`

        [^real]: Note with `inline` content
        """
        let helper = MarkdownFootnotes(markdown: source)
        #expect(helper.markdown.contains("[^fake]: fence") && helper.markdown.contains("[^tilde]: tilde"))
        #expect(helper.markdown.contains("    [^indented]: code") && helper.markdown.contains("[^inline]: inline"))
        #expect(!helper.markdown.contains("[^real]: Note"))
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string.contains("literal[^real]") && text.string.contains("[^inline]: inline"))
        #expect(text.string.contains("Note with inline content"))
        #expect(links(in: text).filter { $0.url.path.hasPrefix("/note/") }.count == 1)
        let openFence = MarkdownFootnotes(markdown: "~~~\n[^literal]: unchanged\n[^literal]")
        #expect(openFence.markdown == "~~~\n[^literal]: unchanged\n[^literal]")
    }

    @Test("footnote preprocessing leaves unknown, escaped, image and existing link syntax intact")
    func preservesOtherInlineSyntax() throws {
        let helper = MarkdownFootnotes(markdown: "[^a]: A")
        for source in ["[^unknown]", #"\[^a]"#, "`[^a]`", "``x `[^a]` x``", "![^a]", "[^a](https://example.com)", "[^a][label]", "[outer [^a]](https://example.com)", "[destination](https://example.com/[^a])", "[title](https://example.com \"[^a]\")", "https://example.com/[^a]"] {
            #expect(helper.resolve(in: source) == source)
        }
        let resolved = helper.resolve(in: "👩🏽‍💻 e\u{301} [^a] 文")
        let parsed = try AttributedString(markdown: resolved, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))
        #expect(String(parsed.characters) == "👩🏽‍💻 e\u{301} 1 文")
        #expect(parsed.runs.compactMap(\.link).count == 1)
        #expect(MarkdownRenderer().attributedString(from: "Unknown[^u]\n\n[^unused]: Hidden").string.hasPrefix("Unknown[^u]"))
    }

    @Test("multiline footnotes retain Markdown paragraphs, quotes, lists, tabs and code source")
    func rendersMarkdownNoteContent() throws {
        let source = """
        Start[^rich] End

        [^rich]: **重点** 与 [网站](https://example.com)
            continuation 👩🏽‍💻

            > 引用内容

            - nested item

            ```text
            literal[^rich]
            \tkeep tab
            ```

        Following正文
        """
        let text = MarkdownRenderer().attributedString(from: source)
        #expect(text.string.hasPrefix("Start1 End\n") && text.string.contains("Following正文"))
        #expect(text.string.contains("1 重点 与 网站") && text.string.contains("continuation 👩🏽‍💻"))
        #expect(text.string.contains("引用内容") && text.string.contains("nested item"))
        #expect(links(in: text).contains { $0.url.absoluteString == "https://example.com" })
        let quote = (text.string as NSString).range(of: "引用内容")
        #expect(text.attribute(.markdownQuoteDepth, at: quote.location, effectiveRange: nil) as? Int == 1)
        let codeRange = (text.string as NSString).range(of: "literal[^rich]")
        let code = try #require(text.attribute(.markdownCodeBlock, at: codeRange.location, effectiveRange: nil) as? MarkdownCodeBlock)
        #expect(code.source == "literal[^rich]\n\tkeep tab\n")
        #expect(links(in: text).filter { $0.url.path.hasPrefix("/note/") }.count == 1)
        assertAllInternalLinksHaveTargets(in: text)
        let tabbed = MarkdownFootnotes(markdown: "Text[^tab]\n\n[^tab]: First\n\tSecond\n\n\tThird\n\nAfter")
        #expect(tabbed.markdown == "Text[^tab]\n\n\nAfter")
    }

    @Test("self references and mutually referenced notes finish with complete return anchors")
    func handlesReferenceCycles() {
        let text = MarkdownRenderer().attributedString(from: "Body[^a]\n\n[^a]: Self[^a] and next[^b]\n[^b]: Previous[^a]")
        #expect(text.string.contains("1 Self1 and next2") && text.string.contains("2 Previous1"))
        #expect(text.length < 200)
        #expect(links(in: text).filter { $0.url.path.hasPrefix("/note/") }.count == 4)
        #expect(Set(links(in: text).filter { $0.url.path.hasPrefix("/reference/") }.map(\.url)).count == 2)
        assertAllInternalLinksHaveTargets(in: text)
    }

    @Test("streaming a late definition changes a literal citation into a valid native link without touching code")
    func streamsLateDefinitions() {
        let source = "正文👩🏽‍💻[^n]\n\n```text\n[^n]: literal\n```\n\n[^n]: **完整** 注释\n    第二行"
        let renderer = MarkdownRenderer()
        for end in source.indices {
            let prefix = String(source[..<end])
            let text = renderer.attributedString(from: prefix)
            assertAllInternalLinksHaveTargets(in: text)
            if prefix.contains("```\n\n[^n]:") {
                #expect(text.string.hasPrefix("正文👩🏽‍💻1"))
            } else {
                #expect(links(in: text).filter { $0.url.path.hasPrefix("/note/") }.isEmpty)
            }
            if prefix.contains("[^n]: literal\n```") { #expect(text.string.contains("[^n]: literal")) }
        }
        let finished = renderer.attributedString(from: source)
        #expect(finished.string.contains("完整 注释\n第二行"))
    }

    @Test("native citations and the entire return chip preserve selected text while scrolling")
    func scrollsToNoteAndBack() throws {
        let source = "Selected正文 first[^n]\n\n" + (1...45).map { "Middle paragraph \($0)" }.joined(separator: "\n\n") + "\n\nLast second[^n]\n\n[^n]: Note **content**"
        let (view, scroll, window) = makeScrollableView(source)
        defer { window.close() }
        let text = try #require(view.textStorage)
        let citations = links(in: text).filter { $0.url.path.hasPrefix("/note/") }
        let returns = links(in: text).filter { $0.url.path.hasPrefix("/reference/") }
        #expect(citations.count == 2 && returns.count == 1)
        let first = try #require(citations.first)
        let last = try #require(citations.last)
        view.setSelectedRange(NSRange(location: 0, length: "Selected正文".utf16.count))
        var opened: [URL] = []
        view.onOpenLink = { opened.append($0) }
        #expect(view.textView(view, clickedOnLink: first.url, at: first.range.location))
        let noteAnchor = try #require(anchorRange(for: canonical(first.url), in: text))
        #expect(isVisible(noteAnchor, in: view))
        #expect(scroll.contentView.bounds.minY > 500)
        let secondAnchor = try #require(text.attribute(.markdownFootnoteAnchor, at: last.range.location, effectiveRange: nil) as? String)
        #expect(view.textView(view, clickedOnLink: secondAnchor, at: last.range.location))
        #expect(isVisible(last.range, in: view))
        let firstReturn = try #require(returns.first { $0.url.path.hasSuffix("/1") })
        #expect(view.textView(view, clickedOnLink: firstReturn.url, at: firstReturn.range.location))
        #expect(isVisible(first.range, in: view) && scroll.contentView.bounds.minY < 100)
        #expect(view.selectedText == "Selected正文" && opened.isEmpty)
        let missing = try #require(URL(string: "markdown-footnote://missing/note/99"))
        let beforeMissing = scroll.contentView.bounds.origin
        #expect(view.textView(view, clickedOnLink: missing, at: 0))
        #expect(scroll.contentView.bounds.origin == beforeMissing && opened.isEmpty)
        let external = try #require(URL(string: "https://example.com"))
        #expect(view.textView(view, clickedOnLink: external, at: 0))
        #expect(opened == [external])
    }

    @Test("narrow windows wrap long native note paragraphs within the readable width")
    func wrapsNarrowNotes() throws {
        let source = "正文[^n]\n\n[^n]: " + String(repeating: "注释内容可在窄窗口阅读 👩🏽‍💻 text ", count: 12)
        let (view, _, window) = makeScrollableView(source, width: 180)
        defer { window.close() }
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        manager.ensureLayout(for: container)
        let storage = try #require(view.textStorage)
        let note = try #require(links(in: storage).first { $0.url.path.hasPrefix("/note/") })
        let target = try #require(anchorRange(for: canonical(note.url), in: storage))
        let glyphs = manager.glyphRange(forCharacterRange: NSRange(location: target.location, length: storage.length - target.location), actualCharacterRange: nil)
        var lineCount = 0
        manager.enumerateLineFragments(forGlyphRange: glyphs) { _, used, _, _, _ in
            lineCount += 1
            #expect(used.minX >= 0 && used.maxX <= container.containerSize.width + 0.5)
        }
        #expect(lineCount > 10)
        #expect(view.selectedText == nil)
    }

    @Test("short note cards share a row and wrap whole cards at a narrower width")
    func flowsShortNoteCards() throws {
        let source = "Body[^a][^b][^c][^d]\n\n[^a]: Alpha note\n[^b]: Beta note\n[^c]: Gamma note\n[^d]: Delta note"
        let (view, _, window) = makeScrollableView(source, width: 500)
        defer { window.close() }
        let storage = try #require(view.textStorage)
        let manager = try #require(view.layoutManager)
        let container = try #require(view.textContainer)
        var ranges: [NSRange] = []
        storage.enumerateAttribute(.markdownFootnoteCard, in: NSRange(location: 0, length: storage.length)) { value, range, _ in
            guard let card = value as? MarkdownFootnoteCard else { return }
            #expect(card.naturalWidth > 16 && abs(card.fontSize - 14 * 5 / 6) < 0.01)
            ranges.append(range)
        }
        try #require(ranges.count == 4)
        #expect(storage.string.contains("1 Alpha note 2 Beta note"))
        #expect(!storage.string.contains("↩"))
        #expect(storage.attribute(.markdownThematicBreak, at: ranges[0].location, effectiveRange: nil) == nil)
        manager.ensureLayout(for: container)
        let firstLine = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: ranges[0].location), effectiveRange: nil)
        let secondLine = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: ranges[1].location), effectiveRange: nil)
        #expect(firstLine.minY == secondLine.minY)
        view.setSelectedRange(ranges[0])
        let selection = view.selectedText
        view.setFrameSize(NSSize(width: 150, height: view.frame.height))
        updateHeight(view)
        manager.ensureLayout(for: container)
        let narrowFirst = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: ranges[0].location), effectiveRange: nil)
        let narrowSecond = manager.lineFragmentRect(forGlyphAt: manager.glyphIndexForCharacter(at: ranges[1].location), effectiveRange: nil)
        #expect(narrowSecond.minY > narrowFirst.minY)
        for range in ranges {
            let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
            var lines = 0
            manager.enumerateLineFragments(forGlyphRange: glyphs) { _, _, _, _, _ in lines += 1 }
            #expect(lines == 1)
        }
        #expect(view.selectedText == selection && selection == "1 Alpha note")
    }

    @Test("separate rendered messages use distinct anchors and embedded references navigate through their parent")
    func namespacesAndEmbeddedReferences() throws {
        let renderer = MarkdownRenderer()
        let first = renderer.attributedString(from: "First[^n]\n\n[^n]: First note")
        let second = renderer.attributedString(from: "Second[^n]\n\n[^n]: Second note")
        let firstLink = try #require(links(in: first).first { $0.url.path.hasPrefix("/note/") })
        let secondLink = try #require(links(in: second).first { $0.url.path.hasPrefix("/note/") })
        #expect(firstLink.url.host != secondLink.url.host)
        let (parent, scroll, window) = makeScrollableView("Top\n\n" + String(repeating: "Between\n\n", count: 40))
        defer { window.close() }
        let storage = try #require(parent.textStorage)
        storage.append(second)
        updateHeight(parent)
        let child = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: 100, height: 30), textContainer: nil)
        child.textStorage?.setAttributedString(second.attributedSubstring(from: secondLink.range))
        child.embeddedSelectionParent = parent
        parent.addSubview(child)
        var opened: [URL] = []
        child.onOpenLink = { opened.append($0) }
        #expect(child.textView(child, clickedOnLink: secondLink.url, at: 0))
        #expect(scroll.contentView.bounds.minY > 300)
        #expect(opened.isEmpty)
        #expect(child.textView(child, clickedOnLink: firstLink.url, at: 0))
        #expect(opened.isEmpty)
    }

    @Test("citation badges draw their secondary text and fill in both native appearances")
    func drawsCitationBadges() throws {
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let (view, _, window) = makeScrollableView("Footnote[^n]\n\n[^n]: Native note", width: 300)
            defer { window.close() }
            view.appearance = NSAppearance(named: appearance)
            view.drawsBackground = true
            view.backgroundColor = MarkdownStyle.surface
            let storage = try #require(view.textStorage)
            let citation = try #require(links(in: storage).first { $0.url.path.hasPrefix("/note/") })
            let manager = try #require(view.layoutManager)
            let container = try #require(view.textContainer)
            manager.ensureLayout(for: container)
            let glyphs = manager.glyphRange(forCharacterRange: citation.range, actualCharacterRange: nil)
            let bounds = manager.boundingRect(forGlyphRange: glyphs, in: container).offsetBy(dx: view.textContainerOrigin.x, dy: view.textContainerOrigin.y)
            let crop = bounds.insetBy(dx: -4, dy: -4).intersection(view.bounds)
            let secondaryPixels = try pixelCount(in: crop, view: view, color: MarkdownStyle.secondaryText)
            let linkPixels = try pixelCount(in: crop, view: view, color: MarkdownStyle.link)
            #expect(secondaryPixels > 2)
            #expect(linkPixels == 0)
        }
    }

    @Test("footer chips use description text, compact metrics and a return target across their padding")
    func drawsCompactReturnChips() throws {
        for appearance in [NSAppearance.Name.aqua, .darkAqua] {
            let (view, _, window) = makeScrollableView("Selected正文[^n]\n\n[^n]: Native **note** 👩🏽‍💻", width: 320)
            defer { window.close() }
            view.appearance = NSAppearance(named: appearance)
            view.drawsBackground = true
            view.backgroundColor = MarkdownStyle.surface
            let storage = try #require(view.textStorage)
            let manager = try #require(view.layoutManager as? MarkdownTextLayoutManager)
            let container = try #require(view.textContainer)
            let backlink = try #require(links(in: storage).first { $0.url.path.hasPrefix("/reference/") })
            let metadata = try #require(storage.attribute(.markdownFootnoteCard, at: backlink.range.location, effectiveRange: nil) as? MarkdownFootnoteCard)
            #expect(abs(metadata.fontSize - 14 * 5 / 6) < 0.01 && metadata.naturalWidth < 200)
            #expect(!storage.string.contains("↩"))
            let noteRange = (storage.string as NSString).range(of: "Native note 👩🏽‍💻")
            #expect(storage.attribute(.foregroundColor, at: noteRange.location, effectiveRange: nil) as? NSColor == MarkdownStyle.descriptionText)
            let font = try #require(storage.attribute(.font, at: noteRange.location, effectiveRange: nil) as? NSFont)
            #expect(abs(font.pointSize - metadata.fontSize) < 0.01)
            manager.ensureLayout(for: container)
            let firstGlyph = manager.glyphIndexForCharacter(at: backlink.range.location)
            let firstBounds = manager.boundingRect(forGlyphRange: NSRange(location: firstGlyph, length: 1), in: container)
            let paddingPoint = NSPoint(x: firstBounds.minX - 4 + view.textContainerOrigin.x,
                                      y: firstBounds.midY + view.textContainerOrigin.y)
            #expect(manager.footnoteCardLink(at: paddingPoint, origin: view.textContainerOrigin) == backlink.url)
            #expect(manager.footnoteCardLink(at: paddingPoint, origin: view.textContainerOrigin, onlyPadding: true) == backlink.url)
            #expect(manager.footnoteCardLink(at: NSPoint(x: firstBounds.midX + view.textContainerOrigin.x,
                                                       y: firstBounds.midY + view.textContainerOrigin.y),
                                            origin: view.textContainerOrigin, onlyPadding: true) == nil)
            let noteGlyphs = manager.glyphRange(forCharacterRange: noteRange, actualCharacterRange: nil)
            let bounds = manager.boundingRect(forGlyphRange: noteGlyphs, in: container).offsetBy(dx: view.textContainerOrigin.x, dy: view.textContainerOrigin.y)
            let crop = bounds.insetBy(dx: -2, dy: -2).intersection(view.bounds)
            #expect(try pixelCount(in: crop, view: view, color: MarkdownStyle.descriptionText) > 5)
            #expect(try pixelCount(in: crop, view: view, color: MarkdownStyle.link) == 0)
            #expect(try pixelCount(in: crop, view: view, color: MarkdownStyle.linkHover) == 0)
            view.setSelectedRange(NSRange(location: 0, length: "Selected正文".utf16.count))
            #expect(view.textView(view, clickedOnLink: backlink.url, at: backlink.range.location))
            #expect(view.selectedText == "Selected正文")
        }
    }

    private func links(in text: NSAttributedString) -> [(url: URL, range: NSRange)] {
        var result: [(URL, NSRange)] = []
        text.enumerateAttribute(.link, in: NSRange(location: 0, length: text.length)) { value, range, _ in
            if let url = value as? URL { result.append((url, range)) }
        }
        return result
    }

    private func canonical(_ url: URL) -> String {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)!
        components.query = nil
        return components.url!.absoluteString
    }

    private func anchorRange(for anchor: String, in text: NSAttributedString) -> NSRange? {
        var result: NSRange?
        text.enumerateAttribute(.markdownFootnoteAnchor, in: NSRange(location: 0, length: text.length)) { value, range, stop in
            guard value as? String == anchor else { return }
            result = range
            stop.pointee = true
        }
        return result
    }

    private func assertAllInternalLinksHaveTargets(in text: NSAttributedString) {
        for link in links(in: text) where link.url.scheme == "markdown-footnote" {
            #expect(anchorRange(for: canonical(link.url), in: text) != nil)
        }
    }

    private func makeScrollableView(_ source: String, width: CGFloat = 320) -> (MarkdownSelectableTextView, NSScrollView, NSWindow) {
        _ = NSApplication.shared
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: 180), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: width, height: 180))
        scroll.hasVerticalScroller = true
        scroll.scrollerStyle = .overlay
        scroll.drawsBackground = false
        let view = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: width, height: 6000), textContainer: nil)
        view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: source))
        scroll.documentView = view
        window.contentView?.addSubview(scroll)
        updateHeight(view)
        scroll.contentView.scroll(to: .zero)
        scroll.reflectScrolledClipView(scroll.contentView)
        return (view, scroll, window)
    }

    private func updateHeight(_ view: MarkdownSelectableTextView) {
        view.layoutSubtreeIfNeeded()
        guard let manager = view.layoutManager, let container = view.textContainer else { return }
        manager.ensureLayout(for: container)
        view.setFrameSize(NSSize(width: view.frame.width, height: max(180, ceil(manager.usedRect(for: container).maxY) + 8)))
        view.layoutSubtreeIfNeeded()
    }

    private func isVisible(_ range: NSRange, in view: MarkdownSelectableTextView) -> Bool {
        guard let manager = view.layoutManager, let container = view.textContainer else { return false }
        manager.ensureLayout(for: container)
        let glyphs = manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        let rect = manager.boundingRect(forGlyphRange: glyphs, in: container).offsetBy(dx: view.textContainerOrigin.x, dy: view.textContainerOrigin.y)
        return view.visibleRect.intersects(rect)
    }

    private func pixelCount(in crop: NSRect, view: MarkdownSelectableTextView, color: NSColor) throws -> Int {
        let space = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        let width = Int(ceil(crop.width))
        let height = Int(ceil(crop.height))
        let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                            bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        context.translateBy(x: -crop.minX, y: -crop.minY)
        let graphics = NSGraphicsContext(cgContext: context, flipped: view.isFlipped)
        var target: NSColor?
        view.effectiveAppearance.performAsCurrentDrawingAppearance {
            target = color.usingColorSpace(.sRGB)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = graphics
            view.displayIgnoringOpacity(crop, in: graphics)
            NSGraphicsContext.restoreGraphicsState()
        }
        let expected = try #require(target)
        let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
        var count = 0
        for y in 0..<height {
            for x in 0..<width {
                let offset = y * context.bytesPerRow + x * 4
                guard pixels[offset + 3] > 230 else { continue }
                if abs(CGFloat(pixels[offset]) / 255 - expected.redComponent) < 0.07,
                   abs(CGFloat(pixels[offset + 1]) / 255 - expected.greenComponent) < 0.07,
                   abs(CGFloat(pixels[offset + 2]) / 255 - expected.blueComponent) < 0.07 { count += 1 }
            }
        }
        return count
    }
}
