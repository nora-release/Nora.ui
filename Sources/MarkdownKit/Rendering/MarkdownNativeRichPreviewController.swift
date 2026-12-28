import AppKit
import ContentKit
import Hugeicons

@MainActor
final class MarkdownNativeRichPreviewController: NSWindowController, NSWindowDelegate {
    var onClose: (() -> Void)?
    private let root = MarkdownNativeRichPreviewRoot()
    private let scroller = NSScrollView()
    private let imageView = MarkdownPannableDiagramView()
    private let status = NSTextField(labelWithString: "Preparing preview…")
    private let zoomOutButton = MarkdownActionButton()
    private let zoomInButton = MarkdownActionButton()
    private let fitButton = MarkdownActionButton()
    private var task: Task<Void, Never>?

    init(content: RichContent, renderer: MarkdownRichContentRenderer, appearance: NSAppearance) {
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 900, height: 650), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 420, height: 300)
        window.collectionBehavior.insert(.fullScreenPrimary)
        window.title = content.title ?? "Preview"
        window.contentView = root
        window.appearance = appearance
        super.init(window: window)
        window.delegate = self
        root.onLayout = { [weak self] in self?.layoutContent() }
        scroller.drawsBackground = false
        scroller.hasHorizontalScroller = true
        scroller.hasVerticalScroller = true
        scroller.autohidesScrollers = true
        scroller.allowsMagnification = true
        scroller.minMagnification = 0.1
        scroller.maxMagnification = 8
        scroller.documentView = imageView
        imageView.imageScaling = .scaleProportionallyUpOrDown
        imageView.setAccessibilityIdentifier("markdown.rich.native-preview.image")
        root.addSubview(scroller)
        status.font = MarkdownFont.body(ofSize: 14)
        status.textColor = MarkdownStyle.secondaryText
        status.alignment = .center
        root.addSubview(status)
        for (button, icon, label, action) in [
            (zoomOutButton, Hugeicon.zoomOut, "Zoom out", #selector(zoomOut)),
            (zoomInButton, Hugeicon.zoomIn, "Zoom in", #selector(zoomIn))
        ] {
            button.image = .hugeiconTemplate(icon, size: 16)
            button.imagePosition = .imageOnly
            button.setAccessibilityLabel(label)
            button.toolTip = label
            button.target = self
            button.action = action
            root.addSubview(button)
        }
        zoomOutButton.setAccessibilityIdentifier("markdown.rich.native-preview.zoom-out")
        zoomInButton.setAccessibilityIdentifier("markdown.rich.native-preview.zoom-in")
        fitButton.title = "Fit"
        fitButton.target = self
        fitButton.action = #selector(fit)
        fitButton.setAccessibilityIdentifier("markdown.rich.native-preview.fit")
        root.addSubview(fitButton)
        setZoomEnabled(false)
        window.center()
        task = Task { [weak self, weak renderer] in
            do {
                guard let renderer else { return }
                let rendered = try await renderer.render(content, width: 1600, appearance: appearance, includePNG: true)
                try Task.checkCancellation()
                guard let self else { return }
                imageView.image = rendered.diagramPNG.flatMap(NSImage.init(data:)) ?? rendered.image
                status.isHidden = true
                setZoomEnabled(true)
                fit()
            } catch {
                guard let self, !Task.isCancelled else { return }
                status.stringValue = "Preview unavailable"
                status.toolTip = content.source
            }
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func layoutContent() {
        scroller.frame = NSRect(x: 0, y: 48, width: root.bounds.width, height: max(0, root.bounds.height - 48))
        if abs(scroller.magnification - 1) < 0.001 { imageView.frame = NSRect(origin: .zero, size: scroller.contentSize) }
        status.frame = NSRect(x: 16, y: root.bounds.midY - 12, width: max(0, root.bounds.width - 32), height: 24)
        zoomOutButton.frame = NSRect(x: 12, y: 8, width: 32, height: 32)
        fitButton.frame = NSRect(x: 48, y: 8, width: 48, height: 32)
        zoomInButton.frame = NSRect(x: 100, y: 8, width: 32, height: 32)
    }

    private func setZoomEnabled(_ enabled: Bool) { for button in [zoomOutButton, zoomInButton, fitButton] { button.isEnabled = enabled } }
    @objc private func zoomOut() { scroller.magnification = max(scroller.minMagnification, scroller.magnification / 1.25) }
    @objc private func zoomIn() { scroller.magnification = min(scroller.maxMagnification, scroller.magnification * 1.25) }
    @objc private func fit() {
        scroller.magnification = 1
        imageView.frame = NSRect(origin: .zero, size: scroller.contentSize)
        scroller.contentView.scroll(to: .zero)
    }
    func windowWillClose(_: Notification) {
        task?.cancel()
        task = nil
        imageView.endDragging()
        imageView.image = nil
        onClose?()
    }
}

@MainActor
private final class MarkdownNativeRichPreviewRoot: NSView {
    var onLayout: (() -> Void)?
    override var isFlipped: Bool { true }
    override func layout() { super.layout(); onLayout?() }
    override func draw(_ dirtyRect: NSRect) { MarkdownStyle.surface.setFill(); dirtyRect.intersection(bounds).fill() }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); needsDisplay = true }
}

@MainActor
private final class MarkdownPannableDiagramView: NSImageView {
    private var dragStart: NSPoint?
    private var scrollStart: NSPoint?
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func mouseDown(with event: NSEvent) {
        guard let scroller = enclosingScrollView else { return }
        dragStart = event.locationInWindow
        scrollStart = scroller.contentView.bounds.origin
        NSCursor.closedHand.push()
    }
    override func mouseDragged(with event: NSEvent) {
        guard let dragStart, let scrollStart, let scroller = enclosingScrollView else { return }
        let point = event.locationInWindow
        scroller.contentView.scroll(to: NSPoint(x: scrollStart.x + (dragStart.x - point.x) / scroller.magnification,
                                               y: scrollStart.y + (dragStart.y - point.y) / scroller.magnification))
        scroller.reflectScrolledClipView(scroller.contentView)
    }
    override func mouseUp(with event: NSEvent) { endDragging() }
    func endDragging() {
        if dragStart != nil { NSCursor.pop() }
        dragStart = nil
        scrollStart = nil
    }
}
