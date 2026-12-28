import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// What the viewer shows and how it is moved, read by its chrome and drawn by its stage.
@MainActor @Observable
final class ImageViewerModel {
    private(set) var items: [ImagePreviewItem] = []
    private(set) var index = 0
    private(set) var viewport = ImageViewport(stage: .zero, natural: .zero)
    /// Up, or on its way.
    private(set) var isShown = false
    /// The pointer has been still for a while, so the controls are out of the way.
    private(set) var isIdle = false
    private(set) var isCopying = false
    private(set) var isDownloading = false
    private(set) var failed: Set<Int> = []

    let toasts = ToastCenter()

    @ObservationIgnored weak var stage: ImageViewerStage?
    @ObservationIgnored var close: () -> Void = {}
    /// Told as a picture comes on show.
    @ObservationIgnored var onShow: () -> Void = {}
    /// What was clicked, whose `onOpenChange` hears of the viewer.
    @ObservationIgnored private(set) var opener: ImagePreviewItem?
    @ObservationIgnored private var assets: [Int: ImageAsset] = [:]
    @ObservationIgnored private var loads: [Int: Task<Void, Never>] = [:]
    @ObservationIgnored private var openingZoom: CGFloat = 1
    @ObservationIgnored private var pixelRatio: CGFloat = 2
    @ObservationIgnored private var dismissal = ImageWheelDismiss()
    @ObservationIgnored private var idling: Task<Void, Never>?
    @ObservationIgnored private var pointerIsOnControls = false
    @ObservationIgnored private var menuIsOpen = false

    static let idleAfter = Duration.seconds(2)

    var item: ImagePreviewItem? { items.indices.contains(index) ? items[index] : nil }

    /// It is not as it opened: zoomed another way, or turned.
    var isDirty: Bool { !viewport.turn.isClean || abs(viewport.zoom - openingZoom) > ImageViewport.epsilon }

    func asset(at index: Int) -> ImageAsset? { assets[index] }

    // MARK: Coming and going

    func begin(_ items: [ImagePreviewItem], at index: Int, pixelRatio: CGFloat) {
        end()
        self.items = items
        self.pixelRatio = pixelRatio
        opener = items[index]
        for (place, item) in items.enumerated() { assets[place] = item.asset ?? ImageLoader.cached(item.source) ?? item.standIn }
        show(index)
    }

    func present(from frame: CGRect?) {
        onShow()
        withAnimation(ImageViewerMotion.animation) { isShown = true }
        stage?.present(from: frame)
        wake()
    }

    func dismiss(to frame: CGRect?) {
        idling?.cancel()
        withAnimation(ImageViewerMotion.animation) { isShown = false }
        stage?.dismiss(to: frame)
    }

    func end() {
        idling?.cancel()
        loads.values.forEach { $0.cancel() }
        loads = [:]
        assets = [:]
        failed = []
        items = []
        opener = nil
        isShown = false
        isIdle = false
        menuIsOpen = false
        pointerIsOnControls = false
        dismissal = ImageWheelDismiss()
    }

    /// Goes to a picture, as it opens: turned back, at the zoom it asks for.
    private func show(_ index: Int) {
        self.index = index
        settle()
        for near in [index, index + 1, index - 1] where items.indices.contains(near) { load(near) }
    }

    func go(_ step: Int) {
        guard items.indices.contains(index + step) else { return }
        show(index + step)
        stage?.slide(by: step)
        onShow()
    }

    /// The viewport of a picture as it opens.
    func opening(_ index: Int, stage: CGSize) -> ImageViewport {
        let options = items[index].options
        var viewport = ImageViewport(stage: stage, natural: assets[index]?.pixelSize ?? .zero)
        viewport.fillsStage = options.src != nil && options.src != items[index].source
        viewport.zoom = viewport.openingZoom(
            options.defaultZoom ?? .auto, threshold: options.autoZoomThreshold ?? ImageViewport.defaultAutoZoomThreshold, pixelRatio: pixelRatio
        )
        viewport.maxScale = max(options.maxScale ?? ImageViewport.defaultMaxScale, viewport.zoom, 1)
        return viewport
    }

    private func settle() {
        guard items.indices.contains(index) else { return }
        viewport = opening(index, stage: viewport.stage)
        openingZoom = viewport.zoom
    }

    /// The stage has another size. A picture left as it opened opens again in it.
    func resize(_ size: CGSize) {
        guard size != viewport.stage else { return }
        let wasDirty = isDirty
        viewport.stage = size
        if wasDirty { viewport.clamp() } else { settle() }
        stage?.draw(animated: false)
    }

    // MARK: Loading

    /// Loads the picture, then the larger one that takes its place.
    private func load(_ index: Int) {
        guard loads[index] == nil else { return }
        let item = items[index]
        loads[index] = Task { [weak self] in
            let shown = self?.assets[index]
            if shown == nil || shown === item.standIn {
                do { self?.loaded(try await ImageLoader.load(item.source), at: index) } catch { self?.failed(at: index) }
            }
            guard let larger = item.options.src, larger != item.source, !Task.isCancelled,
                  let asset = try? await ImageLoader.load(larger) else { return }
            self?.loaded(asset, at: index)
        }
    }

    private func loaded(_ asset: ImageAsset, at index: Int) {
        guard !Task.isCancelled, items.indices.contains(index) else { return }
        assets[index] = asset
        failed.remove(index)
        if index == self.index {
            if isDirty, viewport.natural != .zero {
                viewport.natural = asset.pixelSize
                viewport.clamp()
            } else {
                settle()
            }
        }
        stage?.draw(animated: false)
    }

    private func failed(at index: Int) {
        guard !Task.isCancelled, assets[index] == nil else { return }
        failed.insert(index)
    }

    // MARK: Zooming and turning

