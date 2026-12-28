import CoreImage
import SwiftUI
import Testing
@testable import NoraUI

struct QRCodeTests {
    @Test func darkSquaresThatTouchAreOneBar() {
        let matrix = QRCodeMatrix(rows: [[true, true, true], [false, true, false], [true, false, true]])
        #expect(matrix.bars() == [
            CGRect(x: 0, y: 0, width: 3, height: 1), CGRect(x: 1, y: 1, width: 1, height: 1),
            CGRect(x: 0, y: 2, width: 1, height: 1), CGRect(x: 2, y: 2, width: 1, height: 1),
        ])
        // The middle square is left out.
        #expect(matrix.bars(hole: 1).count == 3)
    }

    @Test func aCodeHasItsThreeCornersAndNoEdge() throws {
        let matrix = try #require(QRCodeMatrix("x", level: .medium))
        #expect(matrix.count == 21)
        let top = matrix.bars().filter { $0.minY == 0 }
        #expect(top.first == CGRect(x: 0, y: 0, width: 7, height: 1))
        #expect(top.last == CGRect(x: 14, y: 0, width: 7, height: 1))
        #expect(matrix.bars().contains(CGRect(x: 0, y: 20, width: 7, height: 1)))
    }

    @Test func aHoleIsOddAndCoversTheIcon() {
        for count in stride(from: 21, through: 177, by: 4) {
            let hole = QRCodeMatrix.hole(count, ratio: 0.22)
            #expect(hole % 2 == 1)
            #expect(CGFloat(hole) >= CGFloat(count) * 0.22)
        }
    }

    @Test func aValueTooLongHasNoCode() {
        #expect(QRCodeMatrix(String(repeating: "x", count: 5000), level: .medium) == nil)
    }

    /// Reads what is drawn, as a phone does.
    @MainActor private func read(_ code: some View) throws -> String? {
        let renderer = ImageRenderer(content: code)
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        return detector?.features(in: CIImage(cgImage: image)).compactMap { ($0 as? CIQRCodeFeature)?.messageString }.first
    }

    @MainActor @Test func whatIsDrawnReads() throws {
        let link = "https://github.com/nora-release"
        #expect(try read(QRCode(link)) == link)
        #expect(try read(QRCode(link, size: 97)) == link)
        #expect(try read(QRCode(link) { Color.red }) == link)
        #expect(try read(QRCode("你好，Nora 🌙")) == "你好，Nora 🌙")
        let long = String(repeating: "Nora ", count: 80)
        #expect(try read(QRCode(long, size: 320) { Color.red }) == long)
    }

    @MainActor @Test func anIconStandsInTheMiddleAndTheRestIsClear() throws {
        func middle(_ code: some View) throws -> NSColor {
            let image = try #require(ImageRenderer(content: code).cgImage)
            return try #require(NSBitmapImageRep(cgImage: image).colorAt(x: image.width / 2, y: image.height / 2)?.usingColorSpace(.sRGB))
        }
        let color = try middle(QRCode("https://github.com/nora-release") { Color(.sRGB, red: 1, green: 0, blue: 0) })
        #expect(color.redComponent > 0.9 && color.greenComponent < 0.3)
    }
}
