import AppKit
import SwiftUI

/// A picture for the viewer, and what it opens from.
public struct ImagePreviewItem {
    let source: ImageSource
    let alt: String
    let options: ImagePreviewOptions
    /// The view it grows from, and goes back to as the viewer closes.
    weak var thumbnail: NSView?
    var asset: ImageAsset?
    /// Shown until the picture has been read.
    var standIn: ImageAsset?
    var objectFit = ImageObjectFit.cover

    /// - Parameters:
    ///   - source: The picture; `options.src` takes its place once it has loaded.
    ///   - alt: What it shows, also the name it is saved under when it has none.
    ///   - options: How it shows.
    ///   - thumbnail: The view it grows from and goes back to; without one it fades.
    ///   - standIn: What the thumbnail shows, seen until the picture has been read.
    ///   - objectFit: How the thumbnail shows it.
    public init(
        _ source: ImageSource, alt: String = "", options: ImagePreviewOptions = ImagePreviewOptions(), thumbnail: NSView? = nil,
        standIn: NSImage? = nil, objectFit: ImageObjectFit = .cover
    ) {
        self.init(source, alt: alt, options: options, thumbnail: thumbnail, asset: nil, objectFit: objectFit)
        self.standIn = standIn.map { ImageAsset(image: $0) }
    }

    init(_ source: ImageSource, alt: String, options: ImagePreviewOptions, thumbnail: NSView?, asset: ImageAsset?, objectFit: ImageObjectFit) {
        self.source = source
        self.alt = alt
        self.options = options
        self.thumbnail = thumbnail
        self.asset = asset
        self.objectFit = objectFit
    }
}

/// Opens pictures in the viewer from anywhere, as LobeHub UI's `useImagePreview` does for a picture
/// that `Image` does not draw: it covers the window with them, one at a time, to zoom, move around
/// in, turn, copy and save. Keep one for as long as the viewer may be up.
@MainActor
public final class ImagePreview {
    /// Told once the viewer has gone.
    public var onClose: (() -> Void)?

    let model = ImageViewerModel()
    private var window: ImageViewerWindow?
    private weak var parent: NSWindow?
    private weak var previousKey: NSWindow?
    private var observers: [NSObjectProtocol] = []
    private var generation = 0
    private weak var hiddenThumbnail: NSView?
    public private(set) var isOpen = false

    public init() {}

    isolated deinit {
        tearDown()
    }

    /// - Parameters:
    ///   - items: The pictures; more than one can be gone through with the arrows.
    ///   - index: The one it opens on.
    ///   - window: The window it covers; else the one its thumbnail is in, or the one in front.
    public func open(_ items: [ImagePreviewItem], at index: Int = 0, in window: NSWindow? = nil) {
        guard items.indices.contains(index), let parent = window ?? items[index].thumbnail?.window ?? NSApp.mainWindow else { return }
        if isOpen { tearDown() }
        isOpen = true
        generation += 1
        self.parent = parent
        previousKey = NSApp.keyWindow
        let viewer = self.window ?? makeWindow()
        viewer.appearance = parent.effectiveAppearance
        layout()
        model.close = { [weak self] in self?.close() }
        model.onShow = { [weak self] in self?.hideThumbnail() }
        model.begin(items, at: index, pixelRatio: parent.backingScaleFactor)
        if viewer.parent == nil { parent.addChildWindow(viewer, ordered: .above) }
        viewer.makeKeyAndOrderFront(nil)
        viewer.contentView?.layoutSubtreeIfNeeded()
        watch(parent)
        items[index].options.onOpenChange?(true)
        let opening = generation
        // On the next pass, once it is laid out, so it grows from the thumbnail and not from a corner.
        DispatchQueue.main.async { [weak self] in
            guard let self, self.isOpen, self.generation == opening else { return }
            self.model.present(from: self.thumbnailFrame())
        }
    }

