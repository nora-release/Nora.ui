import AppKit
import SwiftUI

/// The borderless window a select's popup floats in, above the window the select is in, so no
/// card or scroll view it sits in can clip it.
@MainActor
final class SelectPopupWindow<Value: Hashable & Sendable> {
    struct Placement {
        var behavior: SelectBehaviorVariant
        var width: SelectPopupWidth
        var listHeight: CGFloat
        var size: SelectSize
    }

    /// The view the popup opens from; set by the trigger once it is in a window.
    weak var anchor: NSView?

    private var panel: NSPanel?
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private var onClose: () -> Void = {}

    /// The room left round the card for its shadow.
    private let margin: CGFloat = 20

    var isShown: Bool { panel != nil }

    func show(_ model: SelectModel<Value>, placement: Placement, onClose: @escaping () -> Void) {
        close(notify: false)
        guard let anchor, let parent = anchor.window else { return }
        self.onClose = onClose

        let trigger = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screen = (parent.screen ?? NSScreen.main)?.visibleFrame ?? trigger.insetBy(dx: -800, dy: -800)
        let layout = frame(for: model, trigger: trigger, screen: screen, placement: placement)

        let root = SelectPopup(model: model, initialScroll: layout.scroll)
            .frame(width: layout.card.width, height: layout.card.height)
            .padding(margin)
        let host = NSHostingView(rootView: root)
        host.sizingOptions = []

        let panel = SelectPanel(
            contentRect: layout.card.insetBy(dx: -margin, dy: -margin),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.appearance = parent.effectiveAppearance
        panel.acceptsKeyInput = model.searchInPopup
        panel.contentView = host
        parent.addChildWindow(panel, ordered: .above)
        if model.searchInPopup {
            panel.makeKey()
        } else {
            panel.orderFront(nil)
        }
        PopupGrowth(y: 0.92, anchor: layout.growsFrom, margin: margin).grow(panel, duration: 0.15)
        self.panel = panel
        watch(model, parent: parent)
    }

    func close() {
        close(notify: true)
    }

    private func close(notify: Bool) {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        guard let panel else { return }
        self.panel = nil
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
        if notify { onClose() }
    }

    // MARK: Where it opens

    private struct Layout {
        var card: CGRect
        var scroll: (value: Value, anchor: UnitPoint)?
        var growsFrom: UnitPoint
    }

    private func frame(for model: SelectModel<Value>, trigger: CGRect, screen: CGRect, placement: Placement) -> Layout {
        let width = popupWidth(for: model, trigger: trigger, placement: placement)
        let header = model.searchInPopup ? SelectMetrics.searchHeight : 0
        let selectedValue = model.selected.first
        let offsets = model.offset(of: selectedValue)
        let available = screen.height - 16
        let height = min(header + offsets.total, placement.listHeight, available)
        let listHeight = height - header
        let x = min(max(trigger.minX, screen.minX + 8), screen.maxX - width - 8)

        if placement.behavior == .itemAligned, let selectedValue {
            let row = SelectMetrics.optionHeight
            let scrolled = min(max(offsets.row + row / 2 - listHeight / 2, 0), max(offsets.total - listHeight, 0))
            let rowTop = header + offsets.row - scrolled
            var top = trigger.maxY + (rowTop + row / 2) - trigger.height / 2
            top = min(max(top, screen.minY + height), screen.maxY)
            let fraction = listHeight > row ? (offsets.row - scrolled) / (listHeight - row) : 0
            let scroll = offsets.total > listHeight ? (selectedValue, UnitPoint(x: 0.5, y: fraction)) : nil
            return Layout(card: CGRect(x: x, y: top - height, width: width, height: height), scroll: scroll, growsFrom: .center)
        }

        let below = trigger.minY - SelectMetrics.gap - screen.minY
        let above = screen.maxY - trigger.maxY - SelectMetrics.gap
        let scroll = selectedValue.flatMap { offsets.total > listHeight ? ($0, UnitPoint.center) : nil }
        if below >= height || below >= above {
            let fitted = min(height, below)
            let card = CGRect(x: x, y: trigger.minY - SelectMetrics.gap - fitted, width: width, height: fitted)
            return Layout(card: card, scroll: scroll, growsFrom: .top)
        }
        let fitted = min(height, above)
        let card = CGRect(x: x, y: trigger.maxY + SelectMetrics.gap, width: width, height: fitted)
        return Layout(card: card, scroll: scroll, growsFrom: .bottom)
    }

    private func popupWidth(for model: SelectModel<Value>, trigger: CGRect, placement: Placement) -> CGFloat {
        switch placement.width {
        case .matchSelect:
            return trigger.width
        case let .fixed(width):
            return width
        case .fitOptions:
            let font = NSFont.app(ofSize: 13)
            let widest = model.options.flattenedOptions().map {
                ($0.searchText as NSString).size(withAttributes: [.font: font]).width
            }.max() ?? 0
            let check: CGFloat = model.indicator == .check ? 22 : 0
            return ceil(widest + 24 + check + SelectMetrics.popupPadding * 2 + 8)
        }
    }

    // MARK: While it is open

    private func watch(_ model: SelectModel<Value>, parent: NSWindow) {
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak model] event in
            guard let self, let model, !event.isForInputMethod else { return event }
            return self.handleKey(event, model: model)
        }
        let clicks = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .scrollWheel]) { [weak self] event in
            guard let self, let panel = self.panel, event.window !== panel else { return event }
            if event.type != .scrollWheel, self.isOnAnchor(event) { return event }
            self.close()
            return event
        }
        let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        monitors = [keys, clicks, elsewhere].compactMap { $0 }

        let center = NotificationCenter.default
        for name in [NSWindow.didResizeNotification, NSWindow.didMoveNotification, NSWindow.didResignKeyNotification] {
            observers.append(center.addObserver(forName: name, object: parent, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, let panel = self.panel, !panel.isKeyWindow else { return }
                    self.close()
                }
            })
        }
    }

    /// A click on the trigger is left to the trigger, which closes the popup itself.
    private func isOnAnchor(_ event: NSEvent) -> Bool {
        guard let anchor, event.window === anchor.window else { return false }
        return anchor.bounds.contains(anchor.convert(event.locationInWindow, from: nil))
    }

    private func handleKey(_ event: NSEvent, model: SelectModel<Value>) -> NSEvent? {
        switch event.keyCode {
        case 125:
            model.moveHighlight(by: 1)
        case 126:
            model.moveHighlight(by: -1)
        case 36, 76:
            let typed = !model.search.trimmingCharacters(in: .whitespaces).isEmpty
            if model.isTags, !typed { return event }
            guard let value = model.highlighted else { return event }
            model.choose(value)
        case 53:
            close()
        default:
            return event
        }
        return nil
    }
}

/// A borderless panel that takes typing only when the popup has a search field.
private final class SelectPanel: NSPanel, PopupKeyTaker {
    var acceptsKeyInput = false

    override var canBecomeKey: Bool { acceptsKeyInput }
    override var canBecomeMain: Bool { false }
}

/// Hands the trigger's own view to its popup window, which opens from it.
struct SelectAnchor: NSViewRepresentable {
    let resolve: (NSView) -> Void

    func makeNSView(context _: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async { resolve(view) }
        return view
    }

    func updateNSView(_ view: NSView, context _: Context) {
        resolve(view)
    }
}
