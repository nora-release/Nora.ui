import AppKit
import SwiftUI

/// What one modal shows and how, read by the views in its window.
@MainActor
@Observable
final class ModalModel {
    var width: WindowLength?
    var height: WindowLength?
    var mask = true
    var maskClosable = true
    var draggable = false
    var content = AnyView(EmptyView())
    var environment = EnvironmentValues()
    /// Asked to close it: by Escape, its close button, or a click outside it.
    var onDismiss: () -> Void = {}

    /// Faded in, with the backdrop.
    var shown = false
    /// The window's content it sits over.
    var available: CGSize = .zero
    var panelSize: CGSize = .zero
    var dragOffset: CGSize = .zero
    var fullscreen = false
    /// Counts clicks outside that may not close it; each shakes it.
    var denials = 0

    @ObservationIgnored private var dragStart: CGSize?

    /// Its body takes the height it is given rather than its own.
    var fills: Bool { height != nil || fullscreen }

    var context: ModalContext {
        ModalContext { [weak self] in
            self?.onDismiss()
        } setCanDismissByClickOutside: { [weak self] value in
            self?.maskClosable = value
        }
    }

    func outsidePress() {
        if maskClosable { onDismiss() } else { denials += 1 }
    }

    func drag(_ translation: CGSize) {
        guard draggable, !fullscreen else { return }
        let start = dragStart ?? dragOffset
        dragStart = start
        let moved = CGSize(width: start.width + translation.width, height: start.height + translation.height)
        dragOffset = ModalMetrics.clamp(moved, panel: panelSize, in: available)
    }

    func dragEnded() {
        dragStart = nil
    }

    func reset() {
        fullscreen = false
        dragOffset = .zero
        dragStart = nil
    }
}

/// Shows a modal in a borderless window over the whole of its anchor's window, which cannot be
/// used until it closes.
@MainActor
final class ModalPresenter {
    let model = ModalModel()
    weak var anchor: NSView?
    var keyboard = true
    var afterOpenChange: ((Bool) -> Void)?

    private var window: ModalWindow?
    private weak var parent: NSWindow?
    /// The window that had the keyboard before, which has it back after: another modal, maybe.
    private weak var previousKey: NSWindow?
    private var observers: [NSObjectProtocol] = []
    private var generation = 0
    private(set) var isOpen = false

    func sync(open: Bool) {
        if open, !isOpen { show() }
        if !open, isOpen { hide() }
        if isOpen { layout() }
    }

    private func show() {
        guard let parent = anchor?.window else { return }
        isOpen = true
        generation += 1
        self.parent = parent
        previousKey = NSApp.keyWindow
        let window = window ?? makeWindow()
        window.appearance = parent.effectiveAppearance
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) {
            model.reset()
            model.shown = false
        }
        layout()
        if window.parent == nil { parent.addChildWindow(window, ordered: .above) }
        window.makeKeyAndOrderFront(nil)
        window.contentView?.layoutSubtreeIfNeeded()
        watch(parent)
        let opening = generation
        Task { @MainActor [weak self] in
            await Task.yield()
            guard let self, self.generation == opening else { return }
            withAnimation(ModalMetrics.enter) { self.model.shown = true }
            try? await Task.sleep(for: ModalMetrics.enterDuration)
            guard self.generation == opening else { return }
            self.afterOpenChange?(true)
        }
    }

    private func hide() {
        isOpen = false
        generation += 1
        unwatch()
        withAnimation(ModalMetrics.exit) { model.shown = false }
        let closing = generation
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: ModalMetrics.exitDuration)
            guard let self, self.generation == closing else { return }
            self.takeWindowAway()
            self.model.reset()
            self.afterOpenChange?(false)
        }
    }

    /// Takes the modal away at once, as when its view goes.
    func tearDown() {
        if isOpen {
            isOpen = false
            unwatch()
        }
        generation += 1
        takeWindowAway()
    }

    private func takeWindowAway() {
        guard let window, window.isVisible else { return }
        window.parent?.removeChildWindow(window)
        window.orderOut(nil)
        if let previousKey, previousKey.isVisible {
            previousKey.makeKey()
        } else if let parent, parent.isVisible {
            parent.makeKey()
        }
    }

    private func layout() {
        guard let parent, let window, let content = parent.contentView else { return }
        let frame = parent.convertToScreen(content.convert(content.bounds, to: nil))
        if model.available != frame.size {
            model.available = frame.size
            model.dragOffset = ModalMetrics.clamp(model.dragOffset, panel: model.panelSize, in: frame.size)
        }
        if window.frame != frame { window.setFrame(frame, display: true) }
    }

    private func makeWindow() -> ModalWindow {
        let window = ModalWindow(contentRect: .zero, styleMask: [.borderless], backing: .buffered, defer: false)
        window.hidesOnDeactivate = false
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.isReleasedWhenClosed = false
        window.onEscape = { [weak self] in
            guard let self, self.keyboard, self.isOpen else { return }
            self.model.onDismiss()
        }
        let host = NSHostingView(rootView: ModalWindowRoot(model: model))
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

/// The modal's window: it takes the keyboard, so Escape reaches the topmost modal only.
final class ModalWindow: NSPanel {
    var onEscape: () -> Void = {}

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_: Any?) {
        onEscape()
    }
}

/// The zero-sized view that finds the modal's window and keeps the presenter in step, after
/// SwiftUI's update rather than in it.
struct ModalAnchor: NSViewRepresentable {
    let presenter: ModalPresenter
    let configure: (EnvironmentValues) -> Void
    let sync: () -> Void

    func makeNSView(context _: Context) -> DrawerAnchorView {
        DrawerAnchorView()
    }

    func updateNSView(_ view: DrawerAnchorView, context: Context) {
        presenter.anchor = view
        configure(context.environment)
        view.onWindow = sync
        view.scheduleSync()
    }

    static func dismantleNSView(_ view: DrawerAnchorView, coordinator _: ()) {
        view.onWindow = nil
    }
}
