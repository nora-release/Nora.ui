import AppKit
import ContentKit
@testable import MarkdownKit
import Testing
import ThemeKit

@MainActor
@Suite("Markdown document cache")
struct MarkdownDocumentCacheTests {
    @Test("identical complete documents reuse parsing and preserve native formatting")
    func reusesCompleteDocument() throws {
        let renderer = MarkdownRenderer()
        let sources = ["# Title\n\n**Bold**, *italic*, `code` and [reference][target].", "- First\n- Second\n\n```text\nhello\n```"]
        let first = renderer.document(from: sources, separators: ["\n\n"], leadingSource: "[target]: https://example.com/one\n\n")
        let second = renderer.document(from: sources, separators: ["\n\n"], leadingSource: "[target]: https://example.com/one\n\n")
        #expect(renderer.documentRenderCount == 1)
        #expect(renderer.cachedDocumentCount == 1)
        #expect(first.fragments.count == second.fragments.count)
        for (original, cached) in zip(first.fragments, second.fragments) {
            #expect(comparable(original).isEqual(to: comparable(cached)))
        }
        #expect(first.footnotes.isEqual(to: second.footnotes))
        #expect(links(in: second.fragments[0]) == [URL(string: "https://example.com/one")!])
    }

    @Test("cached headings and code preserve complete paragraph and syntax attributes")
    func preservesHeadingAndCodeAttributes() throws {
        let renderer = MarkdownRenderer()
        let sources = ["## Connection failed", "```bash\nprintf 'Connection failed.\\n'\nexit 1\n```"]
        for source in sources {
            let original = renderer.document(from: [source]).fragments[0]
            let restored = renderer.document(from: [source]).fragments[0]
            #expect(comparable(original).isEqual(to: comparable(restored)))
            var paragraphs: [(NSRange, NSParagraphStyle)] = []
            original.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: original.length)) { value, range, _ in
                if let paragraph = value as? NSParagraphStyle { paragraphs.append((range, paragraph)) }
            }
            #expect(!paragraphs.isEmpty)
            for (range, paragraph) in paragraphs {
                let actual = try #require(restored.attribute(.paragraphStyle, at: range.location, effectiveRange: nil) as? NSParagraphStyle)
                #expect(actual == paragraph)
            }
        }
        #expect(renderer.documentRenderCount == sources.count)
        #expect(renderer.cachedDocumentCount == sources.count)
    }

    @Test("changing full reference context, fragment boundaries or prose cannot reuse stale parsing")
    func invalidatesChangedContext() {
        let renderer = MarkdownRenderer()
        let first = renderer.document(from: ["[label][target]"], leadingSource: "[target]: https://example.com/one\n\n")
        let next = renderer.document(from: ["[label][target]"], leadingSource: "[target]: https://example.com/two\n\n")
        #expect(links(in: first.fragments[0]) == [URL(string: "https://example.com/one")!])
        #expect(links(in: next.fragments[0]) == [URL(string: "https://example.com/two")!])
        let separate = renderer.document(from: ["Text", "# Heading"], separators: ["\n\n"])
        let inline = renderer.document(from: ["Text", "# Heading"], separators: [" "])
        #expect(separate.fragments[1].string == "Heading")
        #expect(inline.fragments.count == 2)
        let changed = renderer.document(from: ["Changed **prose**"])
        #expect(changed.fragments[0].string == "Changed prose")
        #expect(renderer.documentRenderCount == 5)
    }

    @Test("cache keys preserve Unicode source bytes rather than canonical String equivalence")
    func preservesUnicodeSource() {
        let renderer = MarkdownRenderer()
        let decomposed = "Before e\u{301} after"
        let composed = "Before é after"
        #expect(decomposed == composed)
        let first = renderer.document(from: [decomposed])
        let second = renderer.document(from: [composed])
        #expect(first.fragments[0].string.utf16.elementsEqual(decomposed.utf16))
        #expect(second.fragments[0].string.utf16.elementsEqual(composed.utf16))
        #expect(renderer.documentRenderCount == 2)
    }

    @Test("caller edits and mutable spacing cannot change a cached document")
    func isolatesCallerMutations() throws {
        let renderer = MarkdownRenderer()
        let source = "First paragraph.\n\nSecond paragraph."
        let first = renderer.document(from: [source])
        let firstText = first.fragments[0]
        let expectedText = firstText.string
        var expectedIndents: [Int: CGFloat] = [:]
        firstText.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: firstText.length)) { value, range, _ in
            if let paragraph = value as? NSParagraphStyle { expectedIndents[range.location] = paragraph.headIndent }
        }
        let originalParagraph = try #require(firstText.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        let originalIndent = originalParagraph.headIndent
        let spacing = try #require(firstText.attribute(.markdownBlockSpacing, at: 0, effectiveRange: nil) as? MarkdownBlockSpacing)
        let before = spacing.before
        spacing.before = 9_999
        firstText.enumerateAttribute(.paragraphStyle, in: NSRange(location: 0, length: firstText.length)) { value, _, _ in
            if let paragraph = value as? NSMutableParagraphStyle { paragraph.headIndent = 9_999 }
        }
        (firstText as? NSMutableAttributedString)?.replaceCharacters(in: NSRange(location: 0, length: firstText.length), with: "Overwritten")

        let second = renderer.document(from: [source])
        #expect(second.fragments[0].string == expectedText)
        let restoredParagraph = try #require(second.fragments[0].attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)
        #expect(restoredParagraph.headIndent == originalIndent)
        for (location, indent) in expectedIndents {
            #expect((second.fragments[0].attribute(.paragraphStyle, at: location, effectiveRange: nil) as? NSParagraphStyle)?.headIndent == indent)
        }
        let restoredSpacing = try #require(second.fragments[0].attribute(.markdownBlockSpacing, at: 0, effectiveRange: nil) as? MarkdownBlockSpacing)
        #expect(restoredSpacing !== spacing && restoredSpacing.before == before)
        restoredSpacing.before = 8_888
        if let mutableParagraph = restoredParagraph as? NSMutableParagraphStyle { mutableParagraph.headIndent = 8_888 }
        let third = renderer.document(from: [source])
        let thirdSpacing = try #require(third.fragments[0].attribute(.markdownBlockSpacing, at: 0, effectiveRange: nil) as? MarkdownBlockSpacing)
        #expect(thirdSpacing.before == before)
        #expect((third.fragments[0].attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.headIndent == originalIndent)
        #expect(renderer.documentRenderCount == 1)
    }

    @Test("documents with native table, Skill or footnote state keep their own layout objects")
    func bypassesMutableGraphs() throws {
        let renderer = MarkdownRenderer()
        let skill = try #require(SkillTag(label: "Research", name: "research"))
        for source in ["| Header |\n| --- |\n| Value |", skill.markdown, "Body[^note]\n\n[^note]: First note"] {
            let before = renderer.documentRenderCount
            _ = renderer.document(from: [source])
            _ = renderer.document(from: [source])
            #expect(renderer.documentRenderCount == before + 2)
        }
        #expect(renderer.cachedDocumentCount == 0)
        let first = renderer.document(from: ["Body[^note]", "[^note]: First note"])
        let changed = renderer.document(from: ["Body[^note]", "[^note]: Changed note"])
        #expect(first.footnotes.string.contains("First note"))
        #expect(changed.footnotes.string.contains("Changed note"))
        #expect(!changed.footnotes.string.contains("First note"))
        let firstCard = try #require(card(in: first.footnotes))
        let changedCard = try #require(card(in: changed.footnotes))
        #expect(firstCard !== changedCard)
    }

    @Test("a change of the app's font empties the cache and gives its room back")
    func dropsOtherFonts() {
        let renderer = MarkdownRenderer()
        _ = renderer.document(from: ["Body"])
        let length = renderer.cachedDocumentTextLength
        ThemeTypography.shared.select(.init(size: 16))
        defer { ThemeTypography.shared.select(.init()) }
        _ = renderer.document(from: ["Body"])
        #expect(renderer.documentRenderCount == 2)
        #expect(renderer.cachedDocumentCount == 1)
        #expect(renderer.cachedDocumentTextLength == length)
    }

    @Test("appearance changes retain correct prose and Vitesse colors")
    func respectsAppearance() throws {
        let renderer = MarkdownRenderer()
        let source = "Body\n\n```swift\nlet value = 1\n```"
        var colors: [NSColor] = []
        for name in [NSAppearance.Name.aqua, .darkAqua, .aqua] {
            let appearance = try #require(NSAppearance(named: name))
            var resolvedColor: NSColor?
            appearance.performAsCurrentDrawingAppearance {
                let document = renderer.document(from: [source])
                let text = document.fragments[0]
                #expect(text.string.contains("let value = 1"))
                resolvedColor = (text.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor)?.usingColorSpace(.sRGB)
            }
            colors.append(try #require(resolvedColor))
        }
        #expect(colors[0] == colors[2])
        #expect(colors[0] != colors[1])
        #expect(renderer.documentRenderCount == 2)
    }

    @Test("least recently used documents are evicted while recently read documents stay cached")
    func boundsEntryCount() {
        let renderer = MarkdownRenderer()
        for index in 0..<MarkdownRenderer.maximumCachedDocuments { _ = renderer.document(from: ["Entry \(index)"]) }
        _ = renderer.document(from: ["Entry 0"])
        let filledCount = renderer.documentRenderCount
        _ = renderer.document(from: ["New entry"])
        #expect(renderer.cachedDocumentCount == MarkdownRenderer.maximumCachedDocuments)
        _ = renderer.document(from: ["Entry 0"])
        #expect(renderer.documentRenderCount == filledCount + 1)
        _ = renderer.document(from: ["Entry 1"])
        #expect(renderer.documentRenderCount == filledCount + 2)
    }

    @Test("text budget bounds retained input and output and oversized documents do not evict useful entries")
    func boundsTextBudget() {
        let renderer = MarkdownRenderer()
        for index in 0..<6 {
            _ = renderer.document(from: ["Entry \(index) " + String(repeating: "word ", count: 7_000)])
            #expect(renderer.cachedDocumentTextLength <= MarkdownRenderer.maximumCachedDocumentTextLength)
        }
        #expect(renderer.cachedDocumentCount < 6)
        let oversized = String(repeating: "x", count: MarkdownRenderer.maximumCachedDocumentTextLength)
        let retainedCount = renderer.cachedDocumentCount
        let retainedTextLength = renderer.cachedDocumentTextLength
        _ = renderer.document(from: [oversized])
        _ = renderer.document(from: [oversized])
        #expect(renderer.cachedDocumentCount == retainedCount)
        #expect(renderer.cachedDocumentTextLength == retainedTextLength)
    }

    private func comparable(_ text: NSAttributedString) -> NSAttributedString {
        let result = NSMutableAttributedString(attributedString: text)
        result.removeAttribute(.markdownBlockSpacing, range: NSRange(location: 0, length: result.length))
        return result
    }

    private func links(in text: NSAttributedString) -> [URL] {
        var links: [URL] = []
        text.enumerateAttribute(.link, in: NSRange(location: 0, length: text.length)) { value, _, _ in
            if let url = value as? URL { links.append(url) }
        }
        return links
    }

    private func card(in text: NSAttributedString) -> MarkdownFootnoteCard? {
        var result: MarkdownFootnoteCard?
        text.enumerateAttribute(.markdownFootnoteCard, in: NSRange(location: 0, length: text.length)) { value, _, stop in
            if let card = value as? MarkdownFootnoteCard { result = card; stop.pointee = true }
        }
        return result
    }
}
