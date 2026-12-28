import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Drawing letters in flight", .serialized)
struct MarkdownArrivingGlyphsTests {
    private static let size = NSSize(width: 160, height: 60)

    /// How dark each pixel is, at two pixels a point, of `text` with its last letters in flight.
    private func draw(_ text: String, after settled: String, with effect: StreamEffect.Kind) throws -> [[UInt8]] {
        StreamTuning.current.code.effect = effect
        defer { StreamTuning.current = .defaults }
        let view = MarkdownSelectableTextView()
        view.frame = NSRect(origin: .zero, size: Self.size)
        view.appearance = NSAppearance(named: .aqua)
        view.drawsBackground = false
        let glyphs = MarkdownArrivingGlyphs(.code)
        glyphs.appearance = try #require(view.appearance)
        (view.layoutManager as? MarkdownTextLayoutManager)?.streamGlyphs = glyphs
        glyphs.update(settled, animate: false)
        glyphs.update(text, animate: true)
        view.textStorage?.setAttributedString(NSAttributedString(string: text, attributes: [
            .font: NSFont.monospacedSystemFont(ofSize: 20, weight: .regular), .foregroundColor: NSColor.black,
        ]))
        let (width, height) = (Int(Self.size.width) * 2, Int(Self.size.height) * 2)
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height, bitsPerSample: 8, samplesPerPixel: 4,
                                                   hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = Self.size
        view.cacheDisplay(in: view.bounds, to: bitmap)
        return (0 ..< height).map { y in (0 ..< width).map { x in UInt8((bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) * 255) } }
    }

    private func rows(_ image: [[UInt8]]) -> [Int] { image.indices.filter { image[$0].contains { $0 > 40 } } }

    @Test("stand-ins and pixels stand upright on the baseline", arguments: [StreamEffect.Kind.decode, .pixelTrail])
    func upright(effect: StreamEffect.Kind) throws {
        let plain = try #require(rows(draw("HHHHHH", after: "", with: .none)).last)
        let arriving = rows(try draw("HHHHHH", after: "", with: effect))
        #expect(!arriving.isEmpty)
        // No stand-in or H reaches below the baseline.
        #expect(try #require(arriving.last) <= plain + 3)
    }

    @Test("letters that have settled are drawn as they are", arguments: StreamEffect.Kind.allCases)
    func settledAlike(effect: StreamEffect.Kind) throws {
        let plain = try draw("HHHHHHHHHHHH", after: "HHHHHH", with: .none)
        let arriving = try draw("HHHHHHHHHHHH", after: "HHHHHH", with: effect)
        // The settled half, short of its last letter, over which shed pixels may drift.
        for row in plain.indices { #expect(plain[row].prefix(100) == arriving[row].prefix(100)) }
        if effect != .none { #expect(plain != arriving) }
    }

    @Test("a letter is made of blocks, a space of none")
    func blocks() {
        let font = NSFont.systemFont(ofSize: 14)
        for character in ["a", "W", "i", "你", ".", "g"] as [Character] {
            for side in [1.5, 2.5] { #expect(!MarkdownPixelGlyphs.blocks(of: character, font: font, side: side).isEmpty, "\(character)") }
        }
        #expect(MarkdownPixelGlyphs.blocks(of: " ", font: font, side: 2.5).isEmpty)
        #expect(MarkdownPixelGlyphs.blocks(of: "g", font: font, side: 1.5).contains { $0.row < 0 })
        #expect(!MarkdownPixelGlyphs.blocks(of: "H", font: font, side: 1.5).contains { $0.row < 0 })
    }
}
