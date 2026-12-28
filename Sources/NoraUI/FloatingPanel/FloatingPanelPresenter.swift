import AppKit
import Hugeicons
import SwiftUI

/// What one floating panel shows and where, read by the view in its window.
@MainActor
@Observable
final class FloatingPanelModel {
    var placement = FloatingPanelPlacement.bottomRight
    var offset = CGSize(width: 8, height: 8)
    var width: CGFloat?
    var height: CGFloat?
    var minWidth: CGFloat?
    var minHeight: CGFloat?
    var maxWidth: CGFloat?
    var maxHeight: CGFloat?
    var resizable = true
    var title: String?
    var closable = true
    var closeIcon: Hugeicon?
    var mask = false
    var maskClosable = true
    var content = AnyView(EmptyView())
    var actions: AnyView?
    var footer: AnyView?
    var environment = EnvironmentValues()
    var onClose: () -> Void = {}

    var shown = false
    /// The content area of the window it floats over.
    var available: CGSize = .zero
    /// Its height with no height given: what its parts ask for.
    var measuredHeight: CGFloat = FloatingPanelMetrics.minHeight
    /// The size a drag gave it, until its width or height is given anew.
    var resized: FloatingPanelSize?
    var resizedFrom: (width: CGFloat?, height: CGFloat?)
    /// How the bottom-right toasts and this panel make room for each other.
    var dodge = ToastDodge.none
    /// Where the panel sits in its window, which `layout` sets.
    var panelFrame: CGRect = .zero

    var showsHeader: Bool {
        title != nil || actions != nil || closable
    }

    var minimum: FloatingPanelSize {
        FloatingPanelSize(width: minWidth ?? FloatingPanelMetrics.minWidth, height: minHeight ?? FloatingPanelMetrics.minHeight)
    }

    /// How far a drag may grow it: what it was given, else the window less 8 points a side.
    var maximum: FloatingPanelSize {
        FloatingPanelSize(width: maxWidth ?? available.width - 16, height: maxHeight ?? available.height - 16)
    }

    /// Its size in the window now: a drag's, else the one given, else the default width and the
    /// height its parts ask for, kept 16 points inside the window and above the toasts it lifts for.
    var size: FloatingPanelSize {
        let drag = resized.flatMap { resizedFrom == (width, height) ? $0 : nil }
        let givenWidth = drag?.width ?? width ?? min(FloatingPanelMetrics.defaultWidth, available.width - 32)
        let givenHeight = drag?.height ?? height ?? measuredHeight
        let capWidth = available.width - 32
        let capHeight = available.height - 32 - dodge.reserve
        return FloatingPanelSize(
            width: max(minimum.width, min(givenWidth, capWidth)),
            height: max(minimum.height, min(givenHeight, capHeight))
        )
    }

    /// The panel's frame in the window's content, from the top left.
    var frameInContent: CGRect {
        let size = size
        let inline = offset.width + (placement == .bottomRight ? dodge.alignInline : 0)
        let block = offset.height + (placement == .bottomRight ? dodge.reserve : 0)
        let x = placement.isLeft ? inline : available.width - inline - size.width
        let y = placement.isTop ? block : available.height - block - size.height
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }
}

/// Shows a floating panel in a borderless window over its anchor's window: the whole window when
/// it has a mask, else only the panel and the room for its shadow, so the window behind stays
/// usable.
@MainActor
final class FloatingPanelPresenter {
    let model = FloatingPanelModel()
    weak var anchor: NSView?
    var keyboard = true
    var afterClose: (() -> Void)?
    var onResize: ((FloatingPanelSize) -> Void)?
    var onResizeEnd: ((FloatingPanelSize) -> Void)?
    weak var toasts: ToastCenter?

    private var window: FloatingPanelWindow?
    private weak var parent: NSWindow?
    private var observers: [NSObjectProtocol] = []
    private var generation = 0
    private var dragStart: (mouse: NSPoint, size: FloatingPanelSize)?
    private(set) var isOpen = false

    func sync(open: Bool) {
        if open, !isOpen { show() }
        if !open, isOpen { hide() }
        if isOpen {
            measure()
            layout()
        }
    }

    /// It slides and grows from its corner; over a backdrop, which shares its window, it only fades.
    private var growth: PopupGrowth? {
        guard !model.mask else { return nil }
        let isTop = model.placement.isTop
        return PopupGrowth(
            x: 0.98, y: 0.98, slide: isTop ? -12 : 12, anchor: isTop ? .topTrailing : .bottomTrailing,
            margin: FloatingPanelMetrics.margin
        )
    }

