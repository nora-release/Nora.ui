import AppKit
import MarkdownKit
import SwiftUI

/// What a menu opens with: read from its view each time it opens.
struct DropdownMenuConfiguration {
    var items: [DropdownMenuItem]
    var placement: DropdownMenuPlacement
    var iconAlign: DropdownMenuIconAlign = .center
    var iconSpaceMode: DropdownMenuIconSpaceMode = .global
    var openOnHover = false
    /// The most room each card takes, when less than the screen's.
    var maxWidth: CGFloat?
    var maxHeight: CGFloat?
    var header: AnyView?
    var footer: AnyView?
}

/// Where a menu opens: against its trigger, or at a point, as a context menu does.
enum DropdownMenuOrigin {
    case trigger
    case point(CGPoint)
}

/// Shows a menu's cards in borderless windows above the window it opens from, so no card or
/// scroll view clips them: the root card, and each submenu beside the row it opens from.
@MainActor
final class DropdownMenuPresenter {
    /// The view the menu opens against.
    weak var anchor: NSView?
    /// Told when the menu closes by itself: a row chosen, a click elsewhere, Escape.
    var onClose: () -> Void = {}

    private struct Card {
        let level: DropdownMenuLevel
        let panel: NSPanel
        let frame: CGRect
        /// How it comes and goes; nil shows it at once, as a submenu is.
        let growth: PopupGrowth?
    }

    private var configuration: DropdownMenuConfiguration?
    private var cards: [Card] = []
    private let checks = DropdownMenuChecks()
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var pendingOpen: DispatchWorkItem?
    private var pendingClose: DispatchWorkItem?
    private var pendingHoverClose: DispatchWorkItem?
    private var pointerInCards = Set<Int>()
    private var pointerOnTrigger = false
    /// Whether a click on the anchor is left to it: a trigger's, which toggles the menu itself.
    private var anchorTakesClicks = true
    /// How many times a menu has opened, which tells whether a click opened another.
    private var openings = 0

    var isOpen: Bool { !cards.isEmpty }

    // MARK: Opening and closing

    func open(_ configuration: DropdownMenuConfiguration, at origin: DropdownMenuOrigin = .trigger) {
        dismiss(fading: false)
        openings += 1
        guard let anchor, let parent = anchor.window else { return }
        self.configuration = configuration
        checks.reset()
        if case .trigger = origin { anchorTakesClicks = true } else { anchorTakesClicks = false }

        let level = DropdownMenuLevel(
            depth: 0,
            items: configuration.items,
            iconSpaceMode: configuration.iconSpaceMode,
            iconAlign: configuration.iconAlign
        )
        let trigger: CGRect = switch origin {
        case .trigger: parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        case let .point(point): CGRect(origin: point, size: .zero)
        }
        let screen = Self.screen(of: parent, around: trigger)
        let size = measure(level, header: configuration.header, footer: configuration.footer, screen: screen)
        let gap = if case .trigger = origin { DropdownMenuMetrics.gap } else { CGFloat(0) }
        let layout = PopupLayout.place(size.card, against: trigger, placement: configuration.placement, gap: gap, in: screen)
        let growsFrom: UnitPoint = switch layout.side {
        case .top: .bottom
        case .bottom: .top
        case .left: .trailing
        case .right: .leading
        }
        let growth = PopupGrowth(y: 0.92, anchor: growsFrom, margin: DropdownMenuMetrics.margin)
        show(level, frame: layout.card, scrollHeight: size.scrollHeight, growth: growth, parent: parent)
        watch(parent)
    }

    /// Closes every card and tells `onClose`.
    func close() {
        guard isOpen else { return }
        dismiss()
        onClose()
    }

    /// Closes every card without telling anyone, as the menu's own view does when it goes. A menu
    /// that another takes the place of goes at once rather than fading.
    func dismiss(fading: Bool = true) {
        cancelTimers()
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        pointerInCards = []
        let closing = cards
        cards = []
        for (index, card) in closing.enumerated() {
            if index == 0, fading {
                fadeOut(card)
            } else {
                remove(card.panel)
            }
        }
    }

