import AppKit
import SwiftUI
import ThemeKit

/// The suggestion list under the field, in a borderless window above the field's own so nothing
/// it sits in clips it. It never takes the keyboard: the field keeps typing, and its arrow keys,
/// Return and Escape are read here while the list is open.
@MainActor
final class AutoCompletePopupWindow {
    weak var anchor: NSView?
    var onClose: () -> Void = {}

    private var panel: AutoCompletePanel?
    private var anchorClicks: Any?
    private var monitors: [Any] = []
    private var observers: [NSObjectProtocol] = []
    private let margin: CGFloat = 20

    var isShown: Bool { panel != nil }

    /// Calls `action` on every click on the field, before the field takes it: the text field
    /// inside swallows the first click as it takes focus, so a tap gesture on it misses that one.
    func watchClicks(_ action: @escaping () -> Void) {
        stopWatchingClicks()
        anchorClicks = NSEvent.addLocalMonitorForEvents(matching: .leftMouseDown) { [weak self] event in
            if let self, self.isOnAnchor(event) { action() }
            return event
        }
    }

    func stopWatchingClicks() {
        if let anchorClicks { NSEvent.removeMonitor(anchorClicks) }
        anchorClicks = nil
    }

    func show(_ model: AutoCompleteModel) {
        guard let anchor, let parent = anchor.window else { return }
        let frame = cardFrame(for: model, anchor: anchor, parent: parent)
        if let panel {
            panel.setFrame(frame.card.insetBy(dx: -margin, dy: -margin), display: true)
            return
        }
        let root = AutoCompleteCard(model: model).padding(margin)
        let host = NSHostingView(rootView: root)
        host.sizingOptions = []
        let panel = AutoCompletePanel(
            contentRect: frame.card.insetBy(dx: -margin, dy: -margin),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false
        )
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.appearance = parent.effectiveAppearance
        panel.contentView = host
        host.layoutSubtreeIfNeeded()
        parent.addChildWindow(panel, ordered: .above)
        panel.orderFront(nil)
        PopupGrowth(y: 0.92, anchor: frame.growsFrom, margin: margin).grow(panel, duration: 0.14)
        self.panel = panel
        watch(model, parent: parent)
    }

    func close() {
        monitors.forEach(NSEvent.removeMonitor)
        monitors = []
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        guard let panel else { return }
        self.panel = nil
        panel.parent?.removeChildWindow(panel)
        panel.orderOut(nil)
        onClose()
    }

    private func cardFrame(for model: AutoCompleteModel, anchor: NSView, parent: NSWindow) -> (card: CGRect, growsFrom: UnitPoint) {
        let field = parent.convertToScreen(anchor.convert(anchor.bounds, to: nil))
        let screen = (parent.screen ?? NSScreen.main)?.visibleFrame ?? field.insetBy(dx: -800, dy: -800)
        let height = model.popupHeight
        let below = field.minY - AutoCompleteMetrics.gap - screen.minY
        let above = screen.maxY - field.maxY - AutoCompleteMetrics.gap
        if below >= height || below >= above {
            let fitted = min(height, below)
            return (CGRect(x: field.minX, y: field.minY - AutoCompleteMetrics.gap - fitted, width: field.width, height: fitted), .top)
        }
        return (CGRect(x: field.minX, y: field.maxY + AutoCompleteMetrics.gap, width: field.width, height: min(height, above)), .bottom)
    }

    private func watch(_ model: AutoCompleteModel, parent: NSWindow) {
        let keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak model] event in
            guard let self, let model, event.window === parent, !event.isForInputMethod else { return event }
            return self.handleKey(event, model: model)
        }
        let clicks = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self, event.window !== self.panel, !self.isOnAnchor(event) else { return event }
            self.close()
            return event
        }
        let elsewhere = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        monitors = [keys, clicks, elsewhere].compactMap { $0 }
        for name in [NSWindow.didResizeNotification, NSWindow.didMoveNotification, NSWindow.didResignKeyNotification] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: parent, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.close() }
            })
        }
    }

    private func isOnAnchor(_ event: NSEvent) -> Bool {
        guard let anchor, event.window === anchor.window else { return false }
        return anchor.bounds.contains(anchor.convert(event.locationInWindow, from: nil))
    }

    private func handleKey(_ event: NSEvent, model: AutoCompleteModel) -> NSEvent? {
        switch event.keyCode {
        case 125: model.move(by: 1)
        case 126: model.move(by: -1)
        case 36, 76: return model.pickHighlighted() ? nil : event
        case 53: close()
        default: return event
        }
        return nil
    }
}

private final class AutoCompletePanel: NSPanel, PopupKeyTaker {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

/// The card: the matches, or the empty text when nothing matches.
private struct AutoCompleteCard: View {
    let model: AutoCompleteModel
    @State private var isShown = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 0) {
                    let matches = model.matches
                    if matches.isEmpty, let empty = model.emptyText {
                        SwiftUI.Text(empty)
                            .font(.app(size: 13))
                            .foregroundStyle(.textTertiary)
                            .padding(.horizontal, 12)
                            .frame(maxWidth: .infinity, minHeight: AutoCompleteMetrics.row, alignment: .leading)
                    }
                    ForEach(Array(matches.enumerated()), id: \.element.value) { index, option in
                        AutoCompleteRow(model: model, option: option, index: index).id(index)
                    }
                }
                .padding(AutoCompleteMetrics.padding)
            }
            .onChange(of: model.highlighted) { _, index in
                if let index { proxy.scrollTo(index) }
            }
        }
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.themed { $0.window.toastBackground }))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.themed { $0.window.toastStroke }, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.14), radius: 12, y: 6)
        .shadow(color: Color.themed { $0.ink.black }.opacity(0.06), radius: 2, y: 1)
        .opacity(isShown ? 1 : 0)
        .onAppear { withAnimation(.easeOut(duration: 0.14)) { isShown = true } }
    }
}

private struct AutoCompleteRow: View {
    let model: AutoCompleteModel
    let option: AutoCompleteOption
    let index: Int

    var body: some View {
        let lit = model.highlighted == index && !option.disabled
        SwiftUI.Text(option.title)
            .font(.app(size: 13))
            .foregroundStyle(option.disabled ? Color.themed { $0.content.disabledText } : .textPrimary)
            .lineLimit(1)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: AutoCompleteMetrics.row, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.themed { $0.content.controlBackground }.opacity(lit ? 1 : 0)))
            .contentShape(Rectangle())
            .onHover { inside in
                if inside, !option.disabled { model.highlighted = index }
            }
            .onTapGesture {
                guard !option.disabled else { return }
                model.pick(option)
            }
            .animation(.easeOut(duration: 0.15), value: lit)
    }
}
