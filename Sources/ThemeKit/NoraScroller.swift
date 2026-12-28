#if canImport(AppKit)
import AppKit
import ObjectiveC

/// Nora's one scroll bar, used by every scroll view in the Mac apps. It takes no layout width: a
/// 16pt hit zone lies over the scroll view's edge, holding a thin rounded thumb that widens over a
/// faint track while pointed at. It follows the system's "Show scroll bars" setting: shown always
/// when the system draws classic bars, otherwise shown while the position changes, while pointed
/// at or dragged, and faded out shortly after. The thumb is at least 32pt and at most 40% of the
/// track, so a view barely taller than its content does not show a heavy block. Scrolling itself
/// stays the scroll view's own. With Increase Contrast on, the system draws the bar.
public final class NoraScroller: NSScroller {
    enum Metrics {
        static let hitDepth: CGFloat = 16
        static let edgeInset: CGFloat = 3
        static let endInset: CGFloat = 3
        static let restThickness: CGFloat = 4
        static let hoverThickness: CGFloat = 8
        static let minimumLength: CGFloat = 32
        static let maximumShare: CGFloat = 0.4
        static let pageShare: CGFloat = 0.9
        static let pageDuration: TimeInterval = 0.26
        static let hoverDuration: TimeInterval = 0.15
        static let hideDelay: TimeInterval = 0.8
        static let hideDuration: TimeInterval = 0.2
        static let lengthRate: Double = 14
    }

    enum Opacity {
        static let classic: CGFloat = 0.40
        static let overlay: CGFloat = 0.30
        static let hovered: CGFloat = 0.50
        static let dragged: CGFloat = 0.60
        static let track: CGFloat = 0.06
    }

    override public static var isCompatibleWithOverlayScrollers: Bool {
        true
    }

    override public static func scrollerWidth(for _: NSControl.ControlSize, scrollerStyle _: NSScroller.Style) -> CGFloat {
        Metrics.hitDepth
    }

    /// Whether the system shows classic bars ("Always", or a mouse on "Automatically").
    var showsAlways: () -> Bool = { NSScroller.preferredScrollerStyle == .legacy }
    var reducesMotion: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    var usesSystemBar: () -> Bool = { NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast }
    /// The pointer's next move or its release while it drags the thumb.
    lazy var nextDragEvent: () -> NSEvent? = { [weak self] in self?.window?.nextEvent(matching: [.leftMouseDragged, .leftMouseUp]) }

    private(set) var isHovered = false
    private(set) var isDragging = false
    private var hover = Transition(value: 0)
    private var presence = Transition(value: 0)
    private var length: CGFloat?
    private var lastTick: CFTimeInterval?
    private var hideDeadline: CFTimeInterval?
    private var frameLink: CADisplayLink?
    private var hoverTrackingArea: NSTrackingArea?