    // MARK: Hover-opened menus

    /// The pointer entered or left the trigger of a menu that opens on hover.
    func triggerHover(_ inside: Bool, open: @escaping () -> Void) {
        pointerOnTrigger = inside
        pendingHoverClose?.cancel()
        guard inside else {
            scheduleHoverClose()
            return
        }
        guard !isOpen else { return }
        pendingOpen?.cancel()
        let work = DispatchWorkItem { MainActor.assumeIsolated { open() } }
        pendingOpen = work
        DispatchQueue.main.asyncAfter(deadline: .now() + DropdownMenuMetrics.submenuDelay, execute: work)
    }

    private func scheduleHoverClose() {
        guard configuration?.openOnHover == true else { return }
        pendingOpen?.cancel()
        pendingHoverClose?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self, !self.pointerOnTrigger, self.pointerInCards.isEmpty else { return }
                self.close()
            }
        }
        pendingHoverClose = work
        DispatchQueue.main.asyncAfter(deadline: .now() + DropdownMenuMetrics.hoverCloseDelay, execute: work)
    }

    // MARK: Cards

    private struct Size {
        var card: CGSize
        var scrollHeight: CGFloat?
    }

    /// The card's whole size, or as tall as the screen allows with its rows scrolling.
    private func measure(_ level: DropdownMenuLevel, header: AnyView?, footer: AnyView?, screen: CGRect) -> Size {
        let whole = Self.fittingSize(DropdownMenuCard(level: level, checks: checks, actions: .init(), header: header, footer: footer))
        let room = DropdownMenuMetrics.room(on: screen, maxWidth: configuration?.maxWidth, maxHeight: configuration?.maxHeight)
        guard whole.height > room.height else {
            return Size(card: CGSize(width: min(whole.width, room.width), height: whole.height))
        }
        let slots = Self.fittingSize(
            DropdownMenuCard(level: level, checks: checks, actions: .init(), header: header, footer: footer, scrollHeight: 0)
        )
        let width = min(whole.width + 8, room.width)
        return Size(card: CGSize(width: width, height: room.height), scrollHeight: room.height - slots.height)
    }

    private static func fittingSize(_ card: DropdownMenuCard) -> CGSize {
        let controller = NSHostingController(rootView: card.fixedSize())
        let size = controller.sizeThatFits(in: CGSize(width: 10000, height: 10000))
        return CGSize(width: ceil(size.width), height: ceil(size.height))
    }

    private func show(_ level: DropdownMenuLevel, frame: CGRect, scrollHeight: CGFloat?, growth: PopupGrowth?, parent: NSWindow) {
        let depth = level.depth
        let actions = DropdownMenuActions(
            hover: { [weak self] key, inside in self?.hover(key, inside: inside, depth: depth) },
            choose: { [weak self] key in self?.choose(key, depth: depth) },
            cardHover: { [weak self] inside in self?.cardHover(inside, depth: depth) }
        )
        let card = DropdownMenuCard(
            level: level,
            checks: checks,
            actions: actions,
            header: depth == 0 ? configuration?.header : nil,
            footer: depth == 0 ? configuration?.footer : nil,
            scrollHeight: scrollHeight,
            fades: growth != nil
        )
        .frame(width: frame.width, height: frame.height)
        .padding(DropdownMenuMetrics.margin)
        let host = NSHostingView(rootView: card)
        host.sizingOptions = []

        let margin = DropdownMenuMetrics.margin
        let panel = DropdownMenuPanel(
            contentRect: frame.insetBy(dx: -margin, dy: -margin),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.appearance = parent.effectiveAppearance
        panel.contentView = host
        (cards.last?.panel ?? parent).addChildWindow(panel, ordered: .above)
        panel.orderFront(nil)
        cards.append(Card(level: level, panel: panel, frame: frame, growth: growth))
        if let growth {
            DispatchQueue.main.async {
                growth.grow(panel, duration: DropdownMenuMetrics.animation)
                withAnimation(.easeOut(duration: DropdownMenuMetrics.animation)) { level.isShown = true }
            }
        } else {
            level.isShown = true
        }
    }

    private func fadeOut(_ card: Card) {
        card.growth?.shrink(card.panel, duration: DropdownMenuMetrics.animation)
        withAnimation(.easeIn(duration: DropdownMenuMetrics.animation)) { card.level.isShown = false }
        card.panel.ignoresMouseEvents = true
        DispatchQueue.main.asyncAfter(deadline: .now() + DropdownMenuMetrics.animation) { [weak self] in
            MainActor.assumeIsolated { self?.remove(card.panel) }
        }
    }

    private func remove(_ panel: NSPanel) {
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
    }

    // MARK: Submenus

    private func openSubmenu(_ key: String, depth: Int, highlightFirst: Bool = false) {
        guard depth < cards.count, let configuration else { return }
        let parentCard = cards[depth]
        guard let item = parentCard.level.item(key), case let .submenu(children, _) = item.kind, !item.disabled,
              let row = parentCard.level.rowFrames[key], let parent = anchor?.window else { return }
        if parentCard.level.openSubmenu == key {
            if highlightFirst, depth + 1 < cards.count { cards[depth + 1].level.moveHighlight(by: 1) }
            return
        }
        closeSubmenus(after: depth)

        let level = DropdownMenuLevel(
            depth: depth + 1,
            items: children,
            iconSpaceMode: configuration.iconSpaceMode,
            iconAlign: configuration.iconAlign
        )
        if highlightFirst { level.moveHighlight(by: 1) }
        let frame = parentCard.frame
        let rowOnScreen = CGRect(
            x: frame.minX + row.minX,
            y: frame.maxY - row.maxY,
            width: row.width,
            height: row.height + DropdownMenuMetrics.padding
        )
        let screen = Self.screen(of: parent, around: rowOnScreen)
        let size = measure(level, header: nil, footer: nil, screen: screen)
        let layout = PopupLayout.place(size.card, against: rowOnScreen, placement: .rightTop, gap: -1, in: screen)
        parentCard.level.openSubmenu = key
        parentCard.level.highlighted = key
        show(level, frame: layout.card, scrollHeight: size.scrollHeight, growth: nil, parent: parent)
    }

    private func closeSubmenus(after depth: Int) {
        guard depth < cards.count else { return }
        for card in cards[(depth + 1)...] {
            remove(card.panel)
            pointerInCards.remove(card.level.depth)
        }
        cards.removeSubrange((depth + 1)...)
        cards[depth].level.openSubmenu = nil
    }

    // MARK: What the cards tell it

    private func hover(_ key: String, inside: Bool, depth: Int) {
        guard depth < cards.count else { return }
        let level = cards[depth].level
        guard inside else {
            pendingOpen?.cancel()
            if level.highlighted == key, level.openSubmenu != key { level.highlighted = nil }
            return
        }
        for parent in cards[..<depth] {
            parent.level.highlighted = parent.level.openSubmenu
        }
        if depth > 0 { pendingClose?.cancel() }
        guard let item = level.item(key), item.isSelectable else { return }
        level.highlighted = key
        pendingOpen?.cancel()
        if level.openSubmenu == key {
            pendingClose?.cancel()
            return
        }
        if level.openSubmenu != nil { schedule(\.pendingClose) { $0.closeSubmenus(after: depth) } }
        if case let .submenu(_, openOnHover) = item.kind, openOnHover {
            schedule(\.pendingOpen) { $0.openSubmenu(key, depth: depth) }
        }
    }

    private func schedule(_ slot: ReferenceWritableKeyPath<DropdownMenuPresenter, DispatchWorkItem?>, _ run: @escaping (DropdownMenuPresenter) -> Void) {
        self[keyPath: slot]?.cancel()
        let work = DispatchWorkItem { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                run(self)
            }
        }
        self[keyPath: slot] = work
        DispatchQueue.main.asyncAfter(deadline: .now() + DropdownMenuMetrics.submenuDelay, execute: work)
    }

    private func cardHover(_ inside: Bool, depth: Int) {
        if inside {
            pointerInCards.insert(depth)
            pendingHoverClose?.cancel()
        } else {
            pointerInCards.remove(depth)
            scheduleHoverClose()
        }
    }

    private func choose(_ key: String, depth: Int) {
        guard depth < cards.count, let item = cards[depth].level.item(key), item.isSelectable else { return }
        switch item.kind {
        case .submenu:
            pendingOpen?.cancel()
            openSubmenu(key, depth: depth)
        case .checkbox, .switch:
            let on = !checks.isOn(item)
            checks.set(item, on: on)
            item.onCheckedChange(on)
            if item.closeOnClick { close() }
        case .item:
            if item.closeOnClick { close() }
            item.action()
        case .divider, .group:
            break
        }
    }

    // MARK: While it is open

    private func watch(_ parent: NSWindow) {
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            return self.handleKey(event)
        }
        let clicks = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] event in
            guard let self, !self.cards.contains(where: { $0.panel === event.window }) else { return event }
            if event.type != .scrollWheel, self.isOnAnchor(event) { return event }
            if event.isContextClick {
                self.closeUnlessReopened()
                return event
            }
            self.close()
            return event
        }
        let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        monitors = [keys, clicks, elsewhere].compactMap { $0 }

        let center = NotificationCenter.default
        for name in [NSWindow.didResizeNotification, NSWindow.didMoveNotification, NSWindow.didResignKeyNotification, NSWindow.willCloseNotification] {
            observers.append(center.addObserver(forName: name, object: parent, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.close() }
            })
        }
    }

    /// A right-click elsewhere may open another context menu in this one's place: the click goes
    /// on first, and the menu closes after it only if nothing opened.
    private func closeUnlessReopened() {
        let seen = openings
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, self.openings == seen else { return }
                self.close()
            }
        }
    }

    /// A click on the trigger is left to the trigger, which closes the menu itself.
    private func isOnAnchor(_ event: NSEvent) -> Bool {
        guard anchorTakesClicks, let anchor, event.window === anchor.window else { return false }
        return anchor.bounds.contains(anchor.convert(event.locationInWindow, from: nil))
    }

    private func handleKey(_ event: NSEvent) -> NSEvent? {
        guard let deepest = cards.last else { return event }
        let level = deepest.level
        switch event.keyCode {
        case 125:
            level.moveHighlight(by: 1)
        case 126:
            level.moveHighlight(by: -1)
        case 124:
            guard let key = level.highlighted else { return nil }
            openSubmenu(key, depth: level.depth, highlightFirst: true)
        case 123:
            guard level.depth > 0 else { return nil }
            closeSubmenus(after: level.depth - 1)
        case 36, 76, 49:
            guard let key = level.highlighted else { return nil }
            if case .submenu = level.item(key)?.kind {
                openSubmenu(key, depth: level.depth, highlightFirst: true)
            } else {
                choose(key, depth: level.depth)
            }
        case 53:
            close()
        default:
            return event
        }
        return nil
    }

    private func cancelTimers() {
        pendingOpen?.cancel()
        pendingClose?.cancel()
        pendingHoverClose?.cancel()
    }

    private static func screen(of window: NSWindow, around rect: CGRect) -> CGRect {
        (window.screen ?? NSScreen.main)?.visibleFrame ?? rect.insetBy(dx: -800, dy: -800)
    }
}

/// A borderless panel that never takes the keyboard from the window the menu opened from.
private final class DropdownMenuPanel: NSPanel, PopupKeyTaker {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
