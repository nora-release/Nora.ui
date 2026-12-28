import AppKit
import SwiftUI
import ThemeKit

/// The strip along a panel's edge that takes its drags and keys, ringed while it has the keyboard.
struct DraggablePanelHandle: View {
    let model: DraggablePanelModel
    let placement: DraggablePanelPlacement
    /// The middle stretch left to the arrow.
    let gap: CGFloat

    @FocusState private var isFocused: Bool

    var body: some View {
        DraggablePanelHandleArea(model: model, placement: placement, gap: gap)
            .overlay {
                if isFocused {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .strokeBorder(Color.themed { $0.content.primary }, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            // Reached with Tab where the system's keyboard navigation reaches controls. A press
            // leaves the keyboard where it is, with what the person is writing.
            .focusable(true, interactions: .activate)
            .focused($isFocused)
            .focusEffectDisabled()
            .onChange(of: isFocused) { model.isEdgeFocused = $1 }
            .onKeyPress(keys: DraggablePanelKey.resizing, action: resize)
            .onKeyPress(keys: [.space, .return]) { _ in
                guard model.expandable else { return .ignored }
                model.toggle()
                return .handled
            }
    }

    private func resize(_ press: KeyPress) -> KeyPress.Result {
        guard let key = DraggablePanelKey(press.key) else { return .ignored }
        return model.press(key, shift: press.modifiers.contains(.shift)) ? .handled : .ignored
    }
}

private struct DraggablePanelHandleArea: NSViewRepresentable {
    let model: DraggablePanelModel
    let placement: DraggablePanelPlacement
    let gap: CGFloat

    func makeNSView(context _: Context) -> DraggablePanelHandleView {
        DraggablePanelHandleView(model: model)
    }

    func updateNSView(_ view: DraggablePanelHandleView, context _: Context) {
        view.model = model
        view.placement = placement
        view.gap = gap
    }
}

/// The pointing hand over the arrow, which takes nothing from the button it lies on.
struct DraggablePanelHand: NSViewRepresentable {
    func makeNSView(context _: Context) -> DraggablePanelCursorView {
        let view = DraggablePanelCursorView()
        view.cursor = .pointingHand
        return view
    }

    func updateNSView(_: DraggablePanelCursorView, context _: Context) {}
}

/// Shows its cursor over parts of itself.
///
/// The views on both sides of the edge, a text view or a terminal among them, set their own as the
/// pointer moves, which one pushed on hover loses to. So this sets it with every move too.
class DraggablePanelCursorView: NSView {
    var cursor = NSCursor.arrow {
        didSet { if cursor !== oldValue { refreshZones() } }
    }

    var zones: [NSRect] { [bounds] }

    func refreshZones() {
        updateTrackingAreas()
        window?.invalidateCursorRects(for: self)
    }

    override func hitTest(_: NSPoint) -> NSView? { nil }

    override func resetCursorRects() {
        for zone in zones { addCursorRect(zone, cursor: cursor) }
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        for zone in zones {
            addTrackingArea(NSTrackingArea(
                rect: zone, options: [.activeInActiveApp, .mouseEnteredAndExited, .mouseMoved, .cursorUpdate], owner: self
            ))
        }
    }

    override func cursorUpdate(with _: NSEvent) { cursor.set() }

    override func mouseEntered(with _: NSEvent) { cursor.set() }

    override func mouseMoved(with _: NSEvent) { cursor.set() }

    override func mouseExited(with _: NSEvent) {}
}

/// Takes the drags. A drag is measured in the window, as this moves with the size it sets.
final class DraggablePanelHandleView: DraggablePanelCursorView {
    var model: DraggablePanelModel
    var placement = DraggablePanelPlacement.right {
        didSet {
            cursor = placement.cursor
            if placement != oldValue { refreshZones() }
        }
    }

    var gap: CGFloat = 0 {
        didSet { if gap != oldValue { refreshZones() } }
    }

    /// Where the pointer took hold of the edge, until it lets go.
    private var held: CGPoint?
    private var escapeMonitor: Any?

    init(model: DraggablePanelModel) {
        self.model = model
        super.init(frame: .zero)
        focusRingType = .none
        setAccessibilityElement(true)
        setAccessibilityRole(.splitter)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    // MARK: - The pointer

    /// The strip without the middle stretch.
    override var zones: [NSRect] {
        guard gap > 0 else { return [bounds] }
        let length = placement.isVertical ? bounds.width : bounds.height
        let side = max((length - gap) / 2, 0)
        return placement.isVertical
            ? [NSRect(x: 0, y: 0, width: side, height: bounds.height), NSRect(x: length - side, y: 0, width: side, height: bounds.height)]
            : [NSRect(x: 0, y: 0, width: bounds.width, height: side), NSRect(x: 0, y: length - side, width: bounds.width, height: side)]
    }

    private func holds(_ event: NSEvent) -> Bool {
        let point = convert(event.locationInWindow, from: nil)
        return zones.contains { $0.contains(point) }
    }

    override var mouseDownCanMoveWindow: Bool { false }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        guard let superview, !isHidden else { return nil }
        let local = convert(point, from: superview)
        return zones.contains { $0.contains(local) } ? self : nil
    }

    override func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        point(at: true)
    }

    override func mouseMoved(with event: NSEvent) {
        super.mouseMoved(with: event)
        point(at: true)
    }

    override func mouseExited(with _: NSEvent) { point(at: false) }

    private func point(at isPointed: Bool) {
        if model.isEdgePointed != isPointed { model.isEdgePointed = isPointed }
    }

    override func mouseDown(with event: NSEvent) {
        held = event.locationInWindow
        cursor.set()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let held else { return }
        if !model.isDragging { startDrag() }
        cursor.set()
        let point = event.locationInWindow
        // A window's y runs up, the panel's down.
        model.moveDrag(by: placement.isVertical ? held.y - point.y : point.x - held.x)
    }

    override func mouseUp(with event: NSEvent) {
        if model.isDragging {
            stopWatchingEscape()
            model.endDrag()
        } else if held != nil, event.clickCount == 2 {
            model.reset()
        }
        held = nil
        point(at: holds(event))
    }

    private func startDrag() {
        model.startDrag()
        escapeMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.takesKey(event) == true ? nil : event
        }
    }

    /// Escape ends a drag where it began.
    func takesKey(_ event: NSEvent) -> Bool {
        guard event.keyCode == 53, model.isDragging else { return false }
        cancelDrag()
        return true
    }

    private func cancelDrag() {
        stopWatchingEscape()
        model.cancelDrag()
        held = nil
    }

    private func stopWatchingEscape() {
        escapeMonitor.map(NSEvent.removeMonitor)
        escapeMonitor = nil
    }

    override func viewWillMove(toWindow next: NSWindow?) {
        super.viewWillMove(toWindow: next)
        guard next == nil else { return }
        cancelDrag()
        if model.isEdgePointed { model.isEdgePointed = false }
    }

    // MARK: - Accessibility

    override func accessibilityLabel() -> String? { model.label }

    override func accessibilityIdentifier() -> String { model.identifier ?? "" }

    override func accessibilityOrientation() -> NSAccessibilityOrientation { placement.isVertical ? .horizontal : .vertical }

    override func accessibilityValue() -> Any? { NSNumber(value: Double(model.openSize)) }

    override func accessibilityMinValue() -> Any? { NSNumber(value: Double(model.sizing.bounds.min)) }

    override func accessibilityMaxValue() -> Any? {
        let max = model.sizing.bounds.max
        return max.isFinite ? NSNumber(value: Double(max)) : nil
    }

    override func accessibilityPerformIncrement() -> Bool { nudge(DraggablePanelMetrics.accessibilityStep) }

    override func accessibilityPerformDecrement() -> Bool { nudge(-DraggablePanelMetrics.accessibilityStep) }

    private func nudge(_ amount: CGFloat) -> Bool {
        model.nudge(by: amount)
        NSAccessibility.post(element: self, notification: .valueChanged)
        return true
    }
}