    private func show() {
        guard let parent = anchor?.window else { return }
        isOpen = true
        generation += 1
        self.parent = parent
        let window = window ?? makeWindow()
        window.appearance = parent.effectiveAppearance
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { model.shown = false }
        measure()
        layout()
        if window.parent == nil { parent.addChildWindow(window, ordered: .above) }
        window.makeKeyAndOrderFront(nil)
        window.contentView?.layoutSubtreeIfNeeded()
        PopupGrowth.reset(window)
        watch(parent)
        let opening = generation
        Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, self.generation == opening else { return }
            self.growth?.grow(window, duration: 0.2)
            withAnimation(FloatingPanelMetrics.enter) { self.model.shown = true }
        }
    }

    private func hide() {
        isOpen = false
        generation += 1
        unwatch()
        toasts?.clearDodge(owner: self)
        if let window { growth?.shrink(window, duration: 0.14) }
        withAnimation(FloatingPanelMetrics.exit) { model.shown = false }
        let closing = generation
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: FloatingPanelMetrics.exitDuration)
            guard let self, self.generation == closing else { return }
            self.removeWindow()
            if let parent = self.parent, parent.isVisible { parent.makeKey() }
            self.afterClose?()
        }
    }

    func tearDown() {
        if isOpen {
            isOpen = false
            unwatch()
            toasts?.clearDodge(owner: self)
        }
        generation += 1
        removeWindow()
    }

    private func removeWindow() {
        guard let window else { return }
        window.parent?.removeChildWindow(window)
        window.orderOut(nil)
    }

    /// The height its parts ask for at its width, when none is given.
    private func measure() {
        guard model.height == nil, let parent, let content = parent.contentView else { return }
        if model.available != content.bounds.size { model.available = content.bounds.size }
        let width = model.size.width
        let probe = NSHostingController(rootView: FloatingPanelSurface(model: model, measuring: true)
            .environment(\.self, model.environment)
            .frame(width: width))
        let fitting = probe.sizeThatFits(in: CGSize(width: width, height: .greatestFiniteMagnitude))
        let measured = ceil(fitting.height)
        if model.measuredHeight != measured { model.measuredHeight = measured }
    }

    /// Places the panel at its corner, works out the toasts' way around it, and sizes the window.
    func layout() {
        guard let parent, let window, let content = parent.contentView else { return }
        let contentFrame = parent.convertToScreen(content.convert(content.bounds, to: nil))
        if model.available != contentFrame.size { model.available = contentFrame.size }
        updateDodge()
        let panel = model.frameInContent
        let margin = FloatingPanelMetrics.margin
        let local = model.mask
            ? CGRect(origin: .zero, size: contentFrame.size)
            : panel.insetBy(dx: -margin, dy: -margin).intersection(CGRect(origin: .zero, size: contentFrame.size))
        let panelFrame = panel.offsetBy(dx: -local.minX, dy: -local.minY)
        if model.panelFrame != panelFrame { model.panelFrame = panelFrame }
        let screen = CGRect(
            x: contentFrame.minX + local.minX,
            y: contentFrame.maxY - local.maxY,
            width: local.width,
            height: local.height
        )
        if window.frame != screen { window.setFrame(screen, display: true) }
    }

    /// A bottom-right panel moves the bottom-right toasts out of its way, measured as if it were
    /// not already lifting for them, so its own lift does not flip the next verdict.
    private func updateDodge() {
        guard model.placement == .bottomRight, let toasts else {
            if model.dodge != .none { model.dodge = .none }
            toasts?.clearDodge(owner: self)
            return
        }
        let reserved = model.dodge.reserve
        let size = model.size
        let capped = size.height >= model.available.height - 32 - reserved - 0.5
        let dodge = ToastDodge.resolve(
            panel: CGSize(width: size.width, height: size.height + (capped ? reserved : 0)),
            offset: model.offset,
            window: model.available
        )
        if model.dodge != dodge { model.dodge = dodge }
        toasts.setDodge(dodge, owner: self)
    }

    // MARK: Resizing

    func resizeChanged(_ handle: FloatingPanelResizeHandle) {
        let mouse = NSEvent.mouseLocation
        if dragStart == nil { dragStart = (mouse, model.size) }
        guard let start = dragStart else { return }
        let delta = CGSize(width: mouse.x - start.mouse.x, height: start.mouse.y - mouse.y)
        let size = FloatingPanelMetrics.resized(start.size, by: delta, handle: handle, min: model.minimum, max: model.maximum)
        model.resized = size
        model.resizedFrom = (model.width, model.height)
        layout()
        onResize?(size)
    }

    func resizeEnded() {
        dragStart = nil
        if let size = model.resized { onResizeEnd?(size) }
    }

    // MARK: Window

    private func makeWindow() -> FloatingPanelWindow {
        let window = FloatingPanelWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.hidesOnDeactivate = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.onEscape = { [weak self] in
            guard let self, self.keyboard, self.isOpen else { return }
            self.model.onClose()
        }
        let host = NSHostingView(rootView: FloatingPanelRoot(model: model, presenter: self))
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

/// The panel's window: it takes the keyboard, so Escape closes the panel.
final class FloatingPanelWindow: NSPanel {
    var onEscape: () -> Void = {}

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onEscape()
    }
}
