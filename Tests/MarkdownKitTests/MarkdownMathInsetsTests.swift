import AppKit
import ContentKit
@testable import MarkdownKit
import Testing
import ThemeKit
import WebKit

@MainActor
@Suite("Native formula placement", .serialized)
struct MarkdownMathInsetsTests {
    @Test("formula images are transparent and their TextKit attachment uses the actual baseline")
    func alignsMathBaseline() async throws {
        let renderer = MarkdownRichContentRenderer()
        let appearance = try #require(NSAppearance(named: .aqua))
        let content = RichContent(id: "inline", kind: .math, source: #"\frac{a+b}{2}"#, isInline: true)
        let rendered = try await renderer.render(content, width: 420, appearance: appearance)
        #expect(renderer.htmlRenderer == nil)
        let baseline = try #require(rendered.baselineOffset)
        let marker = MarkdownRichAttachment(content: content, size: rendered.size, baselineOffset: baseline)
        marker.prepare(width: 420)
        #expect(marker.attachmentCell?.cellBaselineOffset().y == baseline)
        #expect(baseline < -3)
        marker.prepare(width: rendered.size.width / 2)
        #expect(abs((marker.attachmentCell?.cellBaselineOffset().y ?? 0) - baseline / 2) < 0.01)
        let bitmap = try #require(rendered.image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        #expect(bitmap.colorAt(x: 0, y: 0)?.alphaComponent == 0)
    }

    @Test("a formula is drawn in the text colour of the theme it is shown in")
    func followsAppearance() async throws {
        let renderer = MarkdownRichContentRenderer()
        let content = RichContent(id: "ink", kind: .math, source: "x^2+1")
        for (name, palette) in [(NSAppearance.Name.aqua, Theme.current.light), (.darkAqua, Theme.current.dark)] {
            let appearance = try #require(NSAppearance(named: name))
            let rendered = try await renderer.render(content, width: 420, appearance: appearance)
            let bitmap = try #require(NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(rendered.size.width * 2), pixelsHigh: Int(rendered.size.height * 2),
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
            ))
            bitmap.size = rendered.size
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
            rendered.image.draw(in: NSRect(origin: .zero, size: rendered.size))
            NSGraphicsContext.restoreGraphicsState()
            let ink = (0 ..< bitmap.pixelsHigh).flatMap { y in (0 ..< bitmap.pixelsWide).compactMap { bitmap.colorAt(x: $0, y: y) } }
                .filter { $0.alphaComponent > 0.95 }
                .compactMap { $0.usingColorSpace(.sRGB)?.redComponent }
            #expect(!ink.isEmpty)
            #expect(abs(ink.reduce(0, +) / CGFloat(max(1, ink.count)) - palette.content.text.red) < 0.05)
        }
    }

    @Test("HTML with formula-like CSS remains isolated and has no injected math padding")
    func preservesHTMLLayout() async throws {
        let renderer = MarkdownRichContentRenderer()
        let appearance = try #require(NSAppearance(named: .aqua))
        let rendered = try await renderer.render(.init(id: "html-insets", kind: .html, source: "<div class='katex-html' style='width:80px;height:20px;background:#222'>HTML</div>"), width: 420, appearance: appearance)
        #expect(rendered.size.height == 20)
        let webView = try #require(renderer.htmlRenderer).webView
        #expect(try await webView.evaluateJavaScript("getComputedStyle(document.querySelector('.katex-html')).paddingTop") as? String == "0px")
        #expect(try await webView.evaluateJavaScript("typeof window.katex + ':' + typeof window.mermaid") as? String == "undefined:undefined")
    }
}