    override public init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        observeSystemSettings()
    }

    @available(*, unavailable)
    public required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: State AppKit sets

    override public var doubleValue: Double {
        didSet {
            guard abs(doubleValue - oldValue) > 0.0001 else { return }
            noteActivity()
        }
    }

    override public var knobProportion: CGFloat {
        didSet {
            guard abs(knobProportion - oldValue) > 0.0001 else { return }
            startFrames()
            needsDisplay = true
        }
    }

    override public var isEnabled: Bool {
        didSet { needsDisplay = true }
    }

    override public func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window == nil else { return }
        reset()
    }

    /// Forgets the pointer and hides the bar at once, for a scroll view that is reused.
    public func reset() {
        isHovered = false
        isDragging = false
        hover.jump(to: 0)
        presence.jump(to: 0)
        hideDeadline = nil
        stopFrames()
        needsDisplay = true
    }

    // MARK: Geometry

    var isVertical: Bool {
        bounds.height >= bounds.width
    }

    var canScroll: Bool {
        isEnabled && knobProportion > 0 && knobProportion < 1
    }

    /// The scroll view this is a bar of. The bar lies beside the content rather than in it, where
    /// `enclosingScrollView` finds none.
    var scrollView: NSScrollView? {
        var view = superview
        while let current = view, !(current is NSScrollView) { view = current.superview }
        return view as? NSScrollView
    }

    var shouldHandlePointerDown: Bool {
        usesSystemBar() || visibility > 0 || isHovered
    }

    var trackRect: NSRect {
        let thickness = Metrics.restThickness + (Metrics.hoverThickness - Metrics.restThickness) * hover.value
        if isVertical {
            return NSRect(x: bounds.maxX - Metrics.edgeInset - thickness,
                          y: bounds.minY + Metrics.endInset,
                          width: thickness,
                          height: max(0, bounds.height - Metrics.endInset * 2))
        }
        let y = isFlipped ? bounds.maxY - Metrics.edgeInset - thickness : bounds.minY + Metrics.edgeInset
        return NSRect(x: bounds.minX + Metrics.endInset, y: y,
                      width: max(0, bounds.width - Metrics.endInset * 2), height: thickness)
    }

    var trackLength: CGFloat {
        let track = trackRect
        return isVertical ? track.height : track.width
    }

    /// The thumb's length for the share of the content in view: at least 32pt, at most 40% of the track.
    func targetLength(trackLength: CGFloat) -> CGFloat {
        guard trackLength > 0 else { return 0 }
        let share = min(trackLength * knobProportion, trackLength * Metrics.maximumShare)
        return min(trackLength, max(Metrics.minimumLength, share))
    }

    var knobLength: CGFloat {
        length ?? targetLength(trackLength: trackLength)
    }

    var thumbRect: NSRect {
        let track = trackRect
        let length = min(knobLength, isVertical ? track.height : track.width)
        let travel = max(0, (isVertical ? track.height : track.width) - length)
        let offset = travel * CGFloat(min(1, max(0, doubleValue)))
        if isVertical {
            // 0 is the top of the content, whichever way the content's own coordinates run.
            let y = isFlipped ? track.minY + offset : track.maxY - length - offset
            return NSRect(x: track.minX, y: y, width: track.width, height: length)
        }
        return NSRect(x: track.minX + offset, y: track.minY, width: length, height: track.height)
    }

    // MARK: Drawing

    var thumbOpacity: CGFloat {
        if isDragging { return Opacity.dragged }
        let rest = showsAlways() ? Opacity.classic : Opacity.overlay
        return rest + (Opacity.hovered - rest) * hover.value
    }

    var visibility: CGFloat {
        showsAlways() ? 1 : presence.value
    }

    /// AppKit draws an overlay scroller only through `drawKnob` (never `draw(_:)`), so the track
    /// and the thumb are both drawn here.
    override public func drawKnob() {
        guard !usesSystemBar() else {
            super.drawKnob()
            return
        }
        guard canScroll, visibility > 0 else { return }
        let ink = NSColor.textPrimary
        let track = trackRect
        let radius = (isVertical ? track.width : track.height) / 2
        if hover.value > 0 {
            ink.withAlphaComponent(Opacity.track * hover.value * visibility).setFill()
            NSBezierPath(roundedRect: track, xRadius: radius, yRadius: radius).fill()
        }
        ink.withAlphaComponent(thumbOpacity * visibility).setFill()
        NSBezierPath(roundedRect: thumbRect, xRadius: radius, yRadius: radius).fill()
    }

    override public func drawKnobSlot(in slotRect: NSRect, highlight flag: Bool) {
        guard usesSystemBar() else { return }
        super.drawKnobSlot(in: slotRect, highlight: flag)
    }

    // MARK: Pointer

    override public func hitTest(_ point: NSPoint) -> NSView? {
        guard canScroll || usesSystemBar() else { return nil }
        return super.hitTest(point)
    }

    override public func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let hoverTrackingArea { removeTrackingArea(hoverTrackingArea) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(area)
        hoverTrackingArea = area
    }

    override public func mouseEntered(with event: NSEvent) {
        super.mouseEntered(with: event)
        setHovered(true)
    }

    override public func mouseExited(with event: NSEvent) {
        super.mouseExited(with: event)
        setHovered(false)
    }

    override public func mouseDown(with event: NSEvent) {
        guard !usesSystemBar() else {
            super.mouseDown(with: event)
            return
        }
        guard canScroll, let scrollView else { return }
        // A hidden overlay scroller still needs its hit zone for hover reveal, but a
        // click while it is hidden must not unexpectedly page or drag the document.
        guard shouldHandlePointerDown else {
            setHovered(true)
            return
        }
        let point = convert(event.locationInWindow, from: nil)
        let thumb = thumbRect
        let grabZone = isVertical
            ? NSRect(x: bounds.minX, y: thumb.minY, width: bounds.width, height: thumb.height)
            : NSRect(x: thumb.minX, y: bounds.minY, width: thumb.width, height: bounds.height)
        if grabZone.contains(point) {
            drag(from: point, in: scrollView)
        } else {
            page(toward: point, thumb: thumb, in: scrollView)
        }
    }

    func setHovered(_ hovered: Bool) {
        guard isHovered != hovered else { return }
        isHovered = hovered
        hover.move(to: hovered ? 1 : 0, over: Metrics.hoverDuration, animated: !reducesMotion())
        noteActivity()
    }

    private func drag(from start: NSPoint, in scrollView: NSScrollView) {
        isDragging = true
        noteActivity()
        let startValue = doubleValue
        let travel = max(1, trackLength - knobLength)
        while let event = nextDragEvent() {
            if event.type == .leftMouseUp { break }
            let point = convert(event.locationInWindow, from: nil)
            var delta = isVertical ? point.y - start.y : point.x - start.x
            if isVertical, !isFlipped { delta = -delta }
            scrollView.nora_scroll(toFraction: startValue + Double(delta / travel), vertical: isVertical, animated: false)
        }
        isDragging = false
        let local = convert(window?.mouseLocationOutsideOfEventStream ?? start, from: nil)
        isHovered = bounds.contains(local)
        hover.move(to: isHovered ? 1 : 0, over: Metrics.hoverDuration, animated: !reducesMotion())
        noteActivity()
    }

    private func page(toward point: NSPoint, thumb: NSRect, in scrollView: NSScrollView) {
        let visible = scrollView.contentView.bounds
        let span = isVertical ? visible.height : visible.width
        let total = isVertical ? scrollView.nora_scrollRange(vertical: true) : scrollView.nora_scrollRange(vertical: false)
        guard total > 0 else { return }
        var forward = isVertical ? point.y > thumb.maxY : point.x > thumb.maxX
        if isVertical, !isFlipped { forward = point.y < thumb.minY }
        let step = Double(span * Metrics.pageShare / total)
        scrollView.nora_scroll(toFraction: doubleValue + (forward ? step : -step), vertical: isVertical,
                               animated: !reducesMotion(), duration: Metrics.pageDuration)
    }

    // MARK: Showing and hiding

    func noteActivity() {
        presence.jump(to: 1)
        hideDeadline = CACurrentMediaTime() + Metrics.hideDelay
        startFrames()
        needsDisplay = true
    }

    private func observeSystemSettings() {
        NotificationCenter.default.addObserver(self, selector: #selector(systemSettingsChanged),
                                               name: NSScroller.preferredScrollerStyleDidChangeNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(systemSettingsChanged),
                                                          name: NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, object: nil)
    }

    @objc private func systemSettingsChanged() {
        length = nil
        needsDisplay = true
        startFrames()
    }

    // MARK: Frames

    private func startFrames() {
        guard frameLink == nil, window != nil else { return }
        let link = displayLink(target: self, selector: #selector(frame(_:)))
        link.add(to: .main, forMode: .common)
        frameLink = link
        lastTick = nil
    }

    private func stopFrames() {
        frameLink?.invalidate()
        frameLink = nil
        lastTick = nil
    }

    @objc private func frame(_ link: CADisplayLink) {
        let now = CACurrentMediaTime()
        let step = lastTick.map { now - $0 } ?? 0
        lastTick = now
        if step > 0 { advance(by: step, now: now) }
        needsDisplay = true
        if isSettled { stopFrames() }
    }

    /// Moves every transition by `step` seconds: hover and fading over their durations, and the
    /// thumb's length eased toward the share in view (`len += (target - len)(1 - e^(-14 dt))`).
    func advance(by step: CFTimeInterval, now: CFTimeInterval) {
        hover.advance(by: step)
        if let deadline = hideDeadline, now >= deadline, !isHovered, !isDragging {
            hideDeadline = nil
            presence.move(to: 0, over: Metrics.hideDuration, animated: !reducesMotion())
        }
        presence.advance(by: step)
        let target = targetLength(trackLength: trackLength)
        guard let current = length, !reducesMotion() else {
            length = target
            return
        }
        let next = current + (target - current) * CGFloat(1 - exp(-Metrics.lengthRate * step))
        length = abs(target - next) < 0.25 ? target : next
    }

    private var isSettled: Bool {
        let lengthSettled = length == targetLength(trackLength: trackLength)
        let waitingToHide = hideDeadline != nil && !showsAlways() && !isHovered && !isDragging
        return hover.isSettled && presence.isSettled && lengthSettled && !waitingToHide
    }
}

