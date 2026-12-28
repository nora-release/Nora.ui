import AppKit
import ContentKit
import MathKit
import ThemeKit

@MainActor
public struct MarkdownRenderedRichContent {
    public let image: NSImage
    public let size: NSSize
    public let svg: String?
    public let baselineOffset: CGFloat?
    let diagramPNG: Data?
    var estimatedByteCost: Int { Int(min(CGFloat(Int.max / 2), max(0, size.width * size.height * 16))) + (diagramPNG?.count ?? 0) + (svg?.utf8.count ?? 0) }

    public init(image: NSImage, size: NSSize, svg: String? = nil, diagramPNG: Data? = nil, baselineOffset: CGFloat? = nil) {
        self.image = image
        self.size = size
        self.svg = svg
        self.diagramPNG = diagramPNG
        self.baselineOffset = baselineOffset
    }
}

@MainActor
public final class MarkdownRichContentRenderer {
    private struct CacheKey: Hashable {
        let content: String
        let kind: RichContent.Kind
        let width: Int
        let dark: Bool
        let theme: String
        let textScale: CGFloat
        let inline: Bool
        let includePNG: Bool
    }

    /// The size of the text formulas are set in, which grows with the size chosen in Settings.
    private let fontSize: CGFloat
    private let transparentDiagrams: Bool
    private(set) var htmlRenderer: MarkdownHTMLContentRenderer?
    private var cache: [CacheKey: MarkdownRenderedRichContent] = [:]
    private var cacheOrder: [CacheKey] = []
    private var cacheByteCost = 0
    private var previewControllers: [NSWindowController] = []

    /// - Parameter transparentDiagrams: Leaves out a diagram's background, for one shown on a surface of its own.
    public init(fontSize: CGFloat = 14, transparentDiagrams: Bool = false) {
        self.fontSize = fontSize
        self.transparentDiagrams = transparentDiagrams
    }

    isolated deinit {
        for controller in previewControllers { controller.close() }
    }

    public func render(_ content: RichContent, width: CGFloat, appearance: NSAppearance) async throws -> MarkdownRenderedRichContent {
        try await render(content, width: width, appearance: appearance, includePNG: false)
    }

    func render(_ content: RichContent, width: CGFloat, appearance: NSAppearance, includePNG: Bool) async throws -> MarkdownRenderedRichContent {
        guard width.isFinite, width > 0 else { throw MarkdownRichRenderingError.invalidSize }
        guard !content.source.isEmpty, content.source.utf8.count <= 256_000 else { throw MarkdownRichRenderingError.invalidSource }
        try Task.checkCancellation()
        let boundedWidth = Int(min(1600, max(24, width.rounded(.up))))
        if content.kind == .html || content.kind == .artifact {
            if htmlRenderer == nil { htmlRenderer = MarkdownHTMLContentRenderer() }
            return try await htmlRenderer!.render(content, width: CGFloat(boundedWidth), appearance: appearance)
        }
        let key = CacheKey(content: content.source, kind: content.kind, width: boundedWidth,
                           dark: appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua, theme: Theme.current.id,
                           textScale: ThemeTypography.shared.choice.scale, inline: content.isInline, includePNG: includePNG)
        if let rendered = cache[key] { return rendered }
        // Give cancellation and the next stream update a chance before native drawing.
        await Task.yield()
        try Task.checkCancellation()
        if let rendered = cache[key] { return rendered }
        let result: MarkdownRenderedRichContent
        switch content.kind {
        case .math:
            result = try renderMath(content, width: CGFloat(boundedWidth), appearance: appearance)
        case .mermaid:
            do {
                result = try await MarkdownNativeMermaidRenderer.render(content, width: CGFloat(boundedWidth), appearance: appearance, includePNG: includePNG,
                                                                        transparent: transparentDiagrams)
            } catch is CancellationError { throw CancellationError() } catch {
                result = try await MarkdownNativeExtendedMermaidRenderer.render(content, width: CGFloat(boundedWidth), appearance: appearance, includePNG: includePNG,
                                                                                transparent: transparentDiagrams)
            }
        case .html, .artifact:
            preconditionFailure("HTML is rendered by its isolated renderer")
        }
        try Task.checkCancellation()
        if cache[key] == nil, result.estimatedByteCost <= 32_000_000 {
            cache[key] = result
            cacheOrder.append(key)
            cacheByteCost += result.estimatedByteCost
            while cacheOrder.count > 32 || cacheByteCost > 32_000_000 {
                if let removed = cache.removeValue(forKey: cacheOrder.removeFirst()) { cacheByteCost -= removed.estimatedByteCost }
            }
        }
        return result
    }

    /// Draws a Mermaid diagram no wider than `width`; it throws when the source is not one.
    public func renderDiagram(_ source: String, width: CGFloat, appearance: NSAppearance) async throws -> MarkdownRenderedRichContent {
        try await render(Self.diagram(source), width: width, appearance: appearance)
    }

    /// Opens a Mermaid diagram in a window of its own, to zoom and pan.
    public func openDiagram(_ source: String, appearance: NSAppearance? = nil) {
        openPreview(Self.diagram(source), appearance: appearance)
    }

    private static func diagram(_ source: String) -> RichContent {
        RichContent(id: "diagram", kind: .mermaid, source: source)
    }

    private func renderMath(_ content: RichContent, width: CGFloat, appearance: NSAppearance) throws -> MarkdownRenderedRichContent {
        let textSize = fontSize * ThemeTypography.shared.choice.scale
        let formula = try MathRenderer.render(
            content.source, isInline: content.isInline, fontSize: content.isInline ? textSize : textSize * 10 / 7,
            color: NSColor(Theme.current.palette(isDark: appearance.isDarkTheme).content.text), maximumWidth: width
        )
        return MarkdownRenderedRichContent(image: formula.image, size: formula.size, baselineOffset: formula.baselineOffset)
    }

    func exportDiagram(_ content: RichContent, format: DiagramExportFormat,
                       width: CGFloat, appearance: NSAppearance) async throws -> Data {
        guard content.kind == .mermaid else { throw MarkdownRichRenderingError.invalidSource }
        try Task.checkCancellation()
        if format == .mmd { return Data(content.source.utf8) }
        let result = try await render(content, width: width, appearance: appearance, includePNG: format == .png)
        switch format {
        case .svg:
            guard let svg = result.svg else { throw MarkdownRichRenderingError.invalidSource }
            return Data(svg.utf8)
        case .png:
            guard let png = result.diagramPNG else { throw MarkdownRichRenderingError.emptyImage }
            return png
        case .mmd: return Data(content.source.utf8)
        }
    }

    public func openPreview(_ content: RichContent, appearance: NSAppearance? = nil) {
        _ = NSApplication.shared
        previewControllers.removeAll { $0.window?.isVisible != true }
        let controller: NSWindowController
        if content.kind == .mermaid || content.kind == .math {
            let native = MarkdownNativeRichPreviewController(content: content, renderer: self, appearance: appearance ?? NSApp.effectiveAppearance)
            native.onClose = { [weak self, weak native] in self?.previewControllers.removeAll { $0 === native } }
            controller = native
        } else {
            let html = MarkdownRichPreviewController(content: content, appearance: appearance)
            html.onClose = { [weak self, weak html] in self?.previewControllers.removeAll { $0 === html } }
            controller = html
        }
        previewControllers.append(controller)
        controller.showWindow(nil)
        controller.window?.makeKeyAndOrderFront(nil)
    }
}

enum MarkdownRichRenderingError: Error {
    case invalidSource, invalidSize, emptyImage, missingResources, timedOut
}
