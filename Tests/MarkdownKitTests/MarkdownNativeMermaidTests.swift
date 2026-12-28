import AppKit
import ContentKit
@testable import MarkdownKit
import Testing

@MainActor
@Suite("Native Mermaid rendering", .serialized)
struct MarkdownNativeMermaidTests {
    private let diagrams = [
        "flowchart LR\nA[开始 👋] --> B[Finish]",
        "stateDiagram-v2\n[*] --> Ready\nReady --> Done\nDone --> [*]",
        "sequenceDiagram\nparticipant Alice\nparticipant Bob\nAlice->>Bob: Hello\nBob-->>Alice: Done",
        "classDiagram\nAnimal <|-- Duck\nclass Animal {\n+String name\n+eat()\n}",
        "erDiagram\nCUSTOMER ||--o{ ORDER : places\nCUSTOMER {\nstring name\n}",
        "xychart-beta\ntitle \"Progress\"\nx-axis [A, B, C]\ny-axis \"Count\" 0 --> 100\nbar [20, 40, 70]",
    ]

    @Test("six diagram families render visible native pixels and scalable exports", .timeLimit(.minutes(1)))
    func rendersSupportedFamilies() async throws {
        _ = NSApplication.shared
        let appearance = try #require(NSAppearance(named: .aqua))
        for (index, source) in diagrams.enumerated() {
            let result = try await MarkdownNativeMermaidRenderer.render(
                .init(id: "diagram-\(index)", kind: .mermaid, source: source), width: 460, appearance: appearance)
            #expect(result.size.width > 20 && result.size.width <= 460)
            #expect(result.size.height > 20 && result.size.height <= 480)
            let svg = try #require(result.svg)
            #expect(svg.contains("<svg") && svg.contains("viewBox="))
            #expect(!svg.contains("@import") && !svg.contains("<script"))
            let data = try #require(result.diagramPNG)
            #expect(data.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]))
            let exported = try #require(NSBitmapImageRep(data: data))
            #expect(exported.colorAt(x: 0, y: 0)?.alphaComponent == 0)
            #expect(visiblePixels(exported) > 100, "Diagram \(index) should have native shapes and labels")
            let displayed = try bitmap(result.image)
            #expect(displayed.pixelsWide >= Int(result.size.width * 2) - 1)
            #expect(displayed.pixelsHigh >= Int(result.size.height * 2) - 1)
            #expect(displayed.colorAt(x: 0, y: 0)?.alphaComponent == 1)
            #expect(contrastPixels(displayed) > 60, "Diagram \(index) should have readable labels")
        }
    }

