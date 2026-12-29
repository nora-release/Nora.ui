import AppKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Inline code in a body", .serialized)
struct MarkdownBodyInlineCodeTests {
    /// The pads left and right of the letters in each code background of the one line `markdown` makes, in points.
    private func pads(_ markdown: String) throws -> [(left: Double, right: Double)] {
        let size = NSSize(width: 600, height: 40)
        let view = MarkdownBodyView()
        view.frame = NSRect(origin: .zero, size: size)
        view.appearance = NSAppearance(named: .aqua)
        view.configure(attributedText: MarkdownRenderer().attributedString(from: markdown), messageID: "m", conversationID: "c", isStreaming: false, onHeightChanged: {})
        view.layoutSubtreeIfNeeded()
        let scale = 4
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
                                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        func darkness(_ x: Int, _ y: Int) -> CGFloat {
            guard let color = bitmap.colorAt(x: x, y: y) else { return 0 }
            return color.alphaComponent * (1 - color.brightnessComponent)
        }
        let columns = 0 ..< bitmap.pixelsWide
        // The bars of the letters make the line they are on the darkest.
        let row = try #require((0 ..< bitmap.pixelsHigh).max { first, second in
            columns.count { darkness($0, first) > 0.5 } < columns.count { darkness($0, second) > 0.5 }
        })
        let filled = columns.split { (bitmap.colorAt(x: $0, y: row)?.alphaComponent ?? 0) < 0.01 }
        return filled.filter { $0.count > 26 * scale }.compactMap { background in
            let ink = background.filter { darkness($0, row) > 0.5 }
            guard let first = ink.first, let last = ink.last else { return nil }
            return (Double(first - background.startIndex) / Double(scale), Double(background.endIndex - 1 - last) / Double(scale))
        }
    }

    @Test("the background leaves as much room before the letters as after them", arguments: [
        "`HHHH` 中 `HHHH` 、 `HHHH`", "中`HHHH`中`HHHH`中", "a `HHHH`, b `HHHH`. `HHHH` c",
    ])
    func standsEvenly(markdown: String) throws {
        let pads = try pads(markdown)
        #expect(pads.count == markdown.components(separatedBy: "HHHH").count - 1)
        for pad in pads {
            #expect(abs(pad.left - pad.right) <= 1 && (4 ... 8).contains(pad.left), "\(pad)")
        }
    }
}
