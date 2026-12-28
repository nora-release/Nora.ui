import AppKit
import ContentKit
@testable import MarkdownKit
import Testing
import UniformTypeIdentifiers
import WebKit

@MainActor
@Suite("Native content export", .serialized)
struct MarkdownContentExportTests {
    @Test("code downloads keep the existing language extensions and safe fallback filenames")
    func usesLanguageExtensions() {
        for (language, filename) in [("swift", "file.swift"), ("bash", "file.sh"), ("typescript", "file.ts"),
                                     ("c++", "file.cpp"), ("blade", "file.blade.php"), ("文言", "file.wy"),
                                     ("unknown", "file.txt"), (" PYTHON ", "file.py")] {
            #expect(ContentExport.codeFilename(language: language) == filename)
        }
        #expect(ContentExport.codeFilename(language: nil) == "file.txt")
        #expect(ContentExport.filename(title: "../../diagram.svg", fallback: "diagram", extension: "svg") == "diagram.svg")
        #expect(ContentExport.filename(title: "", fallback: "diagram", extension: "mmd") == "diagram.mmd")
        #expect(ContentExport.filename(title: "..", fallback: "preview", extension: "html") == "preview.html")
    }

    @Test("a collapsed code block downloads all original Unicode source and retains copy and disclosure actions")
    func exportsOriginalCode() async throws {
        _ = NSApplication.shared
        let source = "  // 你好 👩🏽‍💻\nprint(42)\n\n"
        var saved: Data?
        var selectedName: String?
        let exporter = MarkdownFileExporter(destinationSelector: { name, _, _ in
            selectedName = name
            return URL(fileURLWithPath: "/unused/file.swift")
        }, writeData: { data, _ in saved = data })
        let header = MarkdownCodeHeaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 32), fileExporter: exporter)
        header.block = MarkdownCodeBlock(language: "swift", source: source, ordinal: 7, isCollapsed: true)
        header.isCodeHovered = true
        header.layoutSubtreeIfNeeded()
        let buttons = header.subviews.compactMap { $0 as? NSButton }
        let download = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.code.download" })
        let copy = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.code.copy" })
        let toggle = try #require(buttons.first { $0.accessibilityRole() == .disclosureTriangle })
        #expect(download.alphaValue == 1)
        #expect(download.frame.maxX < copy.frame.minX)
        #expect(copy.frame.maxX < toggle.frame.minX)
        var copied: String?
        var toggled: Int?
        header.onCopy = { copied = $0 }
        header.onToggle = { toggled = $0 }
        copy.performClick(nil)
        toggle.performClick(nil)
        download.performClick(nil)
        try await waitForSave(exporter)
        #expect(copied == source && toggled == 7)
        #expect(selectedName == "file.swift")
        #expect(saved == Data(source.utf8))
        header.block = MarkdownCodeBlock(language: "swift", source: source, isSnippet: true)
        #expect(download.isHidden)
        #expect(header.accessibilityChildren()?.count == 1)
    }

    @Test("cancelling the destination skips rendering and writing")
    func cancelsDestination() async throws {
        var produced = false
        var written = false
        let exporter = MarkdownFileExporter(destinationSelector: { _, _, _ in nil }, writeData: { _, _ in written = true })
        exporter.save(filename: "diagram.png", provideData: { produced = true; return Data() })
        try await waitForSave(exporter)
        #expect(!produced && !written)
    }

    @Test("immediate cancellation prevents a delayed save task from opening a panel")
    func cancelsBeforeStarting() async {
        var destinations = 0
        let exporter = MarkdownFileExporter(destinationSelector: { _, _, _ in
            destinations += 1
            return nil
        })
        exporter.save(data: Data(), filename: "obsolete.txt")
        exporter.cancel()
        for _ in 0..<10 { await Task.yield() }
        #expect(destinations == 0 && !exporter.isSaving)
    }

    @Test("one save owns the operation and content reuse cancels pending data without writing")
    func cancelsPendingData() async throws {
        let started = AsyncStream<Void>.makeStream()
        var iterator = started.stream.makeAsyncIterator()
        var pending: CheckedContinuation<Data, Never>?
        var written = false
        var destinations = 0
        var errors = 0
        let exporter = MarkdownFileExporter(destinationSelector: { _, _, _ in
            destinations += 1
            return URL(fileURLWithPath: "/unused/diagram.mmd")
        }, writeData: { _, _ in written = true })
        exporter.save(filename: "diagram.mmd", provideData: {
            await withCheckedContinuation { pending = $0; started.continuation.yield(()) }
        }, onError: { _ in errors += 1 })
        _ = await iterator.next()
        exporter.save(data: Data(), filename: "duplicate.mmd")
        #expect(destinations == 1)
        exporter.cancel()
        pending?.resume(returning: Data("obsolete".utf8))
        started.continuation.finish()
        for _ in 0..<10 { await Task.yield() }
        #expect(!exporter.isSaving && !written && errors == 0)
    }

    @Test("reusing the code header cancels a save panel before obsolete source is written")
    func cancelsReusedCode() async throws {
        _ = NSApplication.shared
        let started = AsyncStream<Void>.makeStream()
        var iterator = started.stream.makeAsyncIterator()
        var destination: CheckedContinuation<URL?, Never>?
        var saved: Data?
        let exporter = MarkdownFileExporter(destinationSelector: { _, _, _ in
            await withCheckedContinuation { destination = $0; started.continuation.yield(()) }
        }, writeData: { data, _ in saved = data })
        let header = MarkdownCodeHeaderView(frame: NSRect(x: 0, y: 0, width: 320, height: 32), fileExporter: exporter)
        header.block = MarkdownCodeBlock(language: "swift", source: "obsolete")
        let button = try #require(header.subviews.compactMap { $0 as? NSButton }.first { $0.accessibilityIdentifier() == "markdown.code.download" })
        button.performClick(nil)
        _ = await iterator.next()
        header.block = MarkdownCodeBlock(language: "swift", source: "current")
        destination?.resume(returning: URL(fileURLWithPath: "/unused/file.swift"))
        started.continuation.finish()
        for _ in 0..<10 { await Task.yield() }
        #expect(!exporter.isSaving && saved == nil)
    }

    @Test("atomic disk writing preserves bytes and reports a failed destination")
    func writesAndReportsErrors() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let destination = directory.appendingPathComponent("diagram.mmd")
        let data = Data("flowchart LR\nA[你好]-->B\n".utf8)
        let exporter = MarkdownFileExporter(destinationSelector: { _, _, _ in destination })
        exporter.save(data: data, filename: "diagram.mmd", contentType: .plainText)
        try await waitForSave(exporter)
        #expect(try Data(contentsOf: destination) == data)
        var errorCount = 0
        let failing = MarkdownFileExporter(destinationSelector: { _, _, _ in directory.appendingPathComponent("missing/file.png") })
        failing.save(data: data, filename: "file.png", onError: { _ in errorCount += 1 })
        try await waitForSave(failing)
        #expect(errorCount == 1)
    }

    @Test("Mermaid exposes SVG PNG MMD exports and full preview while HTML retains its download")
    func exposesRichControls() async throws {
        _ = NSApplication.shared
        var saved: Data?
        var filename: String?
        let exporter = MarkdownFileExporter(destinationSelector: { name, _, _ in
            filename = name
            return URL(fileURLWithPath: "/unused/" + name)
        }, writeData: { data, _ in saved = data })
        let view = MarkdownRichContentView(fileExporter: exporter) { _, width, _ in
            .init(image: NSImage(size: NSSize(width: width, height: 100)), size: NSSize(width: width, height: 100))
        }
        defer { view.invalidate() }
        let appearance = try #require(NSAppearance(named: .aqua))
        let source = "\nflowchart LR\nA[你好]-->B\n"
        view.configure(content: .init(id: "diagram", kind: .mermaid, source: source), width: 420, appearance: appearance, onHeightChanged: {})
        let buttons = descendants(view).compactMap { $0 as? NSButton }
        let download = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.rich.download.diagram" })
        let open = try #require(buttons.first { $0.accessibilityIdentifier() == "markdown.rich.open.diagram" })
        #expect(!download.isHidden && !open.isHidden)
        let formats = view.diagramExportItems()
        #expect(formats.map(\.title) == ["SVG", "PNG", "MMD"])
        try #require(formats.last).perform()
        try await waitForSave(exporter)
        #expect(filename == "diagram.mmd" && saved == Data(source.utf8))
        let html = "  <!doctype html><html><body>Text</body></html>  "
        view.configure(content: .init(id: "html", kind: .html, source: html), width: 420, appearance: appearance, onHeightChanged: {})
        download.performClick(nil)
        try await waitForSave(exporter)
        #expect(filename == "preview.html")
        #expect(saved == Data(html.trimmingCharacters(in: .whitespacesAndNewlines).utf8))
    }

    @Test("Mermaid exports contain scalable SVG, transparent PNG pixels and exact MMD source", .timeLimit(.minutes(1)))
    func exportsRenderedDiagram() async throws {
        let renderer = MarkdownRichContentRenderer()
        let source = "flowchart LR\nA[你好 👋] --> B[Finish]"
        let content = RichContent(id: "export", kind: .mermaid, source: source)
        let appearance = try #require(NSAppearance(named: .aqua))
        let svg = try await renderer.exportDiagram(content, format: .svg, width: 460, appearance: appearance)
        let svgSource = try #require(String(data: svg, encoding: .utf8))
        #expect(svgSource.contains("<svg") && svgSource.contains("viewBox=") && svgSource.contains("你好"))
        let png = try await renderer.exportDiagram(content, format: .png, width: 460, appearance: appearance)
        #expect(png.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]))
        let bitmap = try #require(NSBitmapImageRep(data: png))
        #expect(bitmap.pixelsWide > 100 && bitmap.pixelsHigh > 20)
        #expect(bitmap.colorAt(x: 0, y: 0)?.alphaComponent == 0)
        var coloredPixels = 0
        for y in stride(from: 0, to: bitmap.pixelsHigh, by: 2) {
            for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
                if let color = bitmap.colorAt(x: x, y: y), color.alphaComponent > 0.5 { coloredPixels += 1 }
            }
        }
        #expect(coloredPixels > 100)
        let mmd = try await renderer.exportDiagram(content, format: .mmd, width: 460, appearance: appearance)
        #expect(mmd == Data(source.utf8))
    }

    @Test("Mermaid's fallback renderer also exports real SVG and PNG in dark appearance", .timeLimit(.minutes(1)))
    func exportsFallbackDiagram() async throws {
        let renderer = MarkdownRichContentRenderer()
        let content = RichContent(id: "pie", kind: .mermaid, source: "pie title Progress\n\"Done\" : 60\n\"Pending\" : 40")
        let appearance = try #require(NSAppearance(named: .darkAqua))
        let svg = try await renderer.exportDiagram(content, format: .svg, width: 460, appearance: appearance)
        let source = try #require(String(data: svg, encoding: .utf8))
        #expect(source.contains("<svg") && source.contains("Progress"))
        #expect(source.contains("Done") && source.contains("Pending"))
        let png = try await renderer.exportDiagram(content, format: .png, width: 460, appearance: appearance)
        let bitmap = try #require(NSBitmapImageRep(data: png))
        #expect(bitmap.pixelsWide > 100 && bitmap.pixelsHigh > 100)
    }

    @Test("full Mermaid preview renders the diagram with zoom controls and no bridge or network access", .timeLimit(.minutes(1)))
    func opensDiagramPreview() async throws {
        _ = NSApplication.shared
        let renderer = MarkdownRichContentRenderer()
        let appearance = try #require(NSAppearance(named: .aqua))
        let controller = MarkdownNativeRichPreviewController(content: .init(id: "full", kind: .mermaid, source: "flowchart LR\nA[Start]-->B[Finish]"), renderer: renderer, appearance: appearance)
        defer { controller.close() }
        let window = try #require(controller.window)
        #expect(window.collectionBehavior.contains(.fullScreenPrimary))
        let root = try #require(window.contentView)
        #expect(!descendants(root).contains { $0 is WKWebView })
        let image = try #require(descendants(root).compactMap { $0 as? NSImageView }.first)
        for _ in 0..<500 where image.image == nil { try await Task.sleep(for: .milliseconds(10)) }
        #expect(image.image != nil)
        root.layoutSubtreeIfNeeded()
        let scroll = try #require(descendants(root).compactMap { $0 as? NSScrollView }.first)
        let zoomIn = try #require(descendants(root).compactMap { $0 as? NSButton }.first { $0.accessibilityIdentifier() == "markdown.rich.native-preview.zoom-in" })
        zoomIn.performClick(nil)
        #expect(scroll.magnification > 1)
        let fit = try #require(descendants(root).compactMap { $0 as? NSButton }.first { $0.accessibilityIdentifier() == "markdown.rich.native-preview.fit" })
        fit.performClick(nil)
        #expect(scroll.magnification == 1)
        scroll.magnification = 2
        let start = scroll.contentView.bounds.origin
        let down = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 400, y: 300), modifierFlags: [],
                                                   timestamp: 0, windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        let drag = try #require(NSEvent.mouseEvent(with: .leftMouseDragged, location: NSPoint(x: 300, y: 300), modifierFlags: [],
                                                   timestamp: 0.1, windowNumber: window.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
        image.mouseDown(with: down)
        image.mouseDragged(with: drag)
        image.mouseUp(with: drag)
        #expect(abs(scroll.contentView.bounds.origin.x - start.x - 50) < 0.01)
    }

    @Test("closing a preview releases its controller and decoded image immediately")
    func releasesPreviewOnClose() async throws {
        _ = NSApplication.shared
        let renderer = MarkdownRichContentRenderer()
        let previous = Set(NSApp.windows.map(ObjectIdentifier.init))
        weak var controller: NSWindowController?
        weak var window: NSWindow?
        renderer.openPreview(.init(id: "release", kind: .mermaid, source: "flowchart LR\nA-->B"))
        do {
            let opened = try #require(NSApp.windows.first { !previous.contains(ObjectIdentifier($0)) })
            window = opened
            controller = opened.windowController
            #expect(controller != nil)
            opened.close()
        }
        await Task.yield()
        #expect(controller == nil)
        #expect(window == nil)
    }

    private func waitForSave(_ exporter: MarkdownFileExporter) async throws {
        for _ in 0..<500 where exporter.isSaving { try await Task.sleep(for: .milliseconds(10)) }
        #expect(!exporter.isSaving)
    }

    private func descendants(_ view: NSView) -> [NSView] { view.subviews.flatMap { [$0] + descendants($0) } }
}