    public func close() {
        guard isOpen else { return }
        isOpen = false
        generation += 1
        unwatch()
        let closing = generation
        let opener = model.opener
        model.dismiss(to: thumbnailFrame())
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(ImageViewerMotion.duration))
            guard let self, self.generation == closing else { return }
            self.takeWindowAway()
            opener?.options.onOpenChange?(false)
            self.onClose?()
        }
    }

    /// Takes the viewer away at once, as when what opened it goes.
    func tearDown() {
        let wasOpen = isOpen
        let opener = model.opener
        isOpen = false
        generation += 1
        unwatch()
        takeWindowAway()
        guard wasOpen else { return }
        opener?.options.onOpenChange?(false)
        onClose?()
    }

    private func takeWindowAway() {
        showThumbnail()
        guard let window, window.isVisible else { return }
        window.parent?.removeChildWindow(window)
        window.orderOut(nil)
        model.end()
        if let previousKey, previousKey.isVisible { previousKey.makeKey() } else if let parent, parent.isVisible { parent.makeKey() }
    }

    // MARK: The thumbnail

    /// Where the picture on show came from, on the stage. None once it is scrolled out of sight.
    private func thumbnailFrame() -> CGRect? {
        guard let window, let view = model.item?.thumbnail, let host = view.window, host === parent, !view.visibleRect.isEmpty else { return nil }
        let screen = host.convertToScreen(view.convert(view.bounds, to: nil))
        let frame = CGRect(
            x: screen.minX - window.frame.minX, y: window.frame.maxY - screen.maxY, width: screen.width, height: screen.height
        )
        guard frame.width > 0, frame.height > 0 else { return nil }
        guard model.item?.objectFit == .contain, let size = model.asset(at: model.index)?.pixelSize, size.width > 0, size.height > 0 else { return frame }
        let scale = min(frame.width / size.width, frame.height / size.height)
        return frame.insetBy(dx: (frame.width - size.width * scale) / 2, dy: (frame.height - size.height * scale) / 2)
    }

    /// The picture is in the viewer and not in two places.
    private func hideThumbnail() {
        showThumbnail()
        hiddenThumbnail = model.item?.thumbnail
        hiddenThumbnail?.alphaValue = 0
    }

    private func showThumbnail() {
        hiddenThumbnail?.alphaValue = 1
        hiddenThumbnail = nil
    }

    // MARK: The window

    private func layout() {
        guard let parent, let window, let content = parent.contentView else { return }
        let frame = parent.convertToScreen(content.convert(content.bounds, to: nil))
        if window.frame != frame { window.setFrame(frame, display: true) }
    }

    private func makeWindow() -> ImageViewerWindow {
        let window = ImageViewerWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.hidesOnDeactivate = false
        window.acceptsMouseMovedEvents = true
        window.onKey = { [weak self] in self?.model.take(key: $0) ?? false }
        let host = NSHostingView(rootView: ImageViewerRoot(model: model))
        host.sizingOptions = []
        window.contentView = host
        self.window = window
        return window
    }

    private func watch(_ parent: NSWindow) {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: NSWindow.didResizeNotification, object: parent, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.layout() }
        })
        observers.append(center.addObserver(forName: NSWindow.willCloseNotification, object: parent, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.tearDown() }
        })
    }

    private func unwatch() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
    }
}

/// Offers each key to the viewer before a button in it that has the focus.
final class ImageViewerWindow: NSPanel {
    var onKey: (NSEvent) -> Bool = { _ in false }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, onKey(event) { return }
        super.sendEvent(event)
    }
}

enum ImageViewerMotion {
    static let duration = 0.36
    static var curve: CAMediaTimingFunction { CAMediaTimingFunction(controlPoints: 0.16, 1, 0.3, 1) }
    static let animation = Animation.timingCurve(0.16, 1, 0.3, 1, duration: duration)
    static let zoom = 0.25
}
