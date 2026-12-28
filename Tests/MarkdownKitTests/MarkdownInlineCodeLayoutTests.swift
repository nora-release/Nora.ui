import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Inline code spacing")
struct MarkdownInlineCodeLayoutTests {
    @Test("inline code reserves real spacing beside Chinese and composed Unicode without adding copy characters")
    func separatesAdjacentGlyphs() throws {
        for (prefix, code) in [("你好", "value"), ("🙂", "value"), ("👨‍👩‍👧‍👦", "value"), ("e\u{0301}", "value"), ("你好", "👩🏽‍💻"), ("你好", "e\u{0301}")] {
            for width in [232.0, 320.0] {
                let plainText = prefix + code + "世界"
                let rendered = MarkdownRenderer().attributedString(from: prefix + "`" + code + "`世界")
                #expect(rendered.string.utf16.elementsEqual(plainText.utf16))
                let range = (plainText as NSString).range(of: code)
                let font = try #require(rendered.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont)
                #expect(abs(font.xHeight - 12.25 * 0.5263671875) < 0.01)
                let logicalSize = try #require(rendered.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat)
                #expect(logicalSize == 12.25)
                let metrics = MarkdownInlineCodeMetrics(pointSize: logicalSize)
                let actual = probe(rendered, width: width)
                let baselineText = NSMutableAttributedString(attributedString: rendered)
                let previous = (plainText as NSString).rangeOfComposedCharacterSequence(at: range.location - 1)
                let last = (plainText as NSString).rangeOfComposedCharacterSequence(at: NSMaxRange(range) - 1)
                baselineText.addAttribute(.kern, value: CGFloat(0.28), range: previous)
                baselineText.addAttribute(.kern, value: CGFloat(0.28), range: last)
                let baseline = probe(baselineText, width: width)
                let actualStart = glyphPosition(forCharacter: range.location, in: actual)
                let baselineStart = glyphPosition(forCharacter: range.location, in: baseline)
                #expect(abs(actualStart.x - baselineStart.x - metrics.boundarySpacing) < 0.01)
                let nextStart = glyphPosition(forCharacter: NSMaxRange(range), in: actual)
                let baselineNext = glyphPosition(forCharacter: NSMaxRange(range), in: baseline)
                #expect(abs(nextStart.x - baselineNext.x - metrics.boundarySpacing * 2) < 0.01)
                let frames = backgroundFrames(for: range, in: actual, metrics: metrics)
                let frame = try #require(frames.first)
                let leftInk = inkBounds(for: previous, in: actual)
                let rightRange = (plainText as NSString).rangeOfComposedCharacterSequence(at: NSMaxRange(range))
                let rightInk = inkBounds(for: rightRange, in: actual)
                #expect(frame.minX > leftInk.maxX)
                #expect(frame.maxX < rightInk.minX)
                #expect(frame.minX >= 0)
                #expect(frame.maxX <= width)
                actual.view.setSelectedRange(range)
                #expect(actual.view.selectedText?.utf16.elementsEqual(code.utf16) == true)

                let appliedAgain = NSMutableAttributedString(attributedString: rendered)
                MarkdownInlineCodeLayout.apply(to: appliedAgain)
                let repeated = probe(appliedAgain, width: width)
                #expect(glyphPosition(forCharacter: range.location, in: repeated) == actualStart)
                #expect(glyphPosition(forCharacter: NSMaxRange(range), in: repeated) == nextStart)
            }
        }
    }

    @Test("a paragraph beginning with inline code reserves its leading inset")
    func reservesParagraphStart() throws {
        let rendered = MarkdownRenderer().attributedString(from: "`value`你好")
        let range = (rendered.string as NSString).range(of: "value")
        let logicalSize = try #require(rendered.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat)
        let metrics = MarkdownInlineCodeMetrics(pointSize: logicalSize)
        for width in [232.0, 320.0] {
            let actual = probe(rendered, width: width)
            let position = glyphPosition(forCharacter: 0, in: actual)
            #expect(abs(position.x - metrics.boundarySpacing) < 0.01)
            let frame = try #require(backgroundFrames(for: range, in: actual, metrics: metrics).first)
            #expect(abs(frame.minX - metrics.margin - 0.5) < 0.01)
            #expect(frame.maxX <= width)
            actual.view.setSelectedRange(NSRange(location: 0, length: rendered.length))
            #expect(actual.view.selectedText == "value你好")
        }
    }

