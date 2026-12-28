import AppKit
import SwiftUI

/// Whether a card a `PopupCardPresenter` shows is up, which its view animates.
@MainActor @Observable
final class PopupCardModel {
    var content = AnyView(EmptyView())
    var isShown = false
    /// The side of the trigger the card is on, which it grows from.
    var side = Placement.Side.bottom
    /// How far along that side the trigger's middle is, which an arrow points at.
    var arrowOffset: CGFloat = 0
    var cardSize = CGSize.zero
}

/// Shows a card that can be pointed at and clicked, such as a citation's or a popover's, in a
/// borderless window beside its trigger. It stays up while the pointer is on the trigger or the
/// card, and goes on a click elsewhere, Escape, or its window moving.
@MainActor
final class PopupCardPresenter {
    weak var anchor: NSView?
    /// Told when the card goes on its own, so the trigger's open state follows.
    var onClose: () -> Void = {}
    /// Lets the card take the keyboard, for a field in it; the trigger's window going inactive
    /// then leaves it up while the card is the key window.
    var acceptsKey = false
    /// Whether the card goes once the pointer has left it and the trigger; one opened by a click stays.
    var closesOnHoverEnd = true
    /// Offered each key pressed while the card is up, but Escape; true takes it.
    var onKey: (NSEvent) -> Bool = { _ in false }
    /// Told when Escape is about to close the card.
    var onEscape: () -> Void = {}
    /// Keeps the card up whatever is clicked, as while a colour is picked from the screen.
    var isHeld = false
    /// Leaves the card up while another app is used, as while a file is dragged over from the Finder.
    var staysForOtherApps = false
    /// Whether scrolling what is under the card puts it away, for a trigger that scrolls with it.
    var closesOnScroll = false
    /// How long the card waits after the pointer leaves the trigger and the card.
    var hoverCloseDelay = PopupCardMetrics.hoverCloseDelay

    let model = PopupCardModel()
    private var panel: PopupCardPanel?
    private var monitors: [Any] = []
    private var anchorClicks: Any?
    private var observers: [NSObjectProtocol] = []
    private var pendingClose: Task<Void, Never>?
    /// The triggers the pointer is on, by their anchors: in a group the pointer may come onto the
    /// next trigger before it is told it left the last.
    private var hoveredTriggers = Set<ObjectIdentifier>()
    private var pointerOnTrigger: Bool { !hoveredTriggers.isEmpty }
    private var pointerOnCard = false
    /// Raised each time it opens or closes, so a fade that finished late leaves a later open alone.
    private var generation = 0

    private(set) var isOpen = false

    /// Opens `content` against the trigger, or moves it there when it is already up. `size` is the
    /// most room it takes, for a card that changes its height while it is up; else it is measured.
    func open(_ content: AnyView, placement: Placement, gap: CGFloat, arrowInset: CGFloat = 0, size: CGSize? = nil) {
        guard let anchor, let parent = anchor.window else { return }
        pendingClose?.cancel()
        let size = size ?? Self.measure(content)
        let trigger = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screen = (parent.screen ?? NSScreen.main)?.visibleFrame ?? trigger.insetBy(dx: -800, dy: -800)
        let layout = PopupLayout.place(size, against: trigger, placement: placement, gap: gap, arrowInset: arrowInset, in: screen)
        let frame = layout.card.insetBy(dx: -PopupCardMetrics.margin, dy: -PopupCardMetrics.margin)

        let panel = panel ?? makePanel()
        panel.acceptsKey = acceptsKey
        panel.appearance = parent.effectiveAppearance
        var instant = Transaction()
        instant.disablesAnimations = true
        withTransaction(instant) {
            model.content = content
            model.side = layout.side
            model.arrowOffset = layout.arrowOffset
            model.cardSize = size
        }
        panel.setFrame(frame, display: true)
        if panel.parent == nil { parent.addChildWindow(panel, ordered: .above) }
        panel.orderFront(nil)
        if !isOpen {
            isOpen = true
            generation += 1
            watch(parent)
            // Laid out at its place first, then shown on the next pass: a window shown for the first
            // time would otherwise animate its content in from its corner.
            panel.contentView?.layoutSubtreeIfNeeded()
            let opening = generation
            DispatchQueue.main.async { [weak self] in
                guard let self, self.isOpen, self.generation == opening else { return }
                self.growth.grow(panel, duration: 0.14)
                withAnimation(.easeOut(duration: 0.14)) { self.model.isShown = true }
            }
        }
    }

    /// The card grows from its trigger's side.
    private var growth: PopupGrowth {
        let anchor: UnitPoint = switch model.side {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
        return PopupGrowth(x: 0.96, y: 0.96, anchor: anchor, margin: PopupCardMetrics.margin)
    }

    /// Puts the card away and tells `onClose`.
    func close() {
        guard isOpen, !isHeld else { return }
        dismiss()
        onClose()
    }

    /// Puts the card away without telling anyone, as the trigger does when it goes.
    func dismiss() {
        pendingClose?.cancel()
        guard isOpen else { return }
        isOpen = false
        // Typing goes back where it was at once, not once the card has faded.
        if let panel, panel.isKeyWindow { panel.parent?.makeKey() }
        unwatch()
        generation += 1
        let closing = generation
        if let panel { growth.shrink(panel, duration: 0.1) }
        withAnimation(.easeIn(duration: 0.1)) { model.isShown = false }
        // Kept until then, so the window goes though whoever opened it has let go of this.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            guard self.generation == closing, let panel = self.panel else { return }
            panel.parent?.removeChildWindow(panel)
            panel.orderOut(nil)
        }
    }

