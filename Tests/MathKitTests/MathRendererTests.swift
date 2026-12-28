import AppKit
import Testing
@testable import MathKit

@MainActor
@Suite("Formula rendering", .serialized)
struct MathRendererTests {
    @Test("fractions, limits and matrices produce visible transparent native images",
          arguments: [#"\frac{a+b}{2}"#, #"\sum_{n=1}^{\infty}\frac{1}{n^2}=\frac{\pi^2}{6}"#,
                      #"\begin{pmatrix}a & b \\ c & d\end{pmatrix}"#])
    func rendersCommonFormulas(source: String) throws {
        let rendered = try render(source, inline: false)
        let bitmap = try rasterize(rendered.image)
        #expect(rendered.size.width > 10 && rendered.size.height > 10)
        #expect(rendered.image.size == rendered.size)
        #expect(try inkPixels(bitmap) > 20)
        #expect(bitmap.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        #expect(rendered.baselineOffset < 0)
    }

    @Test("inline formula baseline follows the descent rather than centering the image")
    func preservesInlineBaseline() throws {
        let simple = try render("x", inline: true)
        let descender = try render("g", inline: true)
        let fraction = try render(#"\frac{a}{b}"#, inline: true)
        let simpleBaseline = simple.baselineOffset
        let descenderBaseline = descender.baselineOffset
        let fractionBaseline = fraction.baselineOffset
        #expect(simpleBaseline < 0)
        #expect(descenderBaseline < simpleBaseline)
        #expect(fractionBaseline < descenderBaseline)
        #expect(abs(fractionBaseline) < fraction.size.height)
        let display = try render(#"\frac{a}{b}"#, inline: false)
        #expect(display.size.height > fraction.size.height)
    }

    @Test("a formula takes its colour on a transparent canvas")
    func takesItsColour() throws {
        let black = try rasterize(render("x^2+1", inline: true, color: .init(srgbRed: 0, green: 0, blue: 0, alpha: 1)).image)
        let white = try rasterize(render("x^2+1", inline: true, color: .init(srgbRed: 1, green: 1, blue: 1, alpha: 1)).image)
        #expect(black.pixelsWide == white.pixelsWide && black.pixelsHigh == white.pixelsHigh)
        #expect(try averageInk(black) < 0.05)
        #expect(try averageInk(white) > 0.95)
        #expect(black.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        #expect(white.colorAt(x: 0, y: 0)?.alphaComponent == 0)
    }

    @Test("without a width to fit, a wide formula keeps its size")
    func keepsItsSize() throws {
        let source = Array(repeating: "x", count: 200).joined(separator: "+")
        #expect(try render(source, inline: false, width: nil).size.width > 1600)
        #expect(try render(source, inline: false, width: 300).size.width == 300)
    }

    @Test("narrow layouts scale the complete formula and its baseline together")
    func fitsNarrowWidth() throws {
        let source = #"\frac{a+b+c+d+e+f}{x+y+z}"#
        let wide = try render(source, inline: true, width: 420)
        let narrow = try render(source, inline: true, width: 40)
        #expect(wide.size.width > 40)
        #expect(abs(narrow.size.width - 40) < 0.001)
        let scale = narrow.size.width / wide.size.width
        #expect(abs(narrow.size.height - wide.size.height * scale) < 0.001)
        let narrowBaseline = narrow.baselineOffset
        let wideBaseline = wide.baselineOffset
        #expect(abs(narrowBaseline - wideBaseline * scale) < 0.001)
        #expect(try inkPixels(rasterize(narrow.image)) > 5)
    }

    @Test("known Unicode symbols render like their explicit LaTeX")
    func normalizesKnownUnicode() throws {
        let examples = [
            ("αx+βγδθλμπσω+ΔΣΩ", #"\alpha x+\beta \gamma \delta \theta \lambda \mu \pi \sigma \omega +\Delta \Sigma \Omega "#),
            (#"\sqrt{θ}+Δ"#, #"\sqrt{\theta }+\Delta "#),
            ("∞≤≥≠×÷∈∉∑∫→↔", #"\infty \leq \geq \neq \times \div \in \notin \sum \int \rightarrow \leftrightarrow "#),
        ]
        for (source, explicit) in examples {
            let normalized = try render(source, inline: true)
            let reference = try render(explicit, inline: true)
            #expect(normalized.size == reference.size)
            #expect(normalized.baselineOffset == reference.baselineOffset)
            let normalizedBitmap = try rasterize(normalized.image)
            let referenceBitmap = try rasterize(reference.image)
            let normalizedPixels = try #require(normalizedBitmap.bitmapData)
            let referencePixels = try #require(referenceBitmap.bitmapData)
            let byteCount = normalizedBitmap.bytesPerRow * normalizedBitmap.pixelsHigh
            #expect(Data(bytes: normalizedPixels, count: byteCount) == Data(bytes: referencePixels, count: byteCount))
        }
    }

    @Test("unsupported Unicode and commands remain errors instead of silently losing symbols",
          arguments: ["x+🙂", #"x+\text{中文}"#, #"\unsupported{x}"#, #"\frac{1"#, "", "   "])
    func rejectsUnsupportedSources(source: String) {
        #expect(throws: (any Error).self) { try render(source, inline: true) }
    }

    @Test("invalid sizes and excessive nesting fail before rendering")
    func rejectsUnboundedWork() {
        for width in [CGFloat.nan, .infinity, 0, -1] {
            #expect(throws: (any Error).self) { try render("x", inline: true, width: width) }
        }
        #expect(throws: (any Error).self) {
            try render(String(repeating: "{", count: 65) + "x" + String(repeating: "}", count: 65), inline: true)
        }
        #expect(throws: (any Error).self) { try render(String(repeating: "x", count: 32_769), inline: true) }
    }

    private func render(_ source: String, inline: Bool, color: NSColor = .black,
                        width: CGFloat? = 420) throws -> RenderedFormula {
        try MathRenderer.render(source, isInline: inline, fontSize: inline ? 14 : 20, color: color, maximumWidth: width)
    }

    private func rasterize(_ image: NSImage) throws -> NSBitmapImageRep {
        let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil,
                                                  pixelsWide: Int(ceil(image.size.width * 2)),
                                                  pixelsHigh: Int(ceil(image.size.height * 2)),
                                                  bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                                  isPlanar: false, colorSpaceName: .deviceRGB,
                                                  bytesPerRow: 0, bitsPerPixel: 0))
        bitmap.size = image.size
        let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        image.draw(in: NSRect(origin: .zero, size: image.size))
        return bitmap
    }

    private func inkPixels(_ bitmap: NSBitmapImageRep) throws -> Int {
        var count = 0
        for y in 0..<bitmap.pixelsHigh {
            for x in 0..<bitmap.pixelsWide {
                if try #require(bitmap.colorAt(x: x, y: y)).alphaComponent > 0.5 { count += 1 }
            }
        }
        return count
    }

    private func averageInk(_ bitmap: NSBitmapImageRep) throws -> CGFloat {
        var sum: CGFloat = 0
        var count = 0
        for y in 0..<bitmap.pixelsHigh {
            for x in 0..<bitmap.pixelsWide {
                let color = try #require(bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
                guard color.alphaComponent > 0.9 else { continue }
                sum += color.redComponent
                count += 1
            }
        }
        return sum / CGFloat(try #require(count > 0 ? count : nil))
    }

    @Test("An equation is set as its formula, and a tag after it")
    func numbering() throws {
        func width(_ source: String) throws -> CGFloat {
            try MathRenderer.render(source, isInline: false, fontSize: 16, color: .black).size.width
        }
        #expect(try width(#"\begin{equation}a = b\end{equation}"#) == width("a = b"))
        #expect(try width(#"a = b \tag{1}"#) > width("a = b"))
    }
}
