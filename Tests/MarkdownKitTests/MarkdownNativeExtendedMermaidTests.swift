import AppKit
import Testing
@testable import MarkdownKit

@MainActor
@Suite("Native extended Mermaid diagrams", .serialized)
struct MarkdownNativeExtendedMermaidTests {
    private let pie = "pie title Progress\n\"Done\" :60\n\"Pending\":40"

    @Test("pie preserves its title, slice labels and proportions in SVG and transparent PNG")
    func rendersPie() async throws {
        let rendered = try await render(pie, includePNG: true)
        let svg = try #require(rendered.svg)
        for label in ["Progress", "Done (60%)", "Pending (40%)"] { #expect(svg.contains(label)) }
        #expect(svg.contains("rgba(0, 0, 0, 0)"))
        let png = try #require(rendered.diagramPNG)
        let bitmap = try #require(NSBitmapImageRep(data: png))
        #expect(bitmap.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        #expect(try coloredPixels(bitmap) > 500)
        let previewData = try #require(rendered.image.tiffRepresentation)
        let preview = try #require(NSBitmapImageRep(data: previewData))
        #expect(preview.colorAt(x: 0, y: 0)?.alphaComponent == 1)
        #expect(rendered.size.width <= 420 && rendered.size.height <= 480)
    }

    @Test("Gantt and timeline syntax stay native",
          arguments: ["gantt\n title Release\n dateFormat YYYY-MM-DD\n section Work\n Design :done, design, 2026-10-01, 2d\n Build :active, build, after design, 3d",
                      "timeline\n title Releases\n 2025 : First\n 2026 : Native"])
    func rendersExtendedTypes(source: String) async throws {
        let rendered = try await render(source)
        let svg = try #require(rendered.svg)
        #expect(svg.contains("<svg"))
        #expect(svg.contains(source.hasPrefix("gantt") ? "Design" : "First"))
        #expect(rendered.image.size == rendered.size)
        #expect(rendered.diagramPNG == nil)
        let imageData = try #require(rendered.image.tiffRepresentation)
        let bitmap = try #require(NSBitmapImageRep(data: imageData))
        #expect(try coloredPixels(bitmap) > 100)
    }

    @Test("theme colors follow the requested appearance and narrow widths preserve the whole diagram")
    func fitsThemeAndWidth() async throws {
        let light = try await render(pie, width: 420, dark: false)
        let dark = try await render(pie, width: 420, dark: true)
        #expect(light.size == dark.size)
        let lightSVG = try #require(light.svg)
        let darkSVG = try #require(dark.svg)
        #expect(lightSVG.contains("rgba(30, 117, 79, 1)"))
        #expect(darkSVG.contains("rgba(77, 147, 117, 1)"))
        let narrow = try await render(pie, width: 80)
        #expect(abs(narrow.size.width - 80) < 0.001)
        #expect(abs(narrow.size.height / narrow.size.width - light.size.height / light.size.width) < 0.001)
        #expect(narrow.svg == light.svg)
    }

    @Test("unsupported syntax, excessive input and invalid widths remain explicit failures")
    func rejectsInvalidSources() async {
        for source in ["", "   ", "pie", "unknownDiagram\nA-->B", String(repeating: "x", count: 100_001)] {
            await #expect(throws: (any Error).self) { try await render(source) }
        }
        for width in [CGFloat.nan, .infinity, 0, -1] {
            await #expect(throws: (any Error).self) { try await render(pie, width: width) }
        }
    }

    @Test("cancelled jobs do not render or publish a diagram")
    func respectsCancellation() async throws {
        let task = Task { @MainActor in try await render(pie, includePNG: true) }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
    }

    private func render(_ source: String, width: CGFloat = 420, dark: Bool = false,
                        includePNG: Bool = false) async throws -> MarkdownRenderedRichContent {
        let appearance = try #require(NSAppearance(named: dark ? .darkAqua : .aqua))
        return try await MarkdownNativeExtendedMermaidRenderer.render(.init(id: "extended", kind: .mermaid, source: source),
                                                                     width: width, appearance: appearance, includePNG: includePNG)
    }

    private func coloredPixels(_ bitmap: NSBitmapImageRep) throws -> Int {
        var count = 0
        for y in stride(from: 0, to: bitmap.pixelsHigh, by: 2) {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
                let color = try #require(bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB))
                if color.alphaComponent > 0.5, abs(color.redComponent - color.greenComponent) > 0.03 {
                    count += 1
                }
            }
        }
        return count
    }
}