    /// Puts the keyboard in the card, for a field that is typed in as soon as it opens.
    func takeKeyboard() {
        guard isOpen, acceptsKey else { return }
        panel?.makeKey()
    }

    /// Calls `action` on every click on the trigger, before the trigger takes it, with where it was
    /// in the window: a text field swallows its clicks, so a tap gesture on it misses them.
    func watchClicks(_ action: @escaping (NSPoint) -> Void) {
        stopWatchingClicks()
        anchorClicks = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            if let self, self.isOnAnchor(event) { action(event.locationInWindow) }
            return event
        }
    }

    func stopWatchingClicks() {
        if let anchorClicks { NSEvent.removeMonitor(anchorClicks) }
        anchorClicks = nil
    }

    // MARK: The pointer

    /// The pointer came onto the trigger, or left it.
    func triggerHover(_ inside: Bool, from trigger: NSView? = nil) {
        guard let key = (trigger ?? anchor).map(ObjectIdentifier.init) else { return }
        if inside { hoveredTriggers.insert(key) } else { hoveredTriggers.remove(key) }
        pointerMoved()
    }

    private func cardHover(_ inside: Bool) {
        pointerOnCard = inside
        pointerMoved()
    }

    /// Keeps the card while the pointer is on the trigger or the card, and closes it a moment
    /// after it has left both, so crossing the gap between them does not close it.
    private func pointerMoved() {
        pendingClose?.cancel()
        guard isOpen, closesOnHoverEnd, !pointerOnTrigger, !pointerOnCard else { return }
        pendingClose = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(self?.hoverCloseDelay ?? PopupCardMetrics.hoverCloseDelay))
            guard !Task.isCancelled, let self, !self.pointerOnTrigger, !self.pointerOnCard else { return }
            self.close()
        }
    }

    // MARK: While it is up

    private func watch(_ parent: NSWindow) {
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            // A list or card opened from this one takes its keys first.
            guard let self, !event.isForInputMethod, !self.hasPopup else { return event }
            guard event.keyCode == 53 else { return self.onKey(event) ? nil : event }
            self.onEscape()
            self.close()
            return nil
        }
        let clicks = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] event in
            guard let self, !self.isOnCard(event.window) else { return event }
            guard event.type == .scrollWheel ? self.closesOnScroll : !self.isOnAnchor(event) else { return event }
            self.close()
            return event
        }
        let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, !self.staysForOtherApps else { return }
                self.close()
            }
        }
        monitors = [keys, clicks, elsewhere].compactMap { $0 }
        let center = NotificationCenter.default
        for name in [NSWindow.didMoveNotification, NSWindow.didResizeNotification, NSWindow.willCloseNotification] {
            observers.append(center.addObserver(forName: name, object: parent, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.close() }
            })
        }
        observers.append(center.addObserver(forName: NSWindow.didResignKeyNotification, object: parent, queue: .main) { [weak self] _ in
            // The window that takes the keyboard is known only once the change is done.
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.parentResignedKey() }
            }
        })
    }

    private func parentResignedKey() {
        guard isOpen, NSApp.isActive || !staysForOtherApps else { return }
        if acceptsKey, isOnCard(NSApp.keyWindow) { return }
        close()
    }

    private func unwatch() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
    }

    /// Whether `window` is the card's, or opened from it, as a select's list in it is.
    private func isOnCard(_ window: NSWindow?) -> Bool {
        guard let panel else { return false }
        return sequence(first: window) { $0?.parent }.prefix { $0 != nil }.contains { $0 === panel }
    }

    private var hasPopup: Bool {
        panel?.childWindows?.contains { $0 is any PopupKeyTaker } ?? false
    }

    /// A click on the trigger is the trigger's, which opens or closes the card itself.
    private func isOnAnchor(_ event: NSEvent) -> Bool {
        guard let anchor, event.window === anchor.window else { return false }
        return anchor.bounds.contains(anchor.convert(event.locationInWindow, from: nil))
    }

    private func makePanel() -> PopupCardPanel {
        let panel = PopupCardPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        let host = NSHostingView(rootView: PopupCardRoot(model: model) { [weak self] inside in
            self?.cardHover(inside)
        })
        host.sizingOptions = []
        panel.contentView = host
        self.panel = panel
        return panel
    }

    static func measure(_ content: AnyView) -> CGSize {
        let controller = NSHostingController(rootView: content.fixedSize())
        let size = controller.sizeThatFits(in: CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude))
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }
}

enum PopupCardMetrics {
    /// The room around the card in its window, for its shadow.
    static let margin: CGFloat = 20
    static let hoverCloseDelay = 100
}

/// The card in its window, fading as it comes and goes.
private struct PopupCardRoot: View {
    let model: PopupCardModel
    let hover: (Bool) -> Void

    var body: some View {
        model.content
            .fixedSize()
            .onHover(perform: hover)
            .opacity(model.isShown ? 1 : 0)
            .padding(PopupCardMetrics.margin)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: edge)
    }

    /// The card keeps to its trigger's side as it gets smaller.
    private var edge: Alignment {
        switch model.side {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
    }
}

/// A popup's window that reads the arrows, Return or Escape while it is up.
protocol PopupKeyTaker: NSWindow {}

final class PopupCardPanel: NSPanel, PopupKeyTaker {
    var acceptsKey = false
    override var canBecomeKey: Bool { acceptsKey }
    override var canBecomeMain: Bool { false }
}
