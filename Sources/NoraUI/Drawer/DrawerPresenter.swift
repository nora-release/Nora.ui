import AppKit
import Hugeicons
import SwiftUI

/// What one drawer shows and how, read by the view in its window.
@MainActor
@Observable
final class DrawerModel {
    var placement = DrawerPlacement.right
    var width: WindowLength?
    var height: WindowLength?
    var title: String?
    var noHeader = false
    var mask = true
    var maskClosable = true
    var closable = true
    var closeIcon: Hugeicon?
    var push = DrawerPush.default
    var containerMaxWidth: CGFloat?
    var sidebarWidth: CGFloat?
    var content = AnyView(EmptyView())
    var extra: AnyView?
    var footer: AnyView?
    var sidebar: AnyView?
    var environment = EnvironmentValues()
    var onClose: () -> Void = {}

    /// Slid in, and the mask faded up.
    var shown = false
    /// The size of the window it covers, which its width or height is a share of.
    var available: CGSize = .zero
    /// Told by drawers opened inside this one, so it steps aside.
    let children = DrawerPushParent()

    /// The drawer's width for a side placement, its height for a top or bottom one.
    var length: CGFloat {
        let along = placement.isHorizontal ? available.width : available.height
        let given = placement.isHorizontal ? width : height
        return (given ?? .points(DrawerMetrics.defaultLength)).resolve(in: along)
    }

    /// It fills the window: no radius, no edge, no shadow.
    var flush: Bool {
        (placement.isHorizontal ? width : height)?.fills ?? false
    }

    var pushOffset: CGFloat {
        children.pushed ? push.distance * placement.pushSign : 0
    }

    var showsHeader: Bool {
        !noHeader && (title != nil || closable || extra != nil)
    }
}

/// Shows a drawer in a borderless window over its anchor's window: the whole window when it has a
/// mask, else only the drawer's strip, so the rest of the window stays usable.
@MainActor
final class DrawerPresenter {
    let model = DrawerModel()
    weak var anchor: NSView?
    var keyboard = true
    var afterOpenChange: ((Bool) -> Void)?

    private var window: DrawerWindow?
    private weak var parent: NSWindow?
    private var observers: [NSObjectProtocol] = []
    private var pushParent: DrawerPushParent?
    private var generation = 0
    private(set) var isOpen = false

    /// Opens or closes the drawer to match `open`, once the anchor is in a window.
    func sync(open: Bool, pushParent: DrawerPushParent?) {
        if open, !isOpen { show(pushParent: pushParent) }
        if !open, isOpen { hide() }
        if isOpen { layout() }
    }

    private func show(pushParent: DrawerPushParent?) {
        guard let parent = anchor?.window else { return }
        isOpen = true
        generation += 1
        self.parent = parent
        self.pushParent = pushParent
        pushParent?.childOpened()
        let window = window ?? makeWindow()
        window.appearance = parent.effectiveAppearance
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) { model.shown = false }
        layout()
        if window.parent == nil { parent.addChildWindow(window, ordered: .above) }
        window.makeKeyAndOrderFront(nil)
        window.contentView?.layoutSubtreeIfNeeded()
        watch(parent)
        let opening = generation
        Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, self.generation == opening else { return }
            withAnimation(DrawerMetrics.enter) { self.model.shown = true }
            try? await Task.sleep(for: DrawerMetrics.enterDuration)
            guard self.generation == opening else { return }
            self.afterOpenChange?(true)
        }
    }

    private func hide() {
        isOpen = false
        generation += 1
        unwatch()
        pushParent?.childClosed()
        pushParent = nil
        withAnimation(DrawerMetrics.exit) { model.shown = false }
        let closing = generation
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: DrawerMetrics.exitDuration)
            guard let self, self.generation == closing, let window = self.window else { return }
            window.parent?.removeChildWindow(window)
            window.orderOut(nil)
            if let parent = self.parent, parent.isVisible { parent.makeKey() }
            self.afterOpenChange?(false)
        }
    }

    /// Takes the drawer away at once, as when its view goes.
    func tearDown() {
        if isOpen {
            isOpen = false
            unwatch()
            pushParent?.childClosed()
            pushParent = nil
        }
        generation += 1
        if let window {
            window.parent?.removeChildWindow(window)
            window.orderOut(nil)
        }
    }

    /// Covers the parent's content, or with no mask only the drawer's strip with room for its
    /// shadow and a push.
    private func layout() {
        guard let parent, let window, let content = parent.contentView else { return }
        let frame = parent.convertToScreen(content.convert(content.bounds, to: nil))
        if model.available != frame.size { model.available = frame.size }
        window.setFrame(model.mask ? frame : strip(of: frame), display: true)
    }

    private func strip(of frame: CGRect) -> CGRect {
        let reach = model.length + 40 + model.push.distance
        switch model.placement {
        case .left: return CGRect(x: frame.minX, y: frame.minY, width: min(reach, frame.width), height: frame.height)
        case .right: return CGRect(x: max(frame.minX, frame.maxX - reach), y: frame.minY, width: min(reach, frame.width), height: frame.height)
        case .top: return CGRect(x: frame.minX, y: max(frame.minY, frame.maxY - reach), width: frame.width, height: min(reach, frame.height))
        case .bottom: return CGRect(x: frame.minX, y: frame.minY, width: frame.width, height: min(reach, frame.height))
        }
    }

    private func makeWindow() -> DrawerWindow {
        let window = DrawerWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.hidesOnDeactivate = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.onEscape = { [weak self] in
            guard let self, self.keyboard, self.isOpen else { return }
            self.model.onClose()
        }
        let host = NSHostingView(rootView: DrawerRoot(model: model))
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

/// The drawer's window: it takes the keyboard, so Escape reaches the topmost drawer only.
final class DrawerWindow: NSPanel {
    var onEscape: () -> Void = {}

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onEscape()
    }
}
