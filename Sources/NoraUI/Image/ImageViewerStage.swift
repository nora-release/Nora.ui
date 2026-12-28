import AppKit
import SwiftUI

struct ImageViewerStageView: NSViewRepresentable {
    let model: ImageViewerModel

    func makeNSView(context _: Context) -> ImageViewerStage { ImageViewerStage(model: model) }
    func updateNSView(_: ImageViewerStage, context _: Context) {}
}

/// Draws the picture on show and those beside it with Core Animation, so a large one is moved and
/// zoomed by the graphics card, and reads the mouse and the trackpad.
final class ImageViewerStage: NSView {
    private let model: ImageViewerModel
    /// The pictures in a row, a stage's width apart, moved to have the one on show in sight.
    let strip = CALayer()
    private var slides: [Int: ImageSlide] = [:]
    private var swipe: CGFloat = 0
    private var swipes: Bool?
    private var press: (point: CGPoint, onPicture: Bool)?
    private var isDragging = false
    /// The closed hand is on the cursor stack, to be taken off once.
    private var isHolding = false
    private var pendingClose: Task<Void, Never>?
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    init(model: ImageViewerModel) {
        self.model = model
        super.init(frame: .zero)
        wantsLayer = true
        layer?.addSublayer(strip)
        model.stage = self
        setAccessibilityElement(true)
        setAccessibilityRole(.image)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layout() {
        super.layout()
        model.resize(bounds.size)
        draw(animated: false)
    }

    // MARK: Drawing

    func draw(animated: Bool) {
        let index = model.index
        change(animated ? ImageViewerMotion.zoom : 0) {
            strip.frame = CGRect(x: swipe - CGFloat(index) * bounds.width, y: 0, width: bounds.width, height: bounds.height)
            for near in index - 1 ... index + 1 where model.items.indices.contains(near) {
                let slide = slides[near] ?? makeSlide(near)
                load(model.asset(at: near), in: slide)
                slide.page.frame = CGRect(x: CGFloat(near) * bounds.width, y: 0, width: bounds.width, height: bounds.height)
                slide.place(near == index ? model.viewport : model.opening(near, stage: bounds.size))
            }
        }
        for (far, slide) in slides where abs(far - index) > 1 || !model.items.indices.contains(far) {
            slide.page.removeFromSuperlayer()
            slides[far] = nil
        }
        setAccessibilityLabel(model.item?.alt)
        window?.invalidateCursorRects(for: self)
    }

    /// As many pixels as the graphics card takes in one piece.
    private nonisolated static let side: CGFloat = 16384

    private func load(_ asset: ImageAsset?, in slide: ImageSlide) {
        guard let asset, asset !== slide.asset else { return }
        slide.asset = asset
        Task {
            let (picture, frames) = await Task.detached(priority: .userInitiated) { () -> (CGImage?, [ImageFrame]) in
                let frames = asset.frames(upTo: Self.side).map { ImageFrame(picture: $0.picture, seconds: $0.seconds) }
                return (asset.picture(upTo: Self.side), frames)
            }.value
            guard slide.asset === asset, let picture else { return }
            slide.show(picture, frames: frames)
        }
    }

    private func makeSlide(_ index: Int) -> ImageSlide {
        let slide = ImageSlide()
        slides[index] = slide
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // The thumbnail's own pixels stand in until the picture has been drawn whole.
        slide.contents = (model.items[index].thumbnail as? ImagePictureView)?.shown
        slide.page.addSublayer(slide)
        strip.addSublayer(slide.page)
        CATransaction.commit()
        return slide
    }

    /// Grows the picture from its thumbnail, cut as the thumbnail cuts it; it fades in without one.
    func present(from frame: CGRect?) {
        slides.values.forEach { $0.page.removeFromSuperlayer() }
        slides = [:]
        swipe = 0
        draw(animated: false)
        guard let slide = slides[model.index] else { return }
        guard let frame, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion, slide.bounds.width > 0 else {
            slide.fade(from: 0, to: 1)
            return
        }
        slide.grow(from: frame)
    }

    func dismiss(to frame: CGRect?) {
        pendingClose?.cancel()
        guard let slide = slides[model.index] else { return }
        guard let frame, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            slide.fade(from: 1, to: 0)
            return
        }
        slide.shrink(to: frame)
    }

