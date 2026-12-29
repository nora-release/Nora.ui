import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("A rule")
struct MarkdownRuleTests {
    /// How many rows of a drawn document hold ink over a quarter of its width or more, as no short word does.
    private func rules(_ source: String) throws -> Int {
        let view = MarkdownDocumentView(frame: NSRect(x: 0, y: 0, width: 200, height: 240))
        view.appearance = NSAppearance(named: .aqua)
        view.configure(source: source)
        view.layoutSubtreeIfNeeded()
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 400, pixelsHigh: 480, bitsPerSample: 8, samplesPerPixel: 4,
                                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = view.bounds.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        let inked = (0 ..< bitmap.pixelsHigh).map { y in
            (0 ..< bitmap.pixelsWide).count { (bitmap.colorAt(x: $0, y: y)?.alphaComponent ?? 0) > 0.05 } > bitmap.pixelsWide / 4
        }
        return zip([false] + inked, inked).count { !$0 && $1 }
    }

    @Test("is drawn wherever it stands", arguments: [
        ("a\n\nb", 0), ("a\n\n---\n\nb", 1), ("---", 1), ("---\n\nb", 1), ("a\n\n---", 1), ("# a\n\n---\n\n- b", 1), ("a\n\n---\n\nb\n\n---\n\nc", 2),
        ("> a\n>\n> ---\n>\n> b", 1),
    ])
    func isDrawn(source: String, count: Int) throws {
        #expect(try rules(source) == count)
    }
}
