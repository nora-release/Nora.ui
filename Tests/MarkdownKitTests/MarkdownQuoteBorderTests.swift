import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Markdown quote borders", .serialized)
struct MarkdownQuoteBorderTests {
    @Test("quote borders paint the complete square four point source edge at every depth")
    func paintsSourceQuoteEdges() throws {
        _ = NSApplication.shared
        for (source, origins) in [("> Quoted.", [CGFloat(0)]), ("> > 两层 quoted\n> > second line", [CGFloat(0), 18])] {
            let view = MarkdownSelectableTextView(frame: NSRect(x: 0, y: 0, width: 240, height: 120), textContainer: nil)
            view.appearance = NSAppearance(named: .aqua)
            view.textContainerInset = NSSize(width: 1, height: 0)
            let container = try #require(view.textContainer)
            container.containerSize.width = 238
            let manager = try #require(view.layoutManager)
            view.textStorage?.setAttributedString(MarkdownRenderer().attributedString(from: source))
            manager.ensureLayout(for: container)
            var top = CGFloat.greatestFiniteMagnitude
            var bottom: CGFloat = 0
            manager.enumerateLineFragments(forGlyphRange: NSRange(location: 0, length: manager.numberOfGlyphs)) { _, used, _, _, _ in
                top = min(top, used.minY)
                bottom = max(bottom, used.maxY)
            }
            let scale: CGFloat = 2
            let colorSpace = try #require(CGColorSpace(name: CGColorSpace.sRGB))
            let context = try #require(CGContext(data: nil, width: 480, height: 240, bitsPerComponent: 8, bytesPerRow: 0,
                                                space: colorSpace,
                                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.setFillColor(NSColor.white.cgColor)
            context.fill(CGRect(x: 0, y: 0, width: 480, height: 240))
            context.translateBy(x: 0, y: 240)
            context.scaleBy(x: scale, y: -scale)
            view.effectiveAppearance.performAsCurrentDrawingAppearance {
                NSGraphicsContext.saveGraphicsState()
                NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
                view.drawMarkdownDecorations(in: view.bounds)
                NSGraphicsContext.restoreGraphicsState()
            }
            let pixels = try #require(context.data).assumingMemoryBound(to: UInt8.self)
            func isInk(x: Int, y: Int) -> Bool {
                let index = y * context.bytesPerRow + x * 4
                return pixels[index + 3] > 230 && pixels[index] < 245 && pixels[index + 1] < 245 && pixels[index + 2] < 245
            }
            for origin in origins {
                let expectedX = view.textContainerOrigin.x + origin
                var minX = context.width, minY = context.height, maxX = -1, maxY = -1
                for y in 0 ..< context.height {
                    for x in Int((expectedX - 0.5) * scale) ..< Int((expectedX + 5.5) * scale) where isInk(x: x, y: y) {
                        minX = min(minX, x); minY = min(minY, y)
                        maxX = max(maxX, x); maxY = max(maxY, y)
                    }
                }
                try #require(maxX >= minX && maxY >= minY)
                #expect(abs(CGFloat(minX) / scale - expectedX) <= 0.5)
                #expect(abs(CGFloat(maxX + 1 - minX) / scale - 4) <= 0.5)
                #expect(abs(CGFloat(minY) / scale - (view.textContainerOrigin.y + top)) <= 0.5)
                #expect(abs(CGFloat(maxY + 1) / scale - (view.textContainerOrigin.y + bottom)) <= 0.5)
                #expect(isInk(x: minX, y: minY + 1))
                #expect(isInk(x: maxX, y: minY + 1))
            }
            #expect(view.string.contains("quoted") || view.string.contains("Quoted"))
        }
    }
}