    func zoom(to zoom: CGFloat, around anchor: CGPoint = .zero, animated: Bool = true) {
        guard viewport.natural != .zero else { return }
        viewport.zoom(to: zoom, around: anchor)
        stage?.draw(animated: animated)
    }

    func zoomIn() { zoom(to: viewport.zoom * 1.5) }
    func zoomOut() { zoom(to: viewport.zoom / 1.5) }

    func toggleActualSize() {
        let actual = viewport.actualZoom
        viewport.maxScale = max(viewport.maxScale, actual)
        zoom(to: abs(viewport.zoom - actual) < ImageViewport.epsilon ? 1 : actual)
    }

    func doubleClick(at anchor: CGPoint) {
        zoom(to: viewport.isAtFit ? viewport.doubleClickZoom : 1, around: anchor)
    }

    func pan(by delta: CGSize) {
        viewport.pan(by: delta)
        stage?.draw(animated: false)
    }

    func reset() {
        settle()
        stage?.draw(animated: true)
    }

    func turn(_ quarters: Int) {
        viewport.turn.quarters += quarters
        viewport.zoom = 1
        viewport.offset = .zero
        stage?.draw(animated: true)
    }

    func flip(horizontally: Bool) {
        if horizontally { viewport.turn.flipX.toggle() } else { viewport.turn.flipY.toggle() }
        stage?.draw(animated: true)
    }

    // MARK: Input

    /// - Parameters:
    ///   - up: How far up it was scrolled, which zooms in.
    ///   - anchor: The pointer, from the stage's middle.
    func scroll(up: CGFloat, at anchor: CGPoint, zooms: Bool, time: TimeInterval) {
        wake()
        let closes = dismissal.scrolled(
            down: zooms ? -1 : -up, isAtFit: viewport.isAtFit, canClose: viewport.turn.isClean, at: time
        )
        if closes { return close() }
        zoom(to: viewport.zoom * exp(up / 450), around: anchor, animated: false)
    }

    /// Whether the viewer had use for a key.
    func take(key event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty, !menuIsOpen else { return false }
        wake()
        switch event.keyCode {
        case 53:
            if isDirty { reset() } else { close() }
            return true
        case 123:
            go(-1)
            return true
        case 124:
            go(1)
            return true
        default:
            break
        }
        switch event.charactersIgnoringModifiers {
        case "0": reset()
        case "+", "=": zoomIn()
        case "-", "_": zoomOut()
        default: return false
        }
        return true
    }

    // MARK: The controls

    func pointer(onControls: Bool) {
        pointerIsOnControls = onControls
        wake()
    }

    func menu(isOpen: Bool) {
        menuIsOpen = isOpen
        wake()
    }

    /// Something was done, so the controls show, and go again once nothing is for a while.
    func wake() {
        if isIdle { withAnimation(.easeOut(duration: 0.2)) { isIdle = false } }
        idling?.cancel()
        idling = Task { [weak self] in
            try? await Task.sleep(for: Self.idleAfter)
            guard !Task.isCancelled, let self, self.isShown, !self.pointerIsOnControls, !self.menuIsOpen else { return }
            withAnimation(.easeOut(duration: 0.2)) { self.isIdle = true }
        }
    }

    // MARK: Copying and saving

    private var source: ImageSource? { item.map { $0.options.src ?? $0.source } }

    private func fetch() async throws -> ImageAsset {
        guard let item, let source else { throw ImageLoader.Unreadable() }
        guard let fetchImage = item.options.fetchImage else { return try await ImageLoader.load(source) }
        let data = try await fetchImage(source)
        if let asset = ImageAsset(data: data) { return asset }
        guard let image = NSImage(data: data) else { throw ImageLoader.Unreadable() }
        return ImageAsset(image: image, data: data, type: .svg)
    }

    func copy(to pasteboard: NSPasteboard = .general) async {
        isCopying = true
        defer { isCopying = false }
        guard let asset = try? await fetch(), let png = await Task.detached(operation: { asset.png() }).value else {
            toasts.error("Copy Failed")
            return
        }
        pasteboard.clearContents()
        pasteboard.setData(png, forType: .png)
        toasts.success("Copy Success")
    }

    func download() async {
        guard let source, let item else { return }
        isDownloading = true
        defer { isDownloading = false }
        do {
            if let onDownload = item.options.onDownload {
                try await onDownload(source)
            } else {
                let asset = try await fetch()
                guard let data = asset.data ?? asset.png() else { throw ImageLoader.Unreadable() }
                guard let url = await Self.chooseFile(Self.fileName(source, alt: item.alt, type: asset.data == nil ? .png : asset.type)) else { return }
                try data.write(to: url, options: .atomic)
                toasts.success("Download Success")
            }
        } catch {
            toasts.error("Download Failed")
        }
    }

    private static func chooseFile(_ name: String) async -> URL? {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = name
        return await panel.begin() == .OK ? panel.url : nil
    }

    /// The name in the picture's address, else what it shows, with the ending its kind has.
    static func fileName(_ source: ImageSource, alt: String, type: UTType?) -> String {
        var name = ""
        switch source {
        case let .provided(provider):
            name = provider.name
        case let .address(address) where !address.hasPrefix("data:"):
            name = address.hasPrefix("/") ? URL(filePath: address).lastPathComponent : URL(string: address)?.lastPathComponent ?? ""
        case .address, .image:
            break
        }
        if name.isEmpty || name == "/" { name = alt.replacing("/", with: "-") }
        if name.isEmpty { name = "image" }
        let ending = type?.preferredFilenameExtension
        guard let ending, UTType(filenameExtension: (name as NSString).pathExtension)?.conforms(to: .image) != true else { return name }
        return name + "." + (ending == "jpeg" ? "jpg" : ending)
    }
}
