import AppKit
import SwiftUI
import Testing
@testable import NoraUI

@MainActor
@Suite("Badge")
struct BadgeTests {
    @Test("a number hides at zero unless showZero and caps at overflowCount")
    func countLabels() {
        #expect(BadgeCount.number(5).label(overflowCount: 99, showZero: false) == "5")
        #expect(BadgeCount.number(128).label(overflowCount: 99, showZero: false) == "99+")
        #expect(BadgeCount.number(99).label(overflowCount: 99, showZero: false) == "99")
        #expect(BadgeCount.number(0).label(overflowCount: 99, showZero: false) == nil)
        #expect(BadgeCount.number(0).label(overflowCount: 99, showZero: true) == "0")
        #expect(BadgeCount.text("new").label(overflowCount: 99, showZero: false) == "new")
    }

    @Test("takes LobeHub UI's defaults")
    func defaults() {
        let badge = Badge(count: 5) { SwiftUI.Text("x") }
        #expect(badge.overflowCount == 99)
        #expect(!badge.showZero)
        #expect(badge.size == .default)
        #expect(badge.offset == .zero)
        #expect(BadgeSize.default.height == 18)
        #expect(BadgeSize.small.height == 14)
    }

    @Test("a pill's label is in its middle", arguments: BadgeSize.allCases, ["A", "0", "8"])
    func centredLabel(size: BadgeSize, label: String) throws {
        let view = NSHostingView(rootView: BadgePill(label: label, size: size, color: .black, textColor: .white))
        view.frame = NSRect(origin: .zero, size: view.fittingSize)
        view.layoutSubtreeIfNeeded()
        let image = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: image)
        // Where the white is, weighed, in points from the middle.
        var (weight, right, down) = (0.0, 0.0, 0.0)
        for y in 0 ..< image.pixelsHigh {
            for x in 0 ..< image.pixelsWide {
                guard let color = image.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB) else { continue }
                let white = color.redComponent * color.alphaComponent
                weight += white
                right += white * ((Double(x) + 0.5) / Double(image.pixelsWide) - 0.5) * view.bounds.width
                down += white * ((Double(y) + 0.5) / Double(image.pixelsHigh) - 0.5) * view.bounds.height
            }
        }
        try #require(weight > 0)
        #expect(abs(right / weight) < 0.1)
        #expect(abs(down / weight) < 0.25)
    }

    @Test("a pill is as wide as its label however little room its corner offers", arguments: BadgeSize.allCases)
    func pillWidth(size: BadgeSize) {
        func width(_ label: String) -> CGFloat {
            let pill = NSHostingController(rootView: BadgePill(label: label, size: size, color: nil))
            let shown = pill.sizeThatFits(in: CGSize(width: 14, height: 14))
            #expect(shown.height == size.height)
            return shown.width
        }
        #expect(width("5") >= size.height)
        #expect(width("24") > width("5"))
        #expect(width("99+") > width("24"))
    }

    @Test("a pill or dot is centred on its content's corner, and a mini one grows away from it")
    func corner() throws {
        let dot = try pillFrame(Badge(dot: true, color: Self.red) { Self.square })
        #expect(abs(dot.midX - 40) <= 0.5)
        #expect(abs(dot.midY) <= 0.5)
        let count = try pillFrame(Badge(count: 128, color: Self.red) { Self.square })
        #expect(abs(count.midX - 40) <= 0.5)
        #expect(abs(count.midY) <= 0.5)
        for number in [5, 128] {
            let mini = try pillFrame(Badge(count: .number(number), size: .mini, color: Self.red) { Self.square })
            #expect(abs(mini.minX - 34) <= 0.5)
            #expect(abs(mini.midY) <= 0.5)
        }
    }

    private static let red = Color(red: 1, green: 0, blue: 0)
    private static var square: some View {
        Color.clear.frame(width: 40, height: 40)
    }

    /// Where the red pill is drawn, from the top-left corner of the badge's content.
    private func pillFrame(_ badge: some View) throws -> CGRect {
        let margin: CGFloat = 30, scale: CGFloat = 2
        let renderer = ImageRenderer(content: badge.padding(margin))
        renderer.scale = scale
        let image = try #require(renderer.cgImage)
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let context = try #require(CGContext(
            data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        var frame = CGRect.null
        for y in 0 ..< image.height {
            for x in 0 ..< image.width {
                let index = (y * image.width + x) * 4
                guard pixels[index] > 200, pixels[index + 1] < 90, pixels[index + 2] < 90 else { continue }
                frame = frame.union(CGRect(x: x, y: y, width: 1, height: 1))
            }
        }
        return CGRect(
            x: frame.minX / scale - margin, y: frame.minY / scale - margin,
            width: frame.width / scale, height: frame.height / scale
        )
    }

    @Test("status or text with no content is a status dot; a count is a pill")
    func modes() {
        #expect(Badge(status: .success).isStatus)
        #expect(Badge(text: "Custom").isStatus)
        #expect(!Badge(count: 3).isStatus)
        #expect(Badge(count: 3).pill == .some("3"))
        #expect(Badge(dot: true).pill == .some(nil))
        #expect(Badge(count: 0).pill == nil)
        #expect(Badge(count: 0) { SwiftUI.Text("x") }.pill == nil)
    }
}