    /// Moves on to the picture `step` further, which the model already shows.
    func slide(by step: Int) {
        swipe += CGFloat(step) * bounds.width
        draw(animated: false)
        settleSwipe()
    }

    private func settleSwipe() {
        swipe = 0
        change(ImageViewerMotion.duration) {
            strip.frame.origin.x = -CGFloat(model.index) * bounds.width
        }
    }

    private func change(_ duration: Double, _ changes: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(duration == 0)
        CATransaction.setAnimationDuration(duration)
        CATransaction.setAnimationTimingFunction(ImageViewerMotion.curve)
        changes()
        CATransaction.commit()
    }

    // MARK: The mouse

    private func point(_ event: NSEvent) -> CGPoint { convert(event.locationInWindow, from: nil) }

    /// From the stage's middle, as the viewport counts.
    private func anchor(_ event: NSEvent) -> CGPoint {
        let point = point(event)
        return CGPoint(x: point.x - bounds.midX, y: point.y - bounds.midY)
    }

    override func acceptsFirstMouse(for _: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        pendingClose?.cancel()
        model.wake()
        press = (point(event), model.viewport.frame.contains(point(event)))
        isDragging = false
        guard press?.onPicture == true else { return }
        if event.clickCount == 2 {
            press = nil
            model.doubleClick(at: anchor(event))
        } else if !model.viewport.isAtFit {
            NSCursor.closedHand.push()
            isHolding = true
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let press, press.onPicture, !model.viewport.isAtFit else { return }
        if hypot(point(event).x - press.point.x, point(event).y - press.point.y) > 4 { isDragging = true }
        model.pan(by: CGSize(width: event.deltaX, height: event.deltaY))
    }

    override func mouseUp(with event: NSEvent) {
        if isHolding { NSCursor.pop() }
        isHolding = false
        guard let press else { return }
        self.press = nil
        guard !isDragging, hypot(point(event).x - press.point.x, point(event).y - press.point.y) <= 4 else { return }
        guard press.onPicture else { return model.close() }
        // One left as it opened closes on a click, once it is sure that no second click zooms it.
        guard event.clickCount == 1, !model.isDirty else { return }
        pendingClose = Task { [weak self] in
            try? await Task.sleep(for: .seconds(NSEvent.doubleClickInterval))
            guard !Task.isCancelled, let self, !self.model.isDirty else { return }
            self.model.close()
        }
    }

    override func scrollWheel(with event: NSEvent) {
        let scale: CGFloat = event.hasPreciseScrollingDeltas ? 1 : 16
        let delta = CGSize(width: event.scrollingDeltaX * scale, height: event.scrollingDeltaY * scale)
        if event.phase == .began { swipes = nil }
        // Which way a swipe goes is settled as it starts, so one across does not zoom on the way.
        if swipes == nil, delta != .zero { swipes = abs(delta.width) > abs(delta.height) }
        let across = event.phase == [] && event.momentumPhase == [] ? abs(delta.width) > abs(delta.height) : swipes == true
        guard across else {
            let zooms = !event.modifierFlags.intersection([.command, .control]).isEmpty
            return model.scroll(up: delta.height, at: anchor(event), zooms: zooms, time: event.timestamp)
        }
        model.wake()
        guard model.viewport.isAtFit else { return model.pan(by: delta) }
        guard model.items.count > 1, event.momentumPhase == [] else { return }
        let isAtEnd = (delta.width > 0 && model.index == 0) || (delta.width < 0 && model.index == model.items.count - 1)
        swipe += isAtEnd && swipe * delta.width >= 0 ? delta.width / 3 : delta.width
        change(0) { strip.frame.origin.x = swipe - CGFloat(model.index) * bounds.width }
        if event.phase == .ended || event.phase == .cancelled || event.phase == [] { endSwipe(speed: delta.width) }
    }

    private func endSwipe(speed: CGFloat) {
        let step = abs(swipe) > bounds.width / 5 || abs(speed) > 12 ? (swipe < 0 ? 1 : -1) : 0
        guard step != 0, model.items.indices.contains(model.index + step) else { return settleSwipe() }
        model.go(step)
    }

    override func magnify(with event: NSEvent) {
        model.wake()
        model.zoom(to: model.viewport.zoom * (1 + event.magnification), around: anchor(event), animated: false)
    }

    override func smartMagnify(with event: NSEvent) { model.doubleClick(at: anchor(event)) }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeAlways, .inVisibleRect], owner: self)
        addTrackingArea(area)
        tracking = area
    }

    override func mouseMoved(with _: NSEvent) { model.wake() }

    override func resetCursorRects() {
        let frame = model.viewport.frame.intersection(bounds)
        guard !frame.isEmpty else { return }
        addCursorRect(frame, cursor: model.viewport.isAtFit ? ImageMetrics.zoomOutCursor : .openHand)
    }
}

