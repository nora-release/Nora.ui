import AppKit
import SwiftUI

/// What the floating card shows, which the presenter changes and the card follows.
@MainActor @Observable
final class TooltipBubbleModel {
    var content = TooltipContent(title: AnyView(EmptyView()), hotkey: nil, arrow: false, placement: .top)
    var contentID = UUID()
    var size = CGSize.zero
    var side = TooltipPlacement.Side.top
    var arrowOffset: CGFloat = 0
    var isShown = false
}

/// One trigger's tooltip as the presenter needs it.
@MainActor
struct TooltipRequest {
    let id: UUID
    weak var anchor: NSView?
    var content: TooltipContent
    var openDelay: Int
    var closeDelay: Int
    /// Told when the tooltip hides, on its own or because another took its place.
    var onHide: () -> Void = {}
    /// Told when the tooltip comes up.
    var onShow: () -> Void = {}
}

/// Shows one tooltip at a time in a borderless window above the trigger's, which takes no clicks.
/// A standalone tooltip has its own; a `TooltipGroup` shares one, so moving between its triggers
/// opens the next at once and the card glides to it.
@MainActor
final class TooltipPresenter {
    private let model = TooltipBubbleModel()
    private var panel: NSPanel?
    private var shownID: UUID?
    private var shownFrame: CGRect?
    private var pending: Task<Void, Never>?
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    /// Raised each time it shows or hides, so a hide that finished late leaves a later show alone.
    private var generation = 0
    private var onHide: () -> Void = {}

    var visibleID: UUID? { shownID }

    /// The pointer came onto a trigger: show its tooltip after its delay, or at once while the
    /// tooltip of another of this presenter's triggers is up.
    func enter(_ request: TooltipRequest) {
        pending?.cancel()
        if shownID != nil {
            show(request)
            return
        }
        schedule(after: request.openDelay) { [weak self] in self?.show(request) }
    }

    /// The pointer left a trigger: hide its tooltip after its delay, or stop it opening.
    func leave(_ id: UUID, closeDelay: Int) {
        pending?.cancel()
        guard shownID == id else { return }
        schedule(after: closeDelay) { [weak self] in self?.hide() }
    }

    /// Changes what a shown tooltip says without moving it.
    func update(_ request: TooltipRequest) {
        guard shownID == request.id else { return }
        show(request, morph: false)
    }

    func show(_ request: TooltipRequest, morph: Bool = true) {
        pending?.cancel()
        guard let anchor = request.anchor, let parent = anchor.window, parent.isVisible else { return }
        let size = Self.measure(request.content)
        let trigger = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screen = (parent.screen ?? NSScreen.main)?.visibleFrame ?? trigger.insetBy(dx: -800, dy: -800)
        let layout = TooltipLayout.place(size, against: trigger, placement: request.content.placement, arrow: request.content.arrow, in: screen)
        let frame = layout.card.insetBy(dx: -TooltipMetrics.margin, dy: -TooltipMetrics.margin)

        generation += 1
        let switching = shownID != nil && shownID != request.id
        let glides = morph && switching && shownFrame.map { Self.distance($0, frame) <= TooltipMetrics.morphDistance } == true
        let panel = panel ?? makePanel(parent: parent)
        panel.appearance = parent.effectiveAppearance

        let apply = {
            self.model.content = request.content
            self.model.size = size
            self.model.side = layout.side
            self.model.arrowOffset = layout.arrowOffset
        }
        if glides {
            withAnimation(.spring(duration: 0.38, bounce: 0.15)) {
                apply()
                model.contentID = request.id
            }
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.3
                context.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1)
                panel.animator().setFrame(frame, display: true)
            }
        } else {
            var instant = Transaction()
            instant.disablesAnimations = true
            withTransaction(instant) {
                if switching { model.isShown = false }
                apply()
                model.contentID = request.id
            }
            panel.setFrame(frame, display: true)
        }
        if switching { onHide() }
        if shownID != request.id { request.onShow() }
        onHide = request.onHide
        shownID = request.id
        shownFrame = frame
        if panel.parent !== parent {
            panel.parent?.removeChildWindow(panel)
            parent.addChildWindow(panel, ordered: .above)
        }
        panel.level = parent.level
        panel.orderFront(nil)
        if !model.isShown {
            // Laid out at its place first, then grown on the next pass: a window shown for the first
            // time would otherwise animate its content in from its corner.
            panel.contentView?.layoutSubtreeIfNeeded()
            let showing = generation
            DispatchQueue.main.async { [weak self] in
                guard let self, self.generation == showing, !self.model.isShown else { return }
                withAnimation(.spring(duration: 0.28, bounce: 0.25)) { self.model.isShown = true }
            }
        }
        watch(parent: parent)
    }

    func hide() {
        pending?.cancel()
        guard shownID != nil else { return }
        shownID = nil
        shownFrame = nil
        unwatch()
        generation += 1
        let hiding = generation
        withAnimation(.timingCurve(0.4, 0, 1, 1, duration: 0.1)) { model.isShown = false }
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(120))
            guard let self, self.generation == hiding, let panel = self.panel else { return }
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
        let told = onHide
        onHide = {}
        told()
    }

    /// Hides at once, as when its trigger goes away.
    func remove(_ id: UUID) {
        if shownID == id { hide() }
    }

    private func schedule(after milliseconds: Int, _ action: @escaping @MainActor () -> Void) {
        pending = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(max(milliseconds, 0)))
            guard !Task.isCancelled else { return }
            action()
        }
    }

    private func makePanel(parent _: NSWindow) -> NSPanel {
        let panel = TooltipPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        let host = NSHostingView(rootView: TooltipBubble(model: model))
        host.sizingOptions = []
        panel.contentView = host
        self.panel = panel
        return panel
    }

    /// A press, a key or a scroll anywhere puts the tooltip away, as does its window moving.
    private func watch(parent: NSWindow) {
        guard monitors.isEmpty else { return }
        let events = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown, .scrollWheel]) { [weak self] event in
            self?.hide()
            return event
        }
        monitors = [events].compactMap { $0 }
        let center = NotificationCenter.default
        for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.didResignKeyNotification, NSWindow.willCloseNotification] {
            observers.append(center.addObserver(forName: name, object: parent, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.hide() }
            })
        }
    }

    private func unwatch() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
    }

    /// The card's size: its content on one line, or 320 pt wide and wrapping when it is longer.
    static func measure(_ content: TooltipContent) -> CGSize {
        let controller = NSHostingController(rootView: TooltipCard(content: content))
        let unbounded = CGFloat.greatestFiniteMagnitude
        let natural = controller.sizeThatFits(in: CGSize(width: unbounded, height: unbounded))
        let width = ceil(min(natural.width, TooltipMetrics.maxWidth))
        let height = controller.sizeThatFits(in: CGSize(width: width, height: unbounded)).height
        return CGSize(width: width, height: ceil(height))
    }

    private static func distance(_ a: CGRect, _ b: CGRect) -> CGFloat {
        hypot(a.midX - b.midX, a.midY - b.midY)
    }
}

private final class TooltipPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// Hands the trigger's own view to the tooltip, which places its card against it.
struct TooltipAnchor: NSViewRepresentable {
    let resolve: (NSView) -> Void

    func makeNSView(context _: Context) -> NSView {
        let view = TooltipAnchorView()
        DispatchQueue.main.async { resolve(view) }
        return view
    }

    func updateNSView(_ view: NSView, context _: Context) {}
}

private final class TooltipAnchorView: NSView {
    override func hitTest(_: NSPoint) -> NSView? { nil }
}