/// A value moving linearly from where it was to a target over a duration.
struct Transition {
    private(set) var value: CGFloat
    private var from: CGFloat = 0
    private var target: CGFloat = 0
    private var duration: CFTimeInterval = 0
    private var elapsed: CFTimeInterval = 0

    init(value: CGFloat) {
        self.value = value
        target = value
    }

    var isSettled: Bool {
        value == target
    }

    mutating func jump(to newValue: CGFloat) {
        value = newValue
        target = newValue
    }

    mutating func move(to newTarget: CGFloat, over newDuration: CFTimeInterval, animated: Bool) {
        guard animated, newDuration > 0 else {
            jump(to: newTarget)
            return
        }
        guard newTarget != target else { return }
        from = value
        target = newTarget
        duration = newDuration
        elapsed = 0
    }

    mutating func advance(by step: CFTimeInterval) {
        guard value != target else { return }
        elapsed += step
        let progress = CGFloat(min(1, elapsed / duration))
        value = progress >= 1 ? target : from + (target - from) * progress
    }
}

/// Gives every scroll view in the app `NoraScroller`s. SwiftUI lists, forms and scroll views
/// expose no scroller API, so this happens where AppKit lays a scroll view out. Views that set
/// their own scroller class keep it.
public enum NoraScrollers {
    @MainActor private static var installed = false