    @Test("wrapped inline code backgrounds stay inside narrow columns and avoid adjacent body ink")
    func confinesWrappedBackgrounds() throws {
        let code = String(repeating: "x", count: 50)
        for prefix in ["你好", String(repeating: "文", count: 14)] {
            let rendered = MarkdownRenderer().attributedString(from: prefix + "`" + code + "`世界")
            let range = (rendered.string as NSString).range(of: code)
            let logicalSize = try #require(rendered.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat)
            let metrics = MarkdownInlineCodeMetrics(pointSize: logicalSize)
            for width in [232.0, 320.0] {
                let actual = probe(rendered, width: width)
                let frames = backgroundFrames(for: range, in: actual, metrics: metrics)
                #expect(frames.count > 1)
                for frame in frames {
                    #expect(frame.minX >= 0)
                    #expect(frame.maxX <= width)
                    #expect(frame.width > 0)
                    for index in 0 ..< actual.manager.numberOfGlyphs {
                        let character = actual.manager.characterIndexForGlyph(at: index)
                        guard !NSLocationInRange(character, range), let ink = inkBounds(forGlyph: index, in: actual) else { continue }
                        #expect(!frame.intersects(ink))
                    }
                }
                actual.view.setSelectedRange(range)
                #expect(actual.view.selectedText == code)
                #expect(actual.storage.string == prefix + code + "世界")
            }
        }
    }

    @Test("a word-wrapped inline box ends at its last space instead of filling the rest of the line")
    func leavesUnusedLineEndUnpainted() throws {
        let source = "Before: `inline code` after"
        let rendered = MarkdownRenderer().attributedString(from: source)
        let range = (rendered.string as NSString).range(of: "inline code")
        let logicalSize = try #require(rendered.attribute(.markdownInlineCodeFontSize, at: range.location, effectiveRange: nil) as? CGFloat)
        let metrics = MarkdownInlineCodeMetrics(pointSize: logicalSize)
        let unwrapped = probe(rendered, width: 1000)
        let continuation = (rendered.string as NSString).range(of: "code")
        let wordStart = glyphPosition(forCharacter: continuation.location, in: unwrapped).x
        let wordEnd = glyphPosition(forCharacter: NSMaxRange(continuation), in: unwrapped).x
        let width = (wordStart + wordEnd) * 0.5
        let wrapped = probe(rendered, width: width)
        let glyphs = wrapped.manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        let fragments = MarkdownInlineCodeLayout.fragments(for: glyphs, in: wrapped.manager, container: wrapped.container)
        #expect(fragments.count == 2)
        let first = try #require(fragments.first)
        let last = try #require(fragments.last)
        let firstCharacters = wrapped.manager.characterRange(forGlyphRange: first.glyphRange, actualGlyphRange: nil)
        #expect((rendered.string as NSString).substring(with: firstCharacters) == "inline ")
        let frames = backgroundFrames(for: range, in: wrapped, metrics: metrics)
        let firstBackground = try #require(frames.first)
        #expect(firstBackground.maxX < width - 10)
        #expect(abs(firstBackground.maxX - first.enclosingRect.maxX) < 0.01)
        #expect(first.isFirst && !first.isLast)
        #expect(!last.isFirst && last.isLast)
        #expect(abs(first.enclosingRect.maxX - wordStart) < 0.01)
        wrapped.view.setSelectedRange(range)
        #expect(wrapped.view.selectedText == "inline code")
        #expect(wrapped.storage.string == unwrapped.storage.string)
    }

