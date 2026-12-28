import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

/// How much of a code can be lost and it still reads: about 7, 15, 25 and 30 percent.
public enum QRCodeErrorLevel: String, CaseIterable, Sendable {
    case low = "L"
    case medium = "M"
    case quartile = "Q"
    case high = "H"
}

/// A code's squares, dark or not, row by row from the top.
struct QRCodeMatrix: Equatable {
    /// Squares along a side.
    let count: Int
    private let dark: [Bool]

    /// Nil when the value is too long for a code.
    init?(_ value: String, level: QRCodeErrorLevel) {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(value.utf8)
        filter.correctionLevel = level.rawValue
        guard let image = filter.outputImage else { return nil }
        // It comes as one pixel a square, with a light square's edge all round.
        let bounds = image.extent.insetBy(dx: 1, dy: 1).integral
        let side = Int(bounds.width)
        guard side > 0 else { return nil }
        var pixels = [UInt8](repeating: 255, count: side * side * 4)
        CIContext(options: [.useSoftwareRenderer: true, .workingColorSpace: NSNull()]).render(
            image, toBitmap: &pixels, rowBytes: side * 4, bounds: bounds, format: .RGBA8, colorSpace: nil
        )
        count = side
        dark = (0 ..< side * side).map { pixels[$0 * 4] < 128 }
    }

    init(rows: [[Bool]]) {
        count = rows.count
        dark = rows.flatMap(\.self)
    }

    /// The dark squares of each row joined where they touch, leaving out the middle `hole` squares.
    func bars(hole: Int = 0) -> [CGRect] {
        let start = (count - hole) / 2
        let middle = start ..< start + hole
        var bars: [CGRect] = []
        for y in 0 ..< count {
            var x = 0
            while x < count {
                let from = x
                while x < count, dark[y * count + x], !(middle.contains(x) && middle.contains(y)) { x += 1 }
                if x > from { bars.append(CGRect(x: from, y: y, width: x - from, height: 1)) } else { x += 1 }
            }
        }
        return bars
    }

    /// How many squares across an icon needs left out: an odd number, which stands in the middle.
    static func hole(_ count: Int, ratio: CGFloat) -> Int {
        Int((CGFloat(count) * ratio).rounded(.up)) | 1
    }
}
