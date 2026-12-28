import AppKit
import BeautifulMermaid
import ContentKit
import ImageIO
import UniformTypeIdentifiers

@MainActor
enum MarkdownNativeMermaidRenderer {
    private static let worker = MarkdownMermaidWorker()

    static func render(_ content: RichContent, width: CGFloat,
                       appearance: NSAppearance, includePNG: Bool = true, transparent: Bool = false) async throws -> MarkdownRenderedRichContent {
        try Task.checkCancellation()
        guard content.kind == .mermaid, !content.source.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              content.source.utf8.count <= 100_000 else { throw MarkdownRichRenderingError.invalidSource }
        guard width.isFinite, width > 0 else { throw MarkdownRichRenderingError.invalidSize }
        let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let result = try await worker.render(source: content.source, width: min(1_600, max(24, width)), dark: dark,
                                             includePNG: includePNG, transparent: transparent)
        try Task.checkCancellation()
        let image = NSImage(cgImage: result.image, size: result.size)
        return MarkdownRenderedRichContent(image: image, size: result.size, svg: result.svg, diagramPNG: result.png)
    }
}

private struct MarkdownMermaidRaster: Sendable {
    let image: CGImage
    let size: CGSize
    let svg: String
    let png: Data?
}

// ELK keeps a shared runtime. Serializing native jobs also keeps its mutable state
// away from concurrent diagram renders without making the UI wait for layout.
private actor MarkdownMermaidWorker {
    private var layouts: [String: PreparedMermaid] = [:]
    private var layoutOrder: [String] = []
    private var layoutSourceBytes = 0

    func render(source: String, width: CGFloat, dark: Bool, includePNG: Bool, transparent: Bool) throws -> MarkdownMermaidRaster {
        try Task.checkCancellation()
        let prepared = try prepare(source)
        let positioned = prepared.positioned
        let natural = CGSize(width: positioned.width, height: positioned.height)
        guard natural.width.isFinite, natural.height.isFinite,
              natural.width > 0, natural.height > 0,
              natural.width <= 100_000, natural.height <= 100_000 else { throw MarkdownRichRenderingError.invalidSize }
        try Task.checkCancellation()
        let palette = MermaidPalette(dark: dark)
        let fit = min(1, width / natural.width, 480 / natural.height)
        let size = CGSize(width: natural.width * fit, height: natural.height * fit)
        let preview = try rasterize(positioned, size: size, scale: 2, theme: palette.theme(transparent: transparent))
        try Task.checkCancellation()
        var png: Data?
        if includePNG {
            let exportScale = min(2, 8_000 / natural.width, 8_000 / natural.height,
                                  sqrt(16_000_000 / (natural.width * natural.height)))
            let exported = try rasterize(positioned, size: natural, scale: exportScale, theme: palette.theme(transparent: true))
            png = try pngData(exported)
        }
        try Task.checkCancellation()
        let svg = try prepared.svg(colors: palette.colors)
        try Task.checkCancellation()
        return MarkdownMermaidRaster(image: preview, size: size, svg: svg, png: png)
    }

    private func prepare(_ source: String) throws -> PreparedMermaid {
        if let existing = layouts[source] {
            layoutOrder.removeAll { $0 == source }
            layoutOrder.append(source)
            return existing
        }
        let graph = try MermaidParser.parse(source)
        try Task.checkCancellation()
        let prepared = try PreparedMermaid(graph: graph)
        try Task.checkCancellation()
        layouts[source] = prepared
        layoutOrder.append(source)
        layoutSourceBytes += source.utf8.count
        while layoutOrder.count > 8 || layoutSourceBytes > 256_000 {
            let removed = layoutOrder.removeFirst()
            layouts.removeValue(forKey: removed)
            layoutSourceBytes -= removed.utf8.count
        }
        return prepared
    }

    private func rasterize(_ graph: PositionedGraph, size: CGSize, scale: CGFloat,
                           theme: DiagramTheme) throws -> CGImage {
        let pixelsWide = max(1, Int((size.width * scale).rounded(.down)))
        let pixelsHigh = max(1, Int((size.height * scale).rounded(.down)))
        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: pixelsWide, height: pixelsHigh,
                                      bitsPerComponent: 8, bytesPerRow: 0, space: colorSpace,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue)
        else { throw MarkdownRichRenderingError.emptyImage }
        context.scaleBy(x: CGFloat(pixelsWide) / size.width, y: CGFloat(pixelsHigh) / size.height)
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        DiagramRenderer(theme: theme).render(graph, in: context, bounds: CGRect(origin: .zero, size: size))
        guard let image = context.makeImage() else { throw MarkdownRichRenderingError.emptyImage }
        return image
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

private struct PreparedMermaid {
    enum Diagram {
        case flowchart(PositionedGraph)
        case sequence(PositionedSequenceDiagram)
        case classes(PositionedClassDiagram)
        case entities(PositionedErDiagram)
        case chart(PositionedXYChart)
    }

    let positioned: PositionedGraph
    let diagram: Diagram

    init(graph: MermaidGraph) throws {
        guard let payload = graph.typedPayload else { throw MarkdownRichRenderingError.invalidSource }
        switch payload {
        case let .flowchart(model), let .stateDiagram(model):
            guard !model.nodesInOrder.isEmpty, model.nodesInOrder.count <= 512, model.edges.count <= 1_024
            else { throw MarkdownRichRenderingError.invalidSource }
            positioned = try GraphLayout().layout(graph)
            diagram = .flowchart(positioned)
        case let .sequenceDiagram(model):
            guard !model.actors.isEmpty, model.actors.count <= 512, model.messages.count <= 1_024
            else { throw MarkdownRichRenderingError.invalidSource }
            let value = try layoutSequenceDiagram(model)
            positioned = PositionedGraph(diagram: graph, width: value.width, height: value.height,
                                         content: .sequenceDiagram(actors: value.actors, messages: value.messages,
                                                                   blocks: value.blocks, lifelines: value.lifelines,
                                                                   activations: value.activations, notes: value.notes))
            diagram = .sequence(value)
        case let .classDiagram(model):
            guard !model.classes.isEmpty, model.classes.count <= 512, model.relationships.count <= 1_024
            else { throw MarkdownRichRenderingError.invalidSource }
            let value = try layoutClassDiagramSync(model)
            positioned = PositionedGraph(diagram: graph, width: value.width, height: value.height,
                                         content: .classDiagram(classes: value.classes, relationships: value.relationships))
            diagram = .classes(value)
        case let .erDiagram(model):
            guard !model.entities.isEmpty, model.entities.count <= 512, model.relationships.count <= 1_024
            else { throw MarkdownRichRenderingError.invalidSource }
            let value = try layoutErDiagramSync(model)
            positioned = PositionedGraph(diagram: graph, width: value.width, height: value.height,
                                         content: .erDiagram(entities: value.entities, relationships: value.relationships))
            diagram = .entities(value)
        case let .xyChart(model):
            guard !model.series.isEmpty, model.series.count <= 512,
                  model.series.reduce(0, { $0 + $1.data.count }) <= 1_024,
                  model.series.allSatisfy({ !$0.data.isEmpty && $0.data.allSatisfy(\.isFinite) }),
                  [model.xAxis.range, model.yAxis.range].allSatisfy({ range in
                      guard let range else { return true }
                      return range.min.isFinite && range.max.isFinite && (range.max - range.min).isFinite
                  })
            else { throw MarkdownRichRenderingError.invalidSource }
            let value = layoutXYChart(model)
            positioned = PositionedGraph(diagram: graph, width: value.width, height: value.height, content: .xyChart(value))
            diagram = .chart(value)
        }
    }

    func svg(colors: DiagramColors) throws -> String {
        let font = "-apple-system, BlinkMacSystemFont, 'PingFang SC', sans-serif"
        let svg: String
        switch diagram {
        case let .flowchart(value): svg = try renderSvg(value, colors, font, true)
        case let .sequence(value): svg = try renderSequenceSvg(value, colors, font, true)
        case let .classes(value): svg = try renderClassSvg(value, colors, font, true)
        case let .entities(value): svg = try renderErSvg(value, colors, font, true)
        case let .chart(value): svg = renderXYChartSvg(value, colors, font, true)
        }
        return svg.replacingOccurrences(of: #"@import[^;]*;"#, with: "", options: .regularExpression)
    }
}

private struct MermaidPalette {
    let palette: MarkdownDiagramPalette
    let colors: DiagramColors

    init(dark: Bool) {
        palette = MarkdownDiagramPalette(dark: dark)
        colors = DiagramColors(bg: MarkdownDiagramPalette.hex(palette.background), fg: MarkdownDiagramPalette.hex(palette.foreground),
                               line: MarkdownDiagramPalette.hex(palette.line), accent: MarkdownDiagramPalette.hex(palette.accent),
                               muted: MarkdownDiagramPalette.hex(palette.muted), surface: MarkdownDiagramPalette.hex(palette.surface),
                               border: MarkdownDiagramPalette.hex(palette.border))
    }

    func theme(transparent: Bool) -> DiagramTheme {
        DiagramTheme(background: MarkdownDiagramPalette.color(palette.background), foreground: MarkdownDiagramPalette.color(palette.foreground),
                     line: MarkdownDiagramPalette.color(palette.line), accent: MarkdownDiagramPalette.color(palette.accent),
                     muted: MarkdownDiagramPalette.color(palette.muted), surface: MarkdownDiagramPalette.color(palette.surface),
                     border: MarkdownDiagramPalette.color(palette.border), transparent: transparent)
    }
}