/// One picture on the stage.
private final class ImageSlide: CALayer {
    /// What it shows, or is about to.
    var asset: ImageAsset?
    /// The stage's width it has to itself, which cuts off what is zoomed past it: else a picture
    /// larger than the stage would show beside the one next to it.
    let page = CALayer()

    override init() {
        super.init()
        page.masksToBounds = true
        contentsGravity = .resizeAspectFill
        minificationFilter = .trilinear
        masksToBounds = true
    }

    override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func show(_ picture: CGImage, frames: [ImageFrame]) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        contents = picture
        CATransaction.commit()
        removeAnimation(forKey: "frames")
        if frames.count > 1 { add(ImagePictureView.animation(frames), forKey: "frames") }
    }

    /// Its own size is the picture's at this zoom, unturned; the turn is a transform on it.
    func place(_ viewport: ImageViewport) {
        let frame = viewport.frame
        let onItsSide = viewport.turn.isOnItsSide
        bounds = CGRect(x: 0, y: 0, width: onItsSide ? frame.height : frame.width, height: onItsSide ? frame.width : frame.height)
        position = CGPoint(x: frame.midX, y: frame.midY)
        // Rotation is read from the angle, so three quarters on from here turns on and not back.
        setValue(CGFloat(viewport.turn.quarters) * .pi / 2, forKeyPath: "transform.rotation.z")
        setValue(viewport.turn.flipX ? -1 : 1, forKeyPath: "transform.scale.x")
        setValue(viewport.turn.flipY ? -1 : 1, forKeyPath: "transform.scale.y")
    }

    func fade(from: Float, to: Float) {
        opacity = to
        animate("opacity", from: from, to: to, stays: false)
    }

    func grow(from frame: CGRect) {
        animate("bounds", from: CGRect(origin: .zero, size: frame.size), to: bounds, stays: false)
        animate("position", from: CGPoint(x: frame.midX, y: frame.midY), to: position, stays: false)
        animate("cornerRadius", from: ImageMetrics.radius, to: 0, stays: false)
    }

    func shrink(to frame: CGRect) {
        let end = (bounds: CGRect(origin: .zero, size: frame.size), position: CGPoint(x: frame.midX, y: frame.midY))
        animate("bounds", from: presentation()?.bounds ?? bounds, to: end.bounds, stays: true)
        animate("position", from: presentation()?.position ?? position, to: end.position, stays: true)
        animate("cornerRadius", from: 0, to: ImageMetrics.radius, stays: true)
        animate("transform", from: presentation()?.transform ?? transform, to: CATransform3DIdentity, stays: true)
    }

    /// - Parameter stays: Held at its end, for a picture whose window is about to go.
    private func animate(_ key: String, from: Any, to: Any, stays: Bool) {
        let animation = CABasicAnimation(keyPath: key)
        animation.fromValue = from
        animation.toValue = to
        animation.duration = ImageViewerMotion.duration
        animation.timingFunction = ImageViewerMotion.curve
        animation.fillMode = stays ? .forwards : .removed
        animation.isRemovedOnCompletion = !stays
        add(animation, forKey: "morph." + key)
    }
}