    @MainActor
    public static func install() {
        guard !installed,
              let original = class_getInstanceMethod(NSScrollView.self, #selector(NSScrollView.tile)),
              let replacement = class_getInstanceMethod(NSScrollView.self, #selector(NSScrollView.nora_tile))
        else { return }
        installed = true
        method_exchangeImplementations(original, replacement)
    }
}

extension NSScrollView {
    @objc fileprivate func nora_tile() {
        adoptNoraScrollers()
        // Exchanged with `tile`, so this runs AppKit's original layout.
        nora_tile()
    }

    /// Puts `NoraScroller`s in place of plain ones; they lie over the content, taking no width.
    public func adoptNoraScrollers() {
        if hasVerticalScroller, let scroller = verticalScroller, type(of: scroller) == NSScroller.self {
            verticalScroller = NoraScroller()
        }
        if hasHorizontalScroller, let scroller = horizontalScroller, type(of: scroller) == NSScroller.self {
            horizontalScroller = NoraScroller()
        }
        let adopted = verticalScroller is NoraScroller || horizontalScroller is NoraScroller
        if adopted, scrollerStyle != .overlay {
            scrollerStyle = .overlay
        }
    }

    /// How far the content scrolls along one axis, with the content insets.
    func nora_scrollRange(vertical: Bool) -> CGFloat {
        let (start, end) = nora_scrollEnds(vertical: vertical)
        return abs(end - start)
    }

    /// The clip view's origin at the top (or left) and at the bottom (or right).
    private func nora_scrollEnds(vertical: Bool) -> (CGFloat, CGFloat) {
        let clip = contentView
        var low = clip.bounds
        var high = clip.bounds
        if vertical {
            low.origin.y = -1_000_000_000
            high.origin.y = 1_000_000_000
            let minimum = clip.constrainBoundsRect(low).origin.y
            let maximum = clip.constrainBoundsRect(high).origin.y
            return clip.isFlipped ? (minimum, maximum) : (maximum, minimum)
        }
        low.origin.x = -1_000_000_000
        high.origin.x = 1_000_000_000
        return (clip.constrainBoundsRect(low).origin.x, clip.constrainBoundsRect(high).origin.x)
    }

    /// Scrolls to `fraction` of the way along one axis, 0 at the top (or left).
    func nora_scroll(toFraction fraction: Double, vertical: Bool, animated: Bool, duration: TimeInterval = 0) {
        let (start, end) = nora_scrollEnds(vertical: vertical)
        let position = start + (end - start) * CGFloat(min(1, max(0, fraction)))
        var origin = contentView.bounds.origin
        if vertical { origin.y = position } else { origin.x = position }
        guard animated else {
            contentView.scroll(to: origin)
            reflectScrolledClipView(contentView)
            return
        }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = duration
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.25, 1)
            contentView.animator().setBoundsOrigin(origin)
        }
        reflectScrolledClipView(contentView)
    }
}
#endif