    @Test("wrapped inline decoration reserves horizontal padding only at the logical boundaries")
    func slicesHorizontalDecoration() {
        let metrics = MarkdownInlineCodeMetrics(pointSize: 12.25)
        let bounds = NSRect(x: 30, y: 0, width: 50, height: 25.2)
        let first = metrics.backgroundRect(for: bounds, containerWidth: 200, isFirstFragment: true, isLastFragment: false)
        let middle = metrics.backgroundRect(for: bounds, containerWidth: 200, isFirstFragment: false, isLastFragment: false)
        let last = metrics.backgroundRect(for: bounds, containerWidth: 200, isFirstFragment: false, isLastFragment: true)
        #expect(abs(bounds.minX - first.minX - metrics.padding - 0.5) < 0.01)
        #expect(first.maxX == bounds.maxX)
        #expect(middle.minX == bounds.minX)
        #expect(middle.maxX == bounds.maxX)
        #expect(last.minX == bounds.minX)
        #expect(abs(bounds.maxX - last.maxX - metrics.margin - 0.5) < 0.01)
        #expect(first.minY == last.minY)
        #expect(first.height == last.height)
    }

    private struct Probe {
        let storage: NSTextStorage
        let manager: NSLayoutManager
        let container: NSTextContainer
        let recorder: FontRecorder
        let view: MarkdownSelectableTextView
    }

    private func probe(_ text: NSAttributedString, width: CGFloat) -> Probe {
        let storage = NSTextStorage(attributedString: text)
        let manager = NSLayoutManager()
        manager.backgroundLayoutEnabled = false
        let recorder = FontRecorder()
        manager.delegate = recorder
        let container = NSTextContainer(containerSize: NSSize(width: width, height: 10000))
        container.lineFragmentPadding = 0
        manager.addTextContainer(container)
        storage.addLayoutManager(manager)
        let view = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: width, height: 10000), textContainer: container)
        manager.ensureLayout(for: container)
        return Probe(storage: storage, manager: manager, container: container, recorder: recorder, view: view)
    }

    private func glyphPosition(forCharacter character: Int, in probe: Probe) -> NSPoint {
        let glyph = probe.manager.glyphIndexForCharacter(at: character)
        let line = probe.manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        let location = probe.manager.location(forGlyphAt: glyph)
        return NSPoint(x: line.minX + location.x, y: line.minY + location.y)
    }

    private func backgroundFrames(for range: NSRange, in probe: Probe, metrics: MarkdownInlineCodeMetrics) -> [NSRect] {
        let glyphs = probe.manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        return MarkdownInlineCodeLayout.fragments(for: glyphs, in: probe.manager, container: probe.container).map { fragment in
            metrics.backgroundRect(for: fragment.enclosingRect, containerWidth: probe.container.containerSize.width, isFirstFragment: fragment.isFirst, isLastFragment: fragment.isLast)
        }
    }

    private func inkBounds(for range: NSRange, in probe: Probe) -> NSRect {
        let glyphs = probe.manager.glyphRange(forCharacterRange: range, actualCharacterRange: nil)
        return (glyphs.location ..< NSMaxRange(glyphs)).compactMap { inkBounds(forGlyph: $0, in: probe) }.reduce(NSRect.null) { $0.union($1) }
    }

    private func inkBounds(forGlyph glyph: Int, in probe: Probe) -> NSRect? {
        let properties = probe.manager.propertyForGlyph(at: glyph)
        guard !properties.contains(.null), !properties.contains(.controlCharacter),
              let font = probe.recorder.fonts[glyph] else { return nil }
        let line = probe.manager.lineFragmentRect(forGlyphAt: glyph, effectiveRange: nil)
        let location = probe.manager.location(forGlyphAt: glyph)
        let ink = font.boundingRect(forGlyph: probe.manager.glyph(at: glyph))
        guard !ink.isEmpty else { return nil }
        return NSRect(x: line.minX + location.x + ink.minX, y: line.minY + location.y - ink.maxY, width: ink.width, height: ink.height)
    }

    @MainActor
    private final class FontRecorder: NSObject, @preconcurrency NSLayoutManagerDelegate {
        var fonts: [Int: NSFont] = [:]

        func layoutManager(
            _: NSLayoutManager,
            shouldGenerateGlyphs _: UnsafePointer<CGGlyph>,
            properties _: UnsafePointer<NSLayoutManager.GlyphProperty>,
            characterIndexes _: UnsafePointer<Int>,
            font: NSFont,
            forGlyphRange range: NSRange
        ) -> Int {
            for index in range.location ..< NSMaxRange(range) { fonts[index] = font }
            return 0
        }
    }
}
