import AppKit
import SwiftUI
import ThemeKit

/// One block of a placeholder. Core Animation moves it, so that a page of them costs the app
/// nothing while it waits; SwiftUI's own endless animations are worked out by the app each frame.
struct SkeletonBlock: View {
    let radius: CGFloat
    let animation: SkeletonAnimation?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        SkeletonLayer(radius: radius, animation: reduceMotion ? nil : animation).allowsHitTesting(false)
    }
}

private struct SkeletonLayer: NSViewRepresentable {
    let radius: CGFloat
    let animation: SkeletonAnimation?

    func makeNSView(context _: Context) -> SkeletonLayerView { SkeletonLayerView() }

    func updateNSView(_ view: SkeletonLayerView, context _: Context) {
        view.radius = radius
        view.animation = animation
        view.needsDisplay = true
        view.needsLayout = true
    }
}

final class SkeletonLayerView: NSView {
    var radius: CGFloat = 0
    var animation: SkeletonAnimation? {
        didSet { if animation != oldValue { move() } }
    }

    let block = CALayer()
    let light = CAGradientLayer()

    init() {
        super.init(frame: .zero)
        wantsLayer = true
        block.masksToBounds = true
        block.cornerCurve = .continuous
        light.startPoint = CGPoint(x: 0, y: 0.5)
        light.endPoint = CGPoint(x: 1, y: 0.5)
        block.addSublayer(light)
        layer?.addSublayer(block)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var wantsUpdateLayer: Bool { true }

    /// Also called when the appearance changes.
    override func updateLayer() {
        still {
            let glow = NSColor.themed { $0.content.controlActive }.cgColor
            block.backgroundColor = NSColor.themed { $0.content.controlHover }.cgColor
            // Clear of the same tint: plain clear is black, and would darken the light's edges.
            let clear = glow.copy(alpha: 0) ?? glow
            light.colors = [clear, glow, clear]
        }
    }

    override func layout() {
        super.layout()
        let widthChanged = light.bounds.width != bounds.width
        still {
            block.frame = bounds
            block.cornerRadius = min(radius, bounds.height / 2, bounds.width / 2)
            light.frame = block.bounds
        }
        if widthChanged, animation == .sweep { move() }
    }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if window != nil { move() }
    }

    private func still(_ change: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        change()
        CATransaction.commit()
    }

    private func move() {
        block.removeAllAnimations()
        light.removeAllAnimations()
        light.isHidden = animation != .sweep
        switch animation {
        case .fade:
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = 1
            fade.toValue = 0.5
            fade.duration = 0.8
            fade.autoreverses = true
            fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            run(fade, every: 1.6, on: block)
        case .sweep:
            let sweep = CABasicAnimation(keyPath: "transform.translation.x")
            sweep.fromValue = -bounds.width
            sweep.toValue = bounds.width
            sweep.duration = 1.4
            sweep.timingFunction = CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.25, 1)
            run(sweep, every: 1.4, on: light)
        case nil: break
        }
    }

    /// Starts it as if it had been going since a round time, so that every block moves as one
    /// whenever it came.
    private func run(_ animation: CABasicAnimation, every cycle: CFTimeInterval, on layer: CALayer) {
        let start = (CACurrentMediaTime() / cycle).rounded(.down) * cycle
        animation.beginTime = layer.convertTime(start, from: nil)
        animation.repeatCount = .infinity
        animation.isRemovedOnCompletion = false
        layer.add(animation, forKey: "skeleton")
    }
}