    @Test("Vitesse diagram colors adapt to appearance without changing geometry")
    func respectsAppearance() async throws {
        let content = RichContent(id: "theme", kind: .mermaid, source: diagrams[0])
        let light = try await MarkdownNativeMermaidRenderer.render(content, width: 460,
                                                                 appearance: try #require(NSAppearance(named: .aqua)))
        let dark = try await MarkdownNativeMermaidRenderer.render(content, width: 460,
                                                                appearance: try #require(NSAppearance(named: .darkAqua)))
        #expect(light.size == dark.size)
        let lightBitmap = try bitmap(light.image)
        let darkBitmap = try bitmap(dark.image)
        let lightBackground = try #require(lightBitmap.colorAt(x: 0, y: 0)?.usingColorSpace(.sRGB))
        #expect(lightBackground.redComponent > 0.99)
        // colorAt exposes calibrated RGB even when the TIFF embeds sRGB.
        // Verify encoded channels and their actual profile together.
        var darkPixel = [Int](repeating: 0, count: 4)
        darkBitmap.getPixel(&darkPixel, atX: 0, y: 0)
        #expect(darkBitmap.colorSpace == .sRGB)
        #expect(Array(darkPixel.prefix(3)) == [18, 18, 18], "The native bitmap must preserve the #121212 sRGB canvas")
        #expect(contrastPixels(lightBitmap) > 60 && contrastPixels(darkBitmap) > 60)
        #expect(light.svg?.contains("#1e754f") == true)
        #expect(dark.svg?.contains("#4d9375") == true)
    }

    @Test("narrow previews keep aspect ratio while PNG retains the original diagram resolution")
    func fitsPreviewAndPreservesExport() async throws {
        let source = "flowchart LR\n" + (0..<12).map { "N\($0)[Step \($0)] --> N\($0 + 1)[Step \($0 + 1)]" }.joined(separator: "\n")
        let content = RichContent(id: "wide", kind: .mermaid, source: source)
        let appearance = try #require(NSAppearance(named: .aqua))
        let narrow = try await MarkdownNativeMermaidRenderer.render(content, width: 180, appearance: appearance)
        let wide = try await MarkdownNativeMermaidRenderer.render(content, width: 1_000, appearance: appearance)
        #expect(abs(narrow.size.width - 180) < 0.01)
        #expect(wide.size.width > narrow.size.width)
        #expect(abs(narrow.size.width / narrow.size.height - wide.size.width / wide.size.height) < 0.001)
        let original = try #require(narrow.diagramPNG.flatMap(NSBitmapImageRep.init(data:)))
        #expect(original.pixelsWide > Int(wide.size.width * 2))
        #expect(narrow.diagramPNG == wide.diagramPNG)
        #expect(narrow.svg == wide.svg)
    }

    @Test("empty, unsupported, malformed and oversized sources fail visibly")
    func rejectsInvalidSources() async throws {
        let appearance = try #require(NSAppearance(named: .aqua))
        for source in ["", "flowchart LR", "sequenceDiagram", "classDiagram", "erDiagram", "xychart-beta",
                       "pie title Progress\n\"Done\": 60", "xychart-beta\nbar [NaN]", "xychart-beta\nbar [Infinity]",
                       "this is not Mermaid", String(repeating: "A", count: 100_001)] {
            do {
                _ = try await MarkdownNativeMermaidRenderer.render(.init(id: "invalid", kind: .mermaid, source: source),
                                                                  width: 460, appearance: appearance)
                Issue.record("Invalid source should use the visible source fallback: \(source.prefix(40))")
            } catch is MarkdownRichRenderingError {
            } catch {
                #expect(!String(describing: error).isEmpty)
            }
        }
        for width in [CGFloat.nan, .infinity, 0, -1] {
            await #expect(throws: MarkdownRichRenderingError.self) {
                try await MarkdownNativeMermaidRenderer.render(.init(id: "invalid-width", kind: .mermaid, source: diagrams[0]),
                                                               width: width, appearance: appearance)
            }
        }
    }

    @Test("ordinary previews skip PNG export while keeping the native image and SVG")
    func skipsUnusedPNGExport() async throws {
        let result = try await MarkdownNativeMermaidRenderer.render(
            .init(id: "preview", kind: .mermaid, source: diagrams[0]), width: 460,
            appearance: try #require(NSAppearance(named: .aqua)), includePNG: false)
        #expect(result.diagramPNG == nil)
        #expect(result.svg?.contains("<svg") == true)
        #expect(result.image.size == result.size && result.size.height > 20)
    }

    @Test("cancelled rendering returns no stale image and the worker remains usable")
    func cancelsNativeWork() async throws {
        let appearance = try #require(NSAppearance(named: .aqua))
        let content = RichContent(id: "cancelled", kind: .mermaid, source: diagrams[0])
        let task = Task {
            try await MarkdownNativeMermaidRenderer.render(content, width: 460, appearance: appearance)
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        let result = try await MarkdownNativeMermaidRenderer.render(content, width: 460, appearance: appearance)
        #expect(result.size.width > 20 && result.diagramPNG != nil)
    }

    private func bitmap(_ image: NSImage) throws -> NSBitmapImageRep {
        try #require(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
    }

    private func visiblePixels(_ bitmap: NSBitmapImageRep) -> Int {
        var count = 0
        for y in stride(from: 0, to: bitmap.pixelsHigh, by: 2) {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
                if let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.5 { count += 1 }
            }
        }
        return count
    }

    private func contrastPixels(_ bitmap: NSBitmapImageRep) -> Int {
        guard let background = bitmap.colorAt(x: 0, y: 0)?.usingColorSpace(.sRGB) else { return 0 }
        let base = luminance(background)
        var count = 0
        for y in stride(from: 0, to: bitmap.pixelsHigh, by: 2) {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
                guard let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB) else { continue }
                let value = luminance(color)
                if color.alphaComponent > 0.99, (max(value, base) + 0.05) / (min(value, base) + 0.05) >= 4.5 { count += 1 }
            }
        }
        return count
    }

    private func luminance(_ color: NSColor) -> CGFloat {
        func linear(_ channel: CGFloat) -> CGFloat { channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear(color.redComponent) + 0.7152 * linear(color.greenComponent) + 0.0722 * linear(color.blueComponent)
    }
}
