import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("HTML fragments in native documents", .serialized)
struct MarkdownHTMLFragmentTests {
    @Test("short headings and paragraphs render at natural height with transparent theme text", .timeLimit(.minutes(1)))
    func rendersNaturalFragments() async throws {
        let renderer = MarkdownRichContentRenderer()
        for dark in [false, true] {
            let appearance = try #require(NSAppearance(named: dark ? .darkAqua : .aqua))
            for body in ["<h1 align='center'>Nora</h1>", "<p align='center'>A native assistant for your Mac.</p>"] {
                let content = RichContent(id: "fragment", kind: .html,
                                                  source: "<!doctype html><html><body>" + body + "</body></html>",
                                                  htmlPresentation: .fragment)
                let result = try await renderer.render(content, width: 460, appearance: appearance)
                #expect(result.size.width == 460)
                #expect(result.size.height > 15 && result.size.height < 120)
                let data = try #require(result.image.tiffRepresentation)
                let bitmap = try #require(NSBitmapImageRep(data: data))
                #expect(bitmap.colorAt(x: 0, y: 0)?.alphaComponent == 0)
                var readablePixels = 0
                for y in 0..<bitmap.pixelsHigh {
                    for x in 0..<bitmap.pixelsWide {
                        guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB), color.alphaComponent > 0.8 else { continue }
                        let luminance = color.redComponent * 0.2126 + color.greenComponent * 0.7152 + color.blueComponent * 0.0722
                        if dark ? luminance > 0.8 : luminance < 0.1 { readablePixels += 1 }
                    }
                }
                #expect(readablePixels > 100, "Fragment text must follow the document's appearance")
            }
        }
    }

    @Test("HTML documents keep their white canvas and do not share fragment snapshots", .timeLimit(.minutes(1)))
    func separatesDocumentSnapshots() async throws {
        let renderer = MarkdownRichContentRenderer()
        let appearance = try #require(NSAppearance(named: .darkAqua))
        let document = RichContent(id: "same", kind: .html, source: "<!doctype html><html><body><h1>Nora</h1></body></html>")
        #expect(document.htmlPresentation == .document)
        var fragment = document
        fragment.htmlPresentation = .fragment
        let renderedDocument = try await renderer.render(document, width: 460, appearance: appearance)
        let renderedFragment = try await renderer.render(fragment, width: 460, appearance: appearance)
        #expect(renderedDocument.image !== renderedFragment.image)
        let data = try #require(renderedDocument.image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: data))
        let canvas = try #require(bitmap.colorAt(x: 0, y: 0)?.usingColorSpace(.sRGB))
        #expect(canvas.alphaComponent > 0.99)
        #expect(canvas.redComponent > 0.95 && canvas.greenComponent > 0.95 && canvas.blueComponent > 0.95)
        let cachedDocument = try await renderer.render(document, width: 460, appearance: appearance)
        #expect(cachedDocument.image === renderedDocument.image)
        let cachedFragment = try await renderer.render(fragment, width: 460, appearance: appearance)
        #expect(cachedFragment.image === renderedFragment.image)
    }

    @Test("fragment views have natural height without chat controls and document views retain the 400pt card")
    func keepsPresentationBoundaries() async throws {
        _ = NSApplication.shared
        let changes = AsyncStream<Void>.makeStream()
        var iterator = changes.stream.makeAsyncIterator()
        defer { changes.continuation.finish() }
        let view = MarkdownRichContentView { _, width, _ in
            .init(image: NSImage(size: NSSize(width: width, height: 60)), size: NSSize(width: width, height: 60))
        }
        defer { view.invalidate() }
        let appearance = try #require(NSAppearance(named: .darkAqua))
        var content = RichContent(id: "same", kind: .html, source: "<!doctype html><html><body><h1>Nora</h1></body></html>", htmlPresentation: .fragment)
        view.configure(content: content, width: 460, appearance: appearance, onHeightChanged: { changes.continuation.yield(()) })
        #expect(view.measuredHeight(width: 460) < 100)
        _ = await iterator.next()
        #expect(view.measuredHeight(width: 460) == 60)
        #expect(!view.isShowingSource && !view.isLoadingPreview)
        #expect(view.layer?.backgroundColor == nil && view.layer?.cornerRadius == 0)
        let buttons = descendants(view).compactMap { $0 as? NSButton }
        let copy = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.rich.copy.same" })
        let download = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.rich.download.same" })
        let preview = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.rich.preview.same" })
        #expect(copy.isHiddenOrHasHiddenAncestor && download.isHiddenOrHasHiddenAncestor && preview.isHiddenOrHasHiddenAncestor)
        content.htmlPresentation = .document
        view.configure(content: content, width: 460, appearance: appearance, onHeightChanged: { changes.continuation.yield(()) })
        _ = await iterator.next()
        #expect(view.measuredHeight(width: 460) == 400)
        #expect(!copy.isHiddenOrHasHiddenAncestor && !download.isHiddenOrHasHiddenAncestor && !preview.isHiddenOrHasHiddenAncestor)
        #expect(view.layer?.backgroundColor != nil && view.layer?.cornerRadius == 8)
        content.htmlPresentation = .fragment
        view.configure(content: content, width: 460, appearance: appearance, onHeightChanged: { changes.continuation.yield(()) })
        _ = await iterator.next()
        #expect(view.measuredHeight(width: 460) == 60 && view.layer?.backgroundColor == nil)
    }

    @Test("unwrapped document fragments are previewed instead of forced into source mode")
    func rendersRawFragment() async throws {
        let changes = AsyncStream<Void>.makeStream()
        var iterator = changes.stream.makeAsyncIterator()
        defer { changes.continuation.finish() }
        let view = MarkdownRichContentView { content, width, _ in
            #expect(content.source == "<p>Nora</p>")
            return .init(image: NSImage(size: NSSize(width: width, height: 24)), size: NSSize(width: width, height: 24))
        }
        defer { view.invalidate() }
        view.configure(content: .init(id: "raw", kind: .html, source: "<p>Nora</p>", htmlPresentation: .fragment), width: 460,
                       appearance: try #require(NSAppearance(named: .aqua)), onHeightChanged: { changes.continuation.yield(()) })
        _ = await iterator.next()
        #expect(!view.isShowingSource && view.measuredHeight(width: 460) == 24)
    }

    private func descendants(_ view: NSView) -> [NSView] { view.subviews.flatMap { [$0] + descendants($0) } }
}
