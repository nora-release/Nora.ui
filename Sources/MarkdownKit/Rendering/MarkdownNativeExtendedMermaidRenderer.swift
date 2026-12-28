import AppKit
import ContentKit
import ImageIO
import MermaidRender
import UniformTypeIdentifiers

@MainActor
enum MarkdownNativeExtendedMermaidRenderer {
    private static let worker = MarkdownExtendedMermaidWorker()

    static func render(_ content: RichContent, width: CGFloat,
                       appearance: NSAppearance, includePNG: Bool = false, transparent: Bool = false) async throws -> MarkdownRenderedRichContent {
        try Task.checkCancellation()
        guard content.kind == .mermaid, !content.source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              content.source.utf8.count <= 100_000 else { throw MarkdownRichRenderingError.invalidSource }
        guard width.isFinite, width > 0 else { throw MarkdownRichRenderingError.invalidSize }
        let dark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let result = try await worker.render(source: content.source, width: min(1600, max(24, width)),
                                             dark: dark, includePNG: includePNG, transparent: transparent)
        try Task.checkCancellation()
        let image = NSImage(cgImage: result.image, size: result.size)
        return MarkdownRenderedRichContent(image: image, size: result.size, svg: result.svg, diagramPNG: result.png)
    }
}

private struct MarkdownExtendedMermaidRaster: Sendable {
    let image: CGImage
    let size: CGSize
    let svg: String
    let png: Data?
}

private actor MarkdownExtendedMermaidWorker {
    func render(source: String, width: CGFloat, dark: Bool,
                includePNG: Bool, transparent: Bool) throws -> MarkdownExtendedMermaidRaster {
        try Task.checkCancellation()
        let palette = MarkdownExtendedMermaidPalette(dark: dark)
        guard let diagram = MermaidRenderer.image(source: source, theme: palette.theme) else {
            try Task.checkCancellation()
            throw MarkdownRichRenderingError.invalidSource
        }
        let natural = diagram.size
        guard natural.width.isFinite, natural.height.isFinite, natural.width > 0, natural.height > 0,
              natural.width <= 8000, natural.height <= 8000 else { throw MarkdownRichRenderingError.invalidSize }
        try Task.checkCancellation()
        let fit = min(1, width / natural.width, 480 / natural.height)
        let size = CGSize(width: natural.width * fit, height: natural.height * fit)
        let preview = try rasterize(diagram, size: size, scale: 2, background: transparent ? nil : palette.background)
        try Task.checkCancellation()
        var png: Data?
        if includePNG {
            let scale = min(2, 8000 / natural.width, 8000 / natural.height,
                            sqrt(16_000_000 / (natural.width * natural.height)))
            let exported = try rasterize(diagram, size: natural, scale: scale, background: nil)
            png = try pngData(exported)
        }
        try Task.checkCancellation()
        guard let svg = MermaidRenderer.svg(source: source, theme: palette.theme) else {
            throw MarkdownRichRenderingError.invalidSource
        }
        try Task.checkCancellation()
        return MarkdownExtendedMermaidRaster(image: preview, size: size, svg: svg, png: png)
    }

    private func rasterize(_ image: NSImage, size: CGSize, scale: CGFloat,
                           background: NSColor?) throws -> CGImage {
        let pixelsWide = max(1, Int((size.width * scale).rounded(.down)))
        let pixelsHigh = max(1, Int((size.height * scale).rounded(.down)))
        guard let context = CGContext(data: nil, width: pixelsWide, height: pixelsHigh,
                                      bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        else { throw MarkdownRichRenderingError.emptyImage }
        context.scaleBy(x: CGFloat(pixelsWide) / size.width, y: CGFloat(pixelsHigh) / size.height)
        let bounds = CGRect(origin: .zero, size: size)
        if let background {
            context.setFillColor(background.cgColor)
            context.fill(bounds)
        }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        image.draw(in: bounds, from: .zero, operation: .sourceOver, fraction: 1)
        guard let rendered = context.makeImage() else { throw MarkdownRichRenderingError.emptyImage }
        return rendered
    }

    private func pngData(_ image: CGImage) throws -> Data {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { throw MarkdownRichRenderingError.emptyImage }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else { throw MarkdownRichRenderingError.emptyImage }
        return data as Data
    }
}

private struct MarkdownExtendedMermaidPalette {
    let background: NSColor
    let theme: MermaidRender.DiagramTheme

    init(dark: Bool) {
        let palette = MarkdownDiagramPalette(dark: dark)
        background = MarkdownDiagramPalette.color(palette.background)
        theme = MermaidRender.DiagramTheme(
            ink: MarkdownDiagramPalette.color(palette.foreground), secondaryTextColor: MarkdownDiagramPalette.color(palette.line),
            tertiaryTextColor: MarkdownDiagramPalette.color(palette.muted), canvas: .clear,
            accent: MarkdownDiagramPalette.color(palette.accent), hairline: MarkdownDiagramPalette.color(palette.border),
            prefersDark: dark, palette: palette.series.map(MarkdownDiagramPalette.color))
    }
}
